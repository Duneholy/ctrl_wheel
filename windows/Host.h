#pragma once
#define WIN32_LEAN_AND_MEAN
#define UNICODE
#define _UNICODE
#define COBJMACROS
#define _WIN32_WINNT 0x0A00
#include <windows.h>
#include <shellapi.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>
#include "../native/Bridge.h"

enum { Tray = WM_APP + 1, Color, Opacity, Reload, Notify, Pick, Tick = 1, Restore = 2 };
extern HWND host, overlay;
extern uint64_t session;
void showMenu(void);
void chooseColor(uint32_t color);
void chooseOpacity(unsigned opacity);
bool atStartup(void);
void setStartup(bool enabled);
void render(void);
void endDrawing(void);

static inline wchar_t *wide(const uint8_t *text, size_t n) {
    if (n > INT_MAX) return NULL;
    int count = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, (LPCCH)text, (int)n, NULL, 0);
    if (!count && n) return NULL;
    wchar_t *s = calloc((size_t)count + 1, sizeof(wchar_t));
    if (s && count) MultiByteToWideChar(CP_UTF8, 0, (LPCCH)text, (int)n, s, count);
    return s;
}
uint64_t readText(uint8_t *buffer, size_t size);
bool writeFormats(const uint8_t *text, size_t length, const uint8_t *html, size_t hlen,
                  const uint8_t *rtf, size_t rlen);
bool restoreClipboard(void);
