// Run only on a disposable Windows Actions runner. Uses the real system clipboard.
#include "windows/Host.h"
#undef NDEBUG
#include <assert.h>
#include <stdio.h>

HWND host;
static void copy(const wchar_t *s) {
    size_t size = (wcslen(s) + 1) * sizeof(*s);
    HGLOBAL data = GlobalAlloc(GMEM_MOVEABLE, size);
    assert(data);
    memcpy(GlobalLock(data), s, size);
    GlobalUnlock(data);
    assert(OpenClipboard(host));
    assert(EmptyClipboard());
    assert(SetClipboardData(CF_UNICODETEXT, data));
    assert(CloseClipboard());
}

static void expect(const char *step, const char *s) {
    uint8_t bytes[128] = {0};
    size_t n = readText(NULL, 0);
    fprintf(stderr, "%s: got %zu bytes, expected %zu, seq %lu, owner %d\n",
            step, n, strlen(s), GetClipboardSequenceNumber(), GetClipboardOwner() == host);
    assert(n == strlen(s) && n < sizeof(bytes));
    assert(readText(bytes, n) == n);
    assert(memcmp(s, bytes, n) == 0);
}

void cw_check_clipboard(void) {
    host = CreateWindowW(L"STATIC", NULL, 0, 0, 0, 0, 0, HWND_MESSAGE, NULL, NULL, NULL);
    assert(host);
    const uint8_t text[] = "A\tB\r\n1\t2";
    const uint8_t html[] = "<table></table>";
    const uint8_t rtf[] = "{\\rtf1 }";
    copy(L"Имя,Qty\r\nДва,2");
    assert(cw_clipboard_changed());
    expect("original", "Имя,Qty\r\nДва,2");
    assert(!cw_clipboard_changed());
    assert(writeFormats(text, sizeof(text)-1, html, sizeof(html)-1, rtf, sizeof(rtf)-1));
    assert(!cw_clipboard_changed());
    assert(OpenClipboard(host));
    fprintf(stderr, "After write: seq %lu, owner %d\n", GetClipboardSequenceNumber(), GetClipboardOwner() == host);
    HGLOBAL clip = GetClipboardData(CF_UNICODETEXT);
    assert(clip && !wcscmp(GlobalLock(clip), L"A\tB\r\n1\t2"));
    GlobalUnlock(clip);
    assert(IsClipboardFormatAvailable(RegisterClipboardFormatW(L"HTML Format")));
    assert(IsClipboardFormatAvailable(RegisterClipboardFormatW(L"Rich Text Format")));
    assert(CloseClipboard());
    fprintf(stderr, "Before restore: seq %lu, owner %d\n", GetClipboardSequenceNumber(), GetClipboardOwner() == host);
    assert(restoreClipboard());
    assert(!cw_clipboard_changed());
    expect("restored", "Имя,Qty\r\nДва,2");
    assert(writeFormats(text, sizeof(text)-1, NULL, 0, NULL, 0));
    copy(L"New copy");
    fprintf(stderr, "Before restore: seq %lu, owner %d\n", GetClipboardSequenceNumber(), GetClipboardOwner() == host);
    assert(restoreClipboard());
    assert(cw_clipboard_changed());
    expect("newer", "New copy");
    DestroyWindow(host);
    puts("Clipboard format, restoration and newer copy checks passed");
}
