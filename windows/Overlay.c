#include "Host.h"

// One call per shape or glyph mask, directly on the top-down GDI bitmaps.
void cw_raster_box(uint32_t *pixels, size_t count, uint64_t width, const CWRect *bounds,
                   double radius, uint32_t rgb, uint64_t percent);
void cw_raster_text(uint32_t *pixels, size_t count, uint64_t width, int32_t x, int32_t y,
                    const uint32_t *mask, size_t length, uint64_t stride, uint32_t rgb);

static HDC dc;
static HBITMAP image, original;
static uint32_t *pixels;
static POINT origin;

CWRect cw_screen(void) {
    POINT pt;
    GetCursorPos(&pt);
    HMONITOR display = MonitorFromPoint(pt, MONITOR_DEFAULTTONEAREST);
    MONITORINFO info = {sizeof(info)};
    GetMonitorInfoW(display, &info);
    RECT r = info.rcWork;
    return (CWRect){r.left, -r.bottom, r.right - r.left, r.bottom - r.top};
}

void endDrawing(void) {
    if (image) { SelectObject(dc, original); DeleteObject(image); }
    if (dc) DeleteDC(dc);
    dc = NULL;
    image = NULL;
    pixels = NULL;
}

void cw_begin(double x, double y, const uint8_t *accent, size_t length, uint64_t opacity) {
    origin = (POINT){(int)(x - MidX), (int)(-y - MidY)};
    if (!image) {
        dc = CreateCompatibleDC(NULL);
        if (!dc) return;
        BITMAPINFO info = {.bmiHeader = {sizeof(BITMAPINFOHEADER), Width, -Height, 1, 32, BI_RGB}};
        image = CreateDIBSection(dc, &info, DIB_RGB_COLORS, (void **)&pixels, NULL, 0);
        if (!image) { endDrawing(); return; }
        original = SelectObject(dc, image);
    }
    memset(pixels, 0, Width * Height * sizeof(uint32_t));
}

void cw_box(double x, double y, double w, double h, double radius, uint32_t rgb, uint64_t alpha) {
    CWRect bounds = {MidX + x, MidY + y, w, h};
    if (pixels) cw_raster_box(pixels, Width * Height, Width, &bounds, radius, rgb, alpha);
}

void cw_text(double x, double y, double w, uint32_t size, uint32_t rgb, bool center,
             const uint8_t *bytes, size_t length) {
    if (!pixels) return;
    wchar_t *text = wide(bytes, length);
    if (!text) return;
    int x0 = (int)(MidX + x), y0 = (int)(MidY + y);
    int tw = (int)w, th = (int)size + 8;
    HDC mask = CreateCompatibleDC(dc);
    if (!mask) { free(text); return; }
    BITMAPINFO info = {.bmiHeader = {sizeof(BITMAPINFOHEADER), tw, -th, 1, 32, BI_RGB}};
    uint32_t *bits = NULL;
    HBITMAP bmp = CreateDIBSection(mask, &info, DIB_RGB_COLORS, (void **)&bits, NULL, 0);
    if (!bmp) { DeleteDC(mask); free(text); return; }
    HGDIOBJ old = SelectObject(mask, bmp);
    HFONT font = CreateFontW(-(int)size, 0, 0, 0, center ? FW_SEMIBOLD : FW_NORMAL,
        FALSE, FALSE, FALSE, DEFAULT_CHARSET, 0, 0, ANTIALIASED_QUALITY, 0,
        size > 16 && text[0] > 127 ? L"Segoe UI Symbol" : L"Segoe UI");
    HGDIOBJ prev = SelectObject(mask, font);
    SetTextColor(mask, RGB(255,255,255));
    SetBkColor(mask, 0);
    RECT rect = {0, 0, tw, th};
    DrawTextW(mask, text, -1, &rect, DT_SINGLELINE | DT_VCENTER | DT_END_ELLIPSIS | DT_NOPREFIX |
              (center ? DT_CENTER : DT_LEFT));
    GdiFlush();
    cw_raster_text(pixels, Width * Height, Width, x0, y0 - th / 2, bits, (size_t)tw * th, tw, rgb);
    SelectObject(mask, prev);
    SelectObject(mask, old);
    DeleteObject(font);
    DeleteObject(bmp);
    DeleteDC(mask);
    free(text);
}

void render(void) {
    if (!pixels) return;
    SIZE bounds = {Width, Height};
    POINT source = {0,0};
    BLENDFUNCTION blend = {AC_SRC_OVER, 0, 255, AC_SRC_ALPHA};
    UpdateLayeredWindow(overlay, NULL, &origin, &bounds, dc, &source, 0, &blend, ULW_ALPHA);
    ShowWindow(overlay, SW_SHOWNOACTIVATE);
}
