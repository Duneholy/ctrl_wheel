#include "Host.h"
#include <math.h>

static HDC dc;
static HBITMAP image, original;
static uint32_t *pixels;
static POINT origin;
static double scale = 1;
static int width, height;

CWRect cw_screen(void) {
    POINT pt;
    GetCursorPos(&pt);
    HMONITOR display = MonitorFromPoint(pt, MONITOR_DEFAULTTONEAREST);
    MONITORINFO info = {sizeof(info)};
    GetMonitorInfoW(display, &info);
    RECT r = info.rcWork;
    return (CWRect){r.left / scale, -r.bottom / scale, (r.right - r.left) / scale, (r.bottom - r.top) / scale};
}

void endDrawing(void) {
    if (image) { SelectObject(dc, original); DeleteObject(image); }
    if (dc) DeleteDC(dc);
    dc = NULL;
    image = NULL;
    pixels = NULL;
}

void cw_begin(double x, double y, const uint8_t *accent, size_t length, uint64_t opacity) {
    width = (int)(Width * scale);
    height = (int)(Height * scale);
    origin = (POINT){(int)((x - MidX) * scale), (int)((-y - MidY) * scale)};
    if (!image) {
        dc = CreateCompatibleDC(NULL);
        BITMAPINFO info = {.bmiHeader = {sizeof(BITMAPINFOHEADER), width, -height, 1, 32, BI_RGB}};
        image = CreateDIBSection(dc, &info, DIB_RGB_COLORS, (void **)&pixels, NULL, 0);
        if (!image) { endDrawing(); return; }
        original = SelectObject(dc, image);
    }
    memset(pixels, 0, width * height * sizeof(uint32_t));
}

// UpdateLayeredWindow consumes premultiplied BGRA, including at rounded edges.
static void blend(uint32_t *pixel, uint32_t rgb, unsigned a) {
    uint32_t p = *pixel, inv = 255 - a;
    unsigned b = ((rgb & 255) * a + (p & 255) * inv) / 255;
    unsigned g = (((rgb >> 8) & 255) * a + ((p >> 8) & 255) * inv) / 255;
    unsigned r = (((rgb >> 16) & 255) * a + ((p >> 16) & 255) * inv) / 255;
    *pixel = ((a + (p >> 24) * inv / 255) << 24) | (r << 16) | (g << 8) | b;
}

void cw_box(double x, double y, double w, double h, double radius, uint32_t rgb, uint64_t alpha) {
    if (!pixels) return;
    double left = (MidX + x) * scale, top = (MidY + y) * scale;
    double right = left + w * scale, bottom = top + h * scale, r = radius * scale;
    for (int j = max((int)top, 0); j < min((int)ceil(bottom), height); j++) {
        double dy = fmax(0, fmax(top + r - j - .5, j + .5 - bottom + r));
        for (int i = max((int)left, 0); i < min((int)ceil(right), width); i++) {
            double dx = fmax(0, fmax(left + r - i - .5, i + .5 - right + r));
            double coverage = fmin(1, fmax(0, r + .5 - sqrt(dx * dx + dy * dy)));
            blend(pixels + j * width + i, rgb, (unsigned)(alpha * 255 * coverage / 100));
        }
    }
}

void cw_text(double x, double y, double w, uint32_t size, uint32_t rgb, bool center,
             const uint8_t *bytes, size_t length) {
    if (!pixels) return;
    wchar_t *text = wide(bytes, length);
    if (!text) return;
    int x0 = (int)((MidX + x) * scale), y0 = (int)((MidY + y) * scale);
    int tw = (int)(w * scale), th = (int)((size + 8) * scale);
    HDC mask = CreateCompatibleDC(dc);
    BITMAPINFO info = {.bmiHeader = {sizeof(BITMAPINFOHEADER), tw, -th, 1, 32, BI_RGB}};
    uint32_t *bits = NULL;
    HBITMAP bmp = CreateDIBSection(mask, &info, DIB_RGB_COLORS, (void **)&bits, NULL, 0);
    if (!bmp) { DeleteDC(mask); free(text); return; }
    HGDIOBJ old = SelectObject(mask, bmp);
    HFONT font = CreateFontW(-(int)(size * scale), 0, 0, 0, center ? FW_SEMIBOLD : FW_NORMAL,
        FALSE, FALSE, FALSE, DEFAULT_CHARSET, 0, 0, ANTIALIASED_QUALITY, 0,
        size > 16 && text[0] > 127 ? L"Segoe UI Symbol" : L"Segoe UI");
    HGDIOBJ prev = SelectObject(mask, font);
    SetTextColor(mask, RGB(255,255,255));
    SetBkColor(mask, 0);
    RECT rect = {0, 0, tw, th};
    DrawTextW(mask, text, -1, &rect, DT_SINGLELINE | DT_VCENTER | DT_END_ELLIPSIS | DT_NOPREFIX |
              (center ? DT_CENTER : DT_LEFT));
    GdiFlush();
    for (int j = 0; j < th; j++) {
        int row = y0 - th / 2 + j;
        if (row < 0 || row >= height) continue;
        for (int i = 0; i < tw; i++) {
            int col = x0 + i;
            unsigned a = bits[j * tw + i] & 255;
            if (a && col >= 0 && col < width) blend(pixels + row * width + col, rgb, a);
        }
    }
    SelectObject(mask, prev);
    SelectObject(mask, old);
    DeleteObject(font);
    DeleteObject(bmp);
    DeleteDC(mask);
    free(text);
}

void render(void) {
    if (!pixels) return;
    SIZE bounds = {width, height};
    POINT source = {0,0};
    BLENDFUNCTION blend = {AC_SRC_OVER, 0, 255, AC_SRC_ALPHA};
    UpdateLayeredWindow(overlay, NULL, &origin, &bounds, dc, &source, 0, &blend, ULW_ALPHA);
    ShowWindow(overlay, SW_SHOWNOACTIVATE);
}
