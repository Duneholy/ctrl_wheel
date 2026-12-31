#include "Host.h"
#include <commctrl.h>
#include <commdlg.h>

static const wchar_t runKey[] = L"Software\\Microsoft\\Windows\\CurrentVersion\\Run";
static HMENU menus[4];

bool atStartup(void) {
    DWORD size = 0;
    return RegGetValueW(HKEY_CURRENT_USER, runKey, L"CtrlWheel", RRF_RT_REG_SZ, NULL, NULL, &size) == ERROR_SUCCESS;
}

void setStartup(bool enabled) {
    if (!enabled) {
        RegDeleteKeyValueW(HKEY_CURRENT_USER, runKey, L"CtrlWheel");
        return;
    }
    wchar_t exe[4096], cmd[4120];
    DWORD n = GetModuleFileNameW(NULL, exe, ARRAYSIZE(exe));
    if (!n || n >= ARRAYSIZE(exe)) return;
    swprintf(cmd, ARRAYSIZE(cmd), L"\"%ls\" --startup", exe);
    RegSetKeyValueW(HKEY_CURRENT_USER, runKey, L"CtrlWheel", REG_SZ, cmd, (DWORD)((wcslen(cmd)+1)*sizeof(*cmd)));
}

void cw_startup(bool first) { setStartup(first || !atStartup()); }

void cw_item(uint64_t parent, uint64_t tag, const uint8_t *title, size_t length, bool checked) {
    if (!length) { AppendMenuW(menus[parent], MF_SEPARATOR, 0, NULL); return; }
    wchar_t *label = wide(title, length);
    if (!label) return;
    UINT flags = MF_STRING | (checked ? MF_CHECKED : 0) | (tag ? 0 : MF_GRAYED);
    if (tag == 2 || tag == 3) {
        menus[tag] = CreatePopupMenu();
        AppendMenuW(menus[parent], flags | MF_POPUP, (UINT_PTR)menus[tag], label);
    } else AppendMenuW(menus[parent], flags, tag, label);
    free(label);
}

void showMenu(void) {
    menus[0] = CreatePopupMenu();
    CWMenuStatus status = {true, atStartup()};
    cw_menu(session, &status);
    POINT p;
    GetCursorPos(&p);
    SetForegroundWindow(host);
    UINT tag = TrackPopupMenu(menus[0], TPM_RETURNCMD | TPM_RIGHTBUTTON, p.x, p.y, 0, host, NULL);
    DestroyMenu(menus[0]);
    PostMessageW(host, WM_NULL, 0, 0);
    if (tag) cw_action(session, tag, 0);
}

void cw_pick_color(const uint8_t *accent, size_t length) {
    char hex[7] = {0};
    memcpy(hex, accent, min(length, 6));
    PostMessageW(host, Color, strtoul(hex, NULL, 16), 0);
}

void chooseColor(uint32_t color) {
    static COLORREF custom[16];
    CHOOSECOLORW picker = {sizeof(picker)};
    picker.hwndOwner = host;
    picker.rgbResult = RGB(color >> 16, color >> 8, color);
    picker.lpCustColors = custom;
    picker.Flags = CC_FULLOPEN | CC_RGBINIT;
    if (ChooseColorW(&picker)) {
        COLORREF c = picker.rgbResult;
        cw_action(session, 16, (GetRValue(c) << 16) | (GetGValue(c) << 8) | GetBValue(c));
    }
}

void cw_pick_opacity(uint64_t opacity) { PostMessageW(host, Opacity, opacity, 0); }

static LRESULT CALLBACK sliderProc(HWND window, UINT msg, WPARAM w, LPARAM l) {
    HWND slider = GetDlgItem(window, 10);
    if (msg == WM_COMMAND && (LOWORD(w) == IDOK || LOWORD(w) == IDCANCEL)) {
        if (LOWORD(w) == IDOK) cw_action(session, 17, SendMessageW(slider, TBM_GETPOS, 0, 0));
        DestroyWindow(window);
        return 0;
    }
    if (msg == WM_HSCROLL) {
        wchar_t title[64];
        swprintf(title, 64, L"Wheel opacity: %d%%", (int)SendMessageW(slider, TBM_GETPOS, 0, 0));
        SetWindowTextW(window, title);
        return 0;
    }
    return DefWindowProcW(window, msg, w, l);
}

void chooseOpacity(unsigned opacity) {
    HINSTANCE exe = GetModuleHandleW(NULL);
    WNDCLASSW cls = {.lpfnWndProc = sliderProc, .hInstance = exe, .lpszClassName = L"CtrlWheelOpacity",
                     .hCursor = LoadCursorW(NULL, IDC_ARROW), .hbrBackground = (HBRUSH)(COLOR_BTNFACE + 1)};
    RegisterClassW(&cls);
    HWND window = CreateWindowExW(WS_EX_TOOLWINDOW, cls.lpszClassName, L"Wheel opacity",
        WS_CAPTION | WS_SYSMENU, (GetSystemMetrics(SM_CXSCREEN)-360)/2, (GetSystemMetrics(SM_CYSCREEN)-136)/2,
        360, 136, host, NULL, exe, NULL);
    DWORD style = WS_CHILD | WS_VISIBLE | WS_TABSTOP;
    HWND slider = CreateWindowExW(0, TRACKBAR_CLASSW, NULL, style | TBS_AUTOTICKS,
        14, 14, 318, 42, window, (HMENU)10, exe, NULL);
    SendMessageW(slider, TBM_SETRANGE, TRUE, MAKELPARAM(10,100));
    SendMessageW(slider, TBM_SETTICFREQ, 10, 0);
    SendMessageW(slider, TBM_SETPOS, TRUE, opacity);
    SendMessageW(window, WM_HSCROLL, 0, 0);
    CreateWindowW(L"BUTTON", L"Apply", style | BS_DEFPUSHBUTTON, 150, 62, 84, 28, window, (HMENU)IDOK, exe, NULL);
    CreateWindowW(L"BUTTON", L"Cancel", style, 244, 62, 84, 28, window, (HMENU)IDCANCEL, exe, NULL);
    ShowWindow(window, SW_SHOW);
    SetFocus(slider);
}
