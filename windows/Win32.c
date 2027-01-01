#include "Host.h"
#include <commctrl.h>
#include <ole2.h>
#include <uiautomationclient.h>
#include "../native/Smoke.h"

HWND host, overlay;
uint64_t session;
static HHOOK keyboard, mouse;
static bool tracking, held, dialog, swallowEscape, swallowButton, visible;
static HWND destination;
static NOTIFYICONDATAW tray = {sizeof(tray)};
static UINT taskbarCreated;
static const wchar_t className[] = L"CtrlWheelHost";
static volatile LONG generation, password;
static HANDLE checkFocus;

bool cw_smoke_visible(void) { return IsWindowVisible(overlay) != 0; }

void cw_show(void) {
    render();
    visible = IsWindowVisible(overlay) != 0;
}

void cw_hide(void) {
    ShowWindow(overlay, SW_HIDE);
    visible = false;
    endDrawing();
}

void cw_tracking(bool active) {
    tracking = active;
    if (!testing) SetTimer(host, Tick, active ? 15 : 250, NULL);
}

void cw_quit(void) { PostQuitMessage(0); }

static bool deliver(CWEvent event) {
    POINT pt = {0};
    if (tracking) GetCursorPos(&pt);
    return cw_event(session, event, GetTickCount64(), pt.x, -pt.y);
}

static bool down(int key) { return (GetAsyncKeyState(key) & 0x8000) != 0; }

static bool sendPaste(void) {
    bool ctrl = down(VK_CONTROL);
    INPUT events[4] = {0};
    UINT n = 0;
    if (!ctrl) events[n++].ki.wVk = VK_LCONTROL;
    events[n++].ki.wVk = 'V';
    events[n].ki.wVk = 'V';
    events[n++].ki.dwFlags = KEYEVENTF_KEYUP;
    if (!ctrl) {
        events[n].ki.wVk = VK_LCONTROL;
        events[n++].ki.dwFlags = KEYEVENTF_KEYUP;
    }
    for (UINT i = 0; i < n; i++) events[i].type = INPUT_KEYBOARD;
    return SendInput(n, events, sizeof(INPUT)) == n;
}

uint64_t cw_read_clipboard(uint8_t *buffer, size_t size) {
    return testing ? testRead(buffer, size) : readText(buffer, size);
}

void cw_paste(bool original, const uint8_t *text, size_t length) {
    if (testing) { testPaste(original, text, length, 0, 0); return; }
    if (original && GetForegroundWindow() == destination && restoreClipboard()) sendPaste();
}

void cw_paste_formats(const uint8_t *text, size_t length, const uint8_t *html, size_t hlen,
                      const uint8_t *rtf, size_t rlen) {
    if (testing) { testPaste(false, text, length, hlen, rlen); return; }
    if (GetForegroundWindow() != destination) return;
    if (writeFormats(text, length, html, hlen, rtf, rlen)) {
        if (GetForegroundWindow() != destination || !sendPaste()) restoreClipboard();
    }
}

static bool passwordEdit(void) {
    GUITHREADINFO info = {sizeof(info)};
    if (!GetGUIThreadInfo(0, &info) || !info.hwndFocus) return false;
    wchar_t name[64] = {0};
    GetClassNameW(info.hwndFocus, name, ARRAYSIZE(name));
    return (_wcsicmp(name, L"Edit") == 0 || _wcsnicmp(name, L"RichEdit", 8) == 0)
        && (GetWindowLongPtrW(info.hwndFocus, GWL_STYLE) & ES_PASSWORD);
}

// UI Automation for browsers and non-Edit controls runs outside the hook.
// The worker only queries IsPassword and never receives clipboard content.
static DWORD WINAPI focusWorker(void *unused) {
    CoInitializeEx(NULL, COINIT_MULTITHREADED);
    IUIAutomation *automation = NULL;
    if (FAILED(CoCreateInstance(&CLSID_CUIAutomation, NULL, CLSCTX_INPROC_SERVER,
                                &IID_IUIAutomation, (void **)&automation))) return 1;
    while (WaitForSingleObject(checkFocus, INFINITE) == WAIT_OBJECT_0) {
        LONG current = InterlockedCompareExchange(&generation, 0, 0);
        IUIAutomationElement *element = NULL;
        BOOL secret = FALSE;
        if (SUCCEEDED(automation->lpVtbl->GetFocusedElement(automation, &element)) && element) {
            element->lpVtbl->get_CurrentIsPassword(element, &secret);
            element->lpVtbl->Release(element);
        }
        if (secret) InterlockedExchange(&password, current);
    }
    automation->lpVtbl->Release(automation);
    CoUninitialize();
    return 0;
}

static LRESULT CALLBACK onKey(int code, WPARAM msg, LPARAM param) {
    KBDLLHOOKSTRUCT *key = (KBDLLHOOKSTRUCT *)param;
    if (code >= 0 && !(key->flags & LLKHF_INJECTED)) {
        bool up = (key->flags & LLKHF_UP) != 0;
        if (key->vkCode == VK_ESCAPE && (swallowEscape || visible)) {
            if (!up && !swallowEscape) deliver(CWEscape);
            swallowEscape = !up;
            return 1;
        }
        if (key->vkCode == 'V') {
            if (held) {
                if (up) {
                    held = false;
                    // Defer formatting and clipboard I/O until Windows exits the hook.
                    if (visible) PostMessageW(host, Pick, CWRelease, 0);
                    else deliver(CWRelease);
                }
                return 1;
            }
            if (!up && !dialog && !tracking && down(VK_CONTROL) && !down(VK_SHIFT) && !down(VK_MENU)
                && !down(VK_LWIN) && !down(VK_RWIN) && IsClipboardFormatAvailable(CF_UNICODETEXT)
                && !passwordEdit() && deliver(CWPress)) {
                destination = GetForegroundWindow();
                held = true;
                InterlockedIncrement(&generation);
                SetEvent(checkFocus);
                return 1;
            }
        }
        if (!up && held && tracking && !visible && key->vkCode != VK_LCONTROL && key->vkCode != VK_RCONTROL) {
            // Complete a quick paste before the following key if the user types ahead.
            deliver(CWRelease);
        }
    }
    return CallNextHookEx(keyboard, code, msg, param);
}

static LRESULT CALLBACK onMouse(int code, WPARAM msg, LPARAM param) {
    if (code >= 0) {
        if (swallowButton && (msg == WM_LBUTTONUP || msg == WM_RBUTTONUP)) {
            swallowButton = false;
            return 1;
        }
        if (visible && (msg == WM_LBUTTONDOWN || msg == WM_RBUTTONDOWN)) {
            swallowButton = true;
            PostMessageW(host, Pick, msg == WM_LBUTTONDOWN ? CWClick : CWEscape, 0);
            return 1;
        }
    }
    return CallNextHookEx(mouse, code, msg, param);
}

static void notify(void) {
    tray.uFlags |= NIF_INFO;
    wcscpy_s(tray.szInfoTitle, ARRAYSIZE(tray.szInfoTitle), L"CtrlWheel");
    wcscpy_s(tray.szInfo, ARRAYSIZE(tray.szInfo), L"Hold Ctrl+V to choose a paste format. Right-click the tray icon for settings.");
    Shell_NotifyIconW(NIM_MODIFY, &tray);
    tray.uFlags &= ~NIF_INFO;
}

static LRESULT CALLBACK windowProc(HWND window, UINT msg, WPARAM w, LPARAM l) {
    if (taskbarCreated && msg == taskbarCreated) {
        Shell_NotifyIconW(NIM_ADD, &tray);
        return 0;
    }
    switch (msg) {
        case WM_TIMER:
            if (w == Restore) restoreClipboard();
            if (w == Tick && !dialog) {
                if (tracking && destination != GetForegroundWindow()) deliver(CWReset);
                else if (tracking && generation == password) deliver(CWRelease);
                else deliver(CWTick);
            }
            return 0;
        case Pick:
            if (w == CWClick || w == CWRelease || w == CWEscape) deliver((CWEvent)w);
            return 0;
        case Color: dialog = true; chooseColor((uint32_t)w); dialog = false; return 0;
        case Opacity: chooseOpacity((unsigned)w); return 0;
        case Tray:
            if (l == WM_RBUTTONUP || l == WM_LBUTTONUP) showMenu();
            return 0;
        case Reload: cw_action(session, 40, 0); return 0;
        case Notify: notify(); return 0;
        case WM_CLOSE: cw_quit(); return 0;
    }
    return DefWindowProcW(window, msg, w, l);
}

uint8_t cw_run(uint64_t handle, bool smoke) {
    testing = smoke;
    session = handle;
    HINSTANCE exe = GetModuleHandleW(NULL);
    HICON icon = LoadIconW(exe, MAKEINTRESOURCEW(1));
    if (!icon) return 12;
    bool startup = false;
    if (!smoke) {
        int argc = 0;
        wchar_t **argv = CommandLineToArgvW(GetCommandLineW(), &argc);
        UINT command = Notify;
        if (argc > 1) {
            if (!_wcsicmp(argv[1], L"--quit")) command = WM_CLOSE;
            if (!_wcsicmp(argv[1], L"--reload")) command = Reload;
            startup = !_wcsicmp(argv[1], L"--startup");
        }
        LocalFree(argv);
        HANDLE single = CreateMutexW(NULL, FALSE, L"Local\\CtrlWheel.SingleInstance");
        if (!single || GetLastError() == ERROR_ALREADY_EXISTS || command != Notify) {
            HWND existing = FindWindowW(className, NULL);
            if (existing) PostMessageW(existing, command, 0, 0);
            return 0;
        }
    }

    OleInitialize(NULL);
    INITCOMMONCONTROLSEX init = {sizeof(init), ICC_BAR_CLASSES};
    InitCommonControlsEx(&init);
    WNDCLASSW cls = {.lpfnWndProc = windowProc, .hInstance = exe, .hIcon = icon, .lpszClassName = className};
    RegisterClassW(&cls);
    host = CreateWindowW(className, L"CtrlWheel", WS_POPUP, 0, 0, 0, 0, NULL, NULL, exe, NULL);
    overlay = CreateWindowExW(WS_EX_LAYERED | WS_EX_NOACTIVATE | WS_EX_TOOLWINDOW | WS_EX_TOPMOST | WS_EX_TRANSPARENT,
        L"STATIC", NULL, WS_POPUP, 0, 0, Width, Height, NULL, NULL, exe, NULL);
    if (!host || !overlay) return 13;
    if (smoke) return cw_smoke_test(session);

    tray.hWnd = host;
    tray.uID = 1;
    tray.uFlags = NIF_ICON | NIF_MESSAGE | NIF_TIP;
    tray.uCallbackMessage = Tray;
    tray.hIcon = icon;
    wcscpy_s(tray.szTip, ARRAYSIZE(tray.szTip), L"CtrlWheel");
    taskbarCreated = RegisterWindowMessageW(L"TaskbarCreated");
    if (!Shell_NotifyIconW(NIM_ADD, &tray)) return 14;
    checkFocus = CreateEventW(NULL, FALSE, FALSE, NULL);
    HANDLE worker = CreateThread(NULL, 0, focusWorker, NULL, 0, NULL);
    if (worker) CloseHandle(worker);
    keyboard = SetWindowsHookExW(WH_KEYBOARD_LL, onKey, exe, 0);
    mouse = SetWindowsHookExW(WH_MOUSE_LL, onMouse, exe, 0);
    if (!keyboard || !mouse) {
        Shell_NotifyIconW(NIM_DELETE, &tray);
        MessageBoxW(NULL, L"Could not register Ctrl+V.", L"CtrlWheel", MB_ICONERROR);
        return 15;
    }
    if (atStartup()) setStartup(true);
    cw_action(session, 41, 0);
    if (!startup) notify();
    cw_tracking(false);
    MSG message;
    while (GetMessageW(&message, NULL, 0, 0) > 0) {
        TranslateMessage(&message);
        DispatchMessageW(&message);
    }
    UnhookWindowsHookEx(keyboard);
    UnhookWindowsHookEx(mouse);
    restoreClipboard();
    Shell_NotifyIconW(NIM_DELETE, &tray);
    endDrawing();
    DestroyWindow(overlay);
    DestroyWindow(host);
    OleUninitialize();
    return 0;
}
