#define GDK_DISABLE_DEPRECATION_WARNINGS
#define GTK_DISABLE_DEPRECATION_WARNINGS
#include <gtk/gtk.h>
#include <gdk/gdkx.h>
#include <glib-unix.h>
#include <X11/XKBlib.h>
#include <X11/extensions/XTest.h>
#include <X11/keysym.h>
#include <math.h>
#include "../native/Smoke.h"

static uint64_t session;
static GtkWidget *overlay;
static GtkStatusIcon *tray;
static GtkClipboard *board;
static cairo_surface_t *surface;
static cairo_t *canvas;
static Display *keys;
static Window root;
static KeyCode v, ctrl, esc;
static bool tracking, dirty = true, busy;
static guint timer, restoreTimer;
static char *pending, *temporary, *backup;

static void pointer(int *x, int *y, unsigned *mask) {
    Window a, b;
    int wx, wy;
    XQueryPointer(keys, root, &a, &b, x, y, &wx, &wy, mask);
    int scale = gtk_widget_get_scale_factor(overlay);
    *x /= scale;
    *y /= scale;
}

CWRect cw_screen(void) {
    int x, y;
    unsigned mask;
    pointer(&x, &y, &mask);
    GdkMonitor *m = gdk_display_get_monitor_at_point(gdk_display_get_default(), x, y);
    GdkRectangle r;
    gdk_monitor_get_workarea(m, &r);
    return (CWRect){ r.x, -r.y - r.height, r.width, r.height };
}

static gboolean draw(GtkWidget *widget, cairo_t *cr, gpointer data) {
    cairo_set_operator(cr, CAIRO_OPERATOR_SOURCE);
    cairo_set_source_surface(cr, surface, 0, 0);
    cairo_paint(cr);
    return TRUE;
}

void cw_begin(double x, double y, const uint8_t *accent, size_t length, uint64_t opacity) {
    gtk_window_move(GTK_WINDOW(overlay), (int)x - MidX, (int)-y - MidY);
    cairo_set_operator(canvas, CAIRO_OPERATOR_CLEAR);
    cairo_paint(canvas);
    cairo_set_operator(canvas, CAIRO_OPERATOR_OVER);
}

static void paint(uint32_t rgb, uint64_t alpha) {
    cairo_set_source_rgba(canvas, (rgb >> 16) / 255., ((rgb >> 8) & 255) / 255.,
                          (rgb & 255) / 255., alpha / 100.);
}

void cw_box(double x, double y, double w, double h, double r, uint32_t rgb, uint64_t alpha) {
    x += MidX;
    y += MidY;
    paint(rgb, alpha);
    cairo_new_sub_path(canvas);
    cairo_arc(canvas, x + w - r, y + r, r, -G_PI_2, 0);
    cairo_arc(canvas, x + w - r, y + h - r, r, 0, G_PI_2);
    cairo_arc(canvas, x + r, y + h - r, r, G_PI_2, G_PI);
    cairo_arc(canvas, x + r, y + r, r, G_PI, 3 * G_PI_2);
    cairo_close_path(canvas);
    cairo_fill(canvas);
}

void cw_text(double x, double y, double width, uint32_t size, uint32_t rgb, bool center,
             const uint8_t *text, size_t length) {
    PangoLayout *layout = pango_cairo_create_layout(canvas);
    PangoFontDescription *font = pango_font_description_from_string("Sans Medium");
    pango_font_description_set_absolute_size(font, size * PANGO_SCALE);
    pango_layout_set_font_description(layout, font);
    pango_font_description_free(font);
    pango_layout_set_text(layout, (const char *)text, length);
    pango_layout_set_single_paragraph_mode(layout, TRUE);
    pango_layout_set_ellipsize(layout, PANGO_ELLIPSIZE_END);
    pango_layout_set_width(layout, (int)width * PANGO_SCALE);
    if (center) pango_layout_set_alignment(layout, PANGO_ALIGN_CENTER);
    int h;
    pango_layout_get_pixel_size(layout, NULL, &h);
    paint(rgb, 100);
    cairo_move_to(canvas, MidX + x, MidY + y - h / 2);
    pango_cairo_show_layout(canvas, layout);
    g_object_unref(layout);
}

bool cw_smoke_visible(void) { return gtk_widget_get_visible(overlay); }

void cw_show(void) {
    if (!gtk_widget_is_composited(overlay)) {
        cairo_region_t *shape = gdk_cairo_region_create_from_surface(surface);
        gtk_widget_shape_combine_region(overlay, shape);
        cairo_region_destroy(shape);
    }
    gtk_widget_show(overlay);
    gtk_widget_queue_draw(overlay);
}

void cw_hide(void) {
    gtk_widget_hide(overlay);
    cw_begin(0, 0, NULL, 0, 0);
}

// Listen for ownership changes instead of polling an external clipboard process.
static void changed(GtkClipboard *clip, GdkEventOwnerChange *event, gpointer data) {
    dirty = true;
}

bool cw_clipboard_changed(void) { return dirty && !temporary; }

static void provideText(GtkClipboard *clip, GtkSelectionData *selection, guint info, gpointer owner) {
    gtk_selection_data_set_text(selection, temporary, -1);
}

static void lost(GtkClipboard *clip, gpointer owner) {
    g_clear_pointer(&temporary, g_free);
    g_clear_pointer(&backup, g_free);
}

static gboolean restore(gpointer data) {
    restoreTimer = 0;
    // GTK calls lost() if another client has taken ownership in the meantime.
    if (temporary && gtk_clipboard_get_owner(board) == G_OBJECT(overlay)) {
        char *old = g_steal_pointer(&backup);
        if (old) gtk_clipboard_set_text(board, old, -1);
        else gtk_clipboard_clear(board);
        g_free(old);
    }
    return G_SOURCE_REMOVE;
}

static void finishPaste(void) {
    if (restoreTimer) {
        g_source_remove(restoreTimer);
        restore(NULL);
    }
}

uint64_t cw_read_clipboard(uint8_t *buffer, size_t size) {
    if (testing) return testRead(buffer, size);
    if (!size) {
        dirty = false;
        g_free(pending);
        pending = temporary ? g_strdup(backup) : gtk_clipboard_wait_for_text(board);
        if (!pending) return 0;
        return strlen(pending);
    }
    size_t n = strlen(pending);
    if (size == n) memcpy(buffer, pending, n);
    g_clear_pointer(&pending, g_free);
    return n;
}

static void grab(bool enable) {
    const unsigned masks[] = {0, LockMask, Mod2Mask, LockMask | Mod2Mask};
    for (unsigned i = 0; i < G_N_ELEMENTS(masks); i++) {
        unsigned mask = ControlMask | masks[i];
        if (enable) XGrabKey(keys, v, mask, root, False, GrabModeAsync, GrabModeSync);
        else XUngrabKey(keys, v, mask, root);
    }
    XFlush(keys);
}

void cw_paste(bool original, const uint8_t *text, size_t length) {
    if (testing) { testPaste(original, text, length, 0, 0); return; }
    finishPaste();
    if (!original) {
        backup = gtk_clipboard_wait_for_text(board);
        temporary = g_strndup((const char *)text, length);
        GtkTargetEntry targets[] = {{"UTF8_STRING",0,0},{"TEXT",0,0},{"STRING",0,0},
                                    {"text/plain;charset=utf-8",0,0},{"text/plain",0,0}};
        if (!gtk_clipboard_set_with_owner(board, targets, G_N_ELEMENTS(targets), provideText,
                                          lost, G_OBJECT(overlay))) {
            lost(board, NULL);
            return;
        }
        gdk_display_flush(gdk_display_get_default());
        restoreTimer = g_timeout_add(450, restore, NULL);
    }
    // XTest also activates passive grabs. Order ungrab, paste, re-grab on one connection.
    int x, y;
    unsigned mask;
    pointer(&x, &y, &mask);
    grab(false);
    if (!(mask & ControlMask)) XTestFakeKeyEvent(keys, ctrl, True, 0);
    XTestFakeKeyEvent(keys, v, True, 0);
    XTestFakeKeyEvent(keys, v, False, 0);
    if (!(mask & ControlMask)) XTestFakeKeyEvent(keys, ctrl, False, 0);
    grab(true);
}

static bool sendEvent(CWEvent event) {
    int x = 0, y = 0;
    unsigned mask;
    if (tracking) pointer(&x, &y, &mask);
    busy = true;
    bool result = cw_event(session, event, g_get_monotonic_time() / 1000, x, -y);
    busy = false;
    return result;
}

static gboolean input(int fd, GIOCondition condition, gpointer data);
static gboolean tick(gpointer data) {
    if (!busy) {
        input(ConnectionNumber(keys), 0, NULL);
        sendEvent(CWTick);
    }
    return G_SOURCE_CONTINUE;
}

void cw_tracking(bool active) {
    tracking = active;
    if (testing) return;
    if (timer) g_source_remove(timer);
    timer = g_timeout_add(active ? 15 : 250, tick, NULL);
}

static gboolean input(int fd, GIOCondition condition, gpointer data) {
    if (condition & (G_IO_ERR | G_IO_HUP)) {
        gtk_main_quit();
        return G_SOURCE_REMOVE;
    }
    while (!busy && XPending(keys)) {
        XEvent e;
        XNextEvent(keys, &e);
        if (e.type != KeyPress && e.type != KeyRelease) continue;
        bool down = e.type == KeyPress;
        if (e.xkey.keycode == v && down) {
            bool handled = sendEvent(tracking ? CWRepeat : CWPress);
            XAllowEvents(keys, handled ? AsyncKeyboard : ReplayKeyboard, e.xkey.time);
            XFlush(keys);
        } else if (e.xkey.keycode == v && tracking) {
            sendEvent(CWRelease);
        } else if (down && e.xkey.keycode == esc && tracking) {
            sendEvent(CWEscape);
        }
    }
    return G_SOURCE_CONTINUE;
}

static GtkWidget *menus[4];
static void selectItem(GtkMenuItem *item, gpointer tag) {
    cw_action(session, GPOINTER_TO_UINT(tag), 0);
}

void cw_item(uint64_t parent, uint64_t tag, const uint8_t *title, size_t length, bool checked) {
    char *label = g_strndup((const char *)title, length);
    GtkWidget *item;
    if (!length) item = gtk_separator_menu_item_new();
    else if (checked) {
        item = gtk_check_menu_item_new_with_label(label);
        gtk_check_menu_item_set_active(GTK_CHECK_MENU_ITEM(item), TRUE);
    } else item = gtk_menu_item_new_with_label(label);
    g_free(label);
    if (!tag) gtk_widget_set_sensitive(item, FALSE);
    else if (tag == 2 || tag == 3) {
        menus[tag] = gtk_menu_new();
        gtk_menu_item_set_submenu(GTK_MENU_ITEM(item), menus[tag]);
    } else g_signal_connect(item, "activate", G_CALLBACK(selectItem), GUINT_TO_POINTER((guint)tag));
    gtk_menu_shell_append(GTK_MENU_SHELL(menus[parent]), item);
}

static void popup(GtkStatusIcon *icon, guint button, guint when, gpointer data) {
    menus[0] = gtk_menu_new();
    CWMenuStatus status = {true, false};
    cw_menu(session, &status);
    gtk_widget_show_all(menus[0]);
    if (testing) { gtk_widget_destroy(menus[0]); return; }
    g_signal_connect(menus[0], "selection-done", G_CALLBACK(gtk_widget_destroy), NULL);
    gtk_menu_popup(GTK_MENU(menus[0]), NULL, NULL, gtk_status_icon_position_menu, icon, button, when);
}

static void activate(GtkStatusIcon *icon, gpointer data) {
    popup(icon, 0, gtk_get_current_event_time(), data);
}

static void colorResponse(GtkDialog *dialog, gint response, gpointer data) {
    if (response == GTK_RESPONSE_OK) {
        GdkRGBA c;
        gtk_color_chooser_get_rgba(GTK_COLOR_CHOOSER(dialog), &c);
        uint32_t rgb = ((int)(c.red * 255 + .5) << 16) | ((int)(c.green * 255 + .5) << 8)
                     | (int)(c.blue * 255 + .5);
        cw_action(session, 16, rgb);
    }
    gtk_widget_destroy(GTK_WIDGET(dialog));
}

void cw_pick_color(const uint8_t *accent, size_t length) {
    char hex[8] = "#";
    memcpy(hex + 1, accent, MIN(length, 6));
    GdkRGBA color;
    gdk_rgba_parse(&color, hex);
    GtkWidget *dialog = gtk_color_chooser_dialog_new("Section color", NULL);
    gtk_color_chooser_set_use_alpha(GTK_COLOR_CHOOSER(dialog), FALSE);
    gtk_color_chooser_set_rgba(GTK_COLOR_CHOOSER(dialog), &color);
    g_signal_connect(dialog, "response", G_CALLBACK(colorResponse), NULL);
    gtk_widget_show(dialog);
}

static void opacityResponse(GtkDialog *dialog, gint response, gpointer scale) {
    if (response == GTK_RESPONSE_OK) cw_action(session, 17, gtk_range_get_value(GTK_RANGE(scale)));
    gtk_widget_destroy(GTK_WIDGET(dialog));
}

void cw_pick_opacity(uint64_t opacity) {
    GtkWidget *dialog = gtk_dialog_new_with_buttons("Section opacity (%)", NULL, 0,
        "Cancel", GTK_RESPONSE_CANCEL, "Apply", GTK_RESPONSE_OK, NULL);
    GtkWidget *scale = gtk_scale_new_with_range(GTK_ORIENTATION_HORIZONTAL, 10, 100, 1);
    gtk_range_set_value(GTK_RANGE(scale), opacity);
    gtk_widget_set_size_request(scale, 320, -1);
    gtk_container_set_border_width(GTK_CONTAINER(dialog), 16);
    gtk_container_add(GTK_CONTAINER(gtk_dialog_get_content_area(GTK_DIALOG(dialog))), scale);
    g_signal_connect(dialog, "response", G_CALLBACK(opacityResponse), scale);
    gtk_widget_show_all(dialog);
}

void cw_quit(void) { gtk_main_quit(); }

static gboolean quitSignal(gpointer data) {
    cw_quit();
    return G_SOURCE_REMOVE;
}

static int grabError(Display *display, XErrorEvent *error) {
    fprintf(stderr, "CtrlWheel: cannot grab Ctrl+V. Check for another instance or shortcut conflict.\n");
    exit(11);
}

uint8_t cw_run(uint64_t handle, bool smoke) {
    session = handle;
    testing = smoke;
    gdk_set_allowed_backends("x11");
    if (!gtk_init_check(NULL, NULL) || !(keys = XOpenDisplay(NULL))) {
        fprintf(stderr, "CtrlWheel requires an X11 display.\n");
        return 1;
    }
    root = DefaultRootWindow(keys);
    v = XKeysymToKeycode(keys, XK_v);
    ctrl = XKeysymToKeycode(keys, XK_Control_L);
    esc = XKeysymToKeycode(keys, XK_Escape);
    int event, error, major, minor;
    if (!v || !ctrl || !XTestQueryExtension(keys, &event, &error, &major, &minor)) return 9;
    XkbSetDetectableAutoRepeat(keys, True, NULL);

    char *exe = g_file_read_link("/proc/self/exe", NULL);
    if (!exe) return 10;
    char *dir = g_path_get_dirname(exe);
    char *icon = g_build_filename(dir, "ctrlwheel.png", NULL);
    GdkPixbuf *pixbuf = gdk_pixbuf_new_from_file_at_scale(icon, 32, 32, TRUE, NULL);
    g_free(icon);
    g_free(dir);
    g_free(exe);
    if (!pixbuf) { fprintf(stderr, "Keep ctrlwheel.png next to CtrlWheel.\n"); return 10; }
    tray = gtk_status_icon_new_from_pixbuf(pixbuf);
    g_object_unref(pixbuf);
    gtk_status_icon_set_tooltip_text(tray, "CtrlWheel");
    g_signal_connect(tray, "popup-menu", G_CALLBACK(popup), NULL);
    g_signal_connect(tray, "activate", G_CALLBACK(activate), NULL);

    overlay = gtk_window_new(GTK_WINDOW_POPUP);
    gtk_window_set_title(GTK_WINDOW(overlay), "CtrlWheel");
    gtk_window_set_accept_focus(GTK_WINDOW(overlay), FALSE);
    gtk_window_set_keep_above(GTK_WINDOW(overlay), TRUE);
    gtk_widget_set_size_request(overlay, Width, Height);
    gtk_widget_set_app_paintable(overlay, TRUE);
    GdkVisual *visual = gdk_screen_get_rgba_visual(gtk_widget_get_screen(overlay));
    if (visual) gtk_widget_set_visual(overlay, visual);
    gtk_widget_realize(overlay);
    gdk_window_set_pass_through(gtk_widget_get_window(overlay), TRUE);
    surface = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, Width, Height);
    canvas = cairo_create(surface);
    g_signal_connect(overlay, "draw", G_CALLBACK(draw), NULL);
    board = gtk_clipboard_get(GDK_SELECTION_CLIPBOARD);
    int status = 0;
    if (smoke) {
        popup(tray, 0, 0, NULL);
        status = cw_smoke_test(session);
    } else {
        g_signal_connect(board, "owner-change", G_CALLBACK(changed), NULL);
        XErrorHandler previous = XSetErrorHandler(grabError);
        grab(true);
        XSync(keys, False);
        XSetErrorHandler(previous);
        g_unix_fd_add(ConnectionNumber(keys), G_IO_IN | G_IO_ERR | G_IO_HUP, input, NULL);
        g_unix_signal_add(SIGTERM, quitSignal, NULL);
        g_unix_signal_add(SIGINT, quitSignal, NULL);
        cw_tracking(false);
        gtk_main();
        grab(false);
        finishPaste();
        gtk_clipboard_store(board);
    }
    gtk_widget_destroy(overlay);
    cairo_destroy(canvas);
    cairo_surface_destroy(surface);
    g_object_unref(tray);
    g_free(pending);
    XCloseDisplay(keys);
    return status;
}
