#pragma once
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

typedef enum {
    CWPress, CWRepeat, CWRelease, CWEscape, CWClick, CWOtherClick, CWTick, CWReset
} CWEvent;
typedef struct { bool hooked, startup; } CWMenuStatus;
bool cw_event(uint64_t session, CWEvent event, uint64_t now, double x, double y);
void cw_menu(uint64_t session, const CWMenuStatus *status);
void cw_action(uint64_t session, uint64_t tag, uint64_t value);

// Zero-initialized, owned by the platform clipboard on the event thread.
typedef struct { uint64_t observed, temporary; bool seen, pending; } CWClipboard;
bool cw_clipboard_due(const CWClipboard *state, uint64_t revision);
bool cw_clipboard_observe(CWClipboard *state, uint64_t revision);
void cw_clipboard_stage(CWClipboard *state, uint64_t revision);
bool cw_clipboard_finish(CWClipboard *state, uint64_t revision, bool owner);

#if !defined(__APPLE__)
typedef struct { double x, y, width, height; } CWRect;
enum { Width = 360, Height = 856, MidX = Width / 2, MidY = Height / 2 };
uint8_t cw_run(uint64_t session, bool smoke);
void cw_tracking(bool active);
bool cw_clipboard_changed(void);
uint64_t cw_read_clipboard(uint8_t *buffer, size_t size);
void cw_paste(bool original, const uint8_t *text, size_t length);
CWRect cw_screen(void);
void cw_begin(double x, double y, const uint8_t *accent, size_t length, uint64_t opacity);
void cw_box(double x, double y, double w, double h, double radius, uint32_t rgb, uint64_t alpha);
void cw_text(double x, double y, double width, uint32_t size, uint32_t rgb, bool center,
             const uint8_t *text, size_t length);
void cw_show(void);
void cw_hide(void);
void cw_item(uint64_t parent, uint64_t tag, const uint8_t *title, size_t length, bool checked);
void cw_pick_color(const uint8_t *accent, size_t length);
void cw_pick_opacity(uint64_t opacity);
void cw_quit(void);
#endif
