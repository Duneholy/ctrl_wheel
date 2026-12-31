#include "Host.h"
#include <ole2.h>

typedef struct { UINT format; HANDLE data; } Format;
static Format *saved;
static size_t count;
static DWORD observed, temporary;
static const wchar_t *markers[] = {
    L"ExcludeClipboardContentFromMonitorProcessing", L"CanIncludeInClipboardHistory", L"CanUploadToCloudClipboard"
};

static void releaseData(UINT format, HANDLE data) {
    if (!data) return;
    if (format == CF_BITMAP || format == CF_PALETTE || format == CF_DSPBITMAP) DeleteObject(data);
    else if (format == CF_ENHMETAFILE || format == CF_DSPENHMETAFILE) DeleteEnhMetaFile(data);
    else {
        if (format == CF_METAFILEPICT || format == CF_DSPMETAFILEPICT) {
            METAFILEPICT *m = GlobalLock(data);
            if (m) { DeleteMetaFile(m->hMF); GlobalUnlock(data); }
        }
        GlobalFree(data);
    }
}

static void clearBackup(void) {
    for (size_t i = 0; i < count; i++) releaseData(saved[i].format, saved[i].data);
    free(saved);
    saved = NULL;
    count = 0;
    temporary = 0;
}

static bool put(UINT format, const void *bytes, size_t length, size_t terminator) {
    HGLOBAL data = GlobalAlloc(GMEM_MOVEABLE | GMEM_ZEROINIT, length + terminator);
    if (!data) return false;
    void *p = GlobalLock(data);
    if (!p) { GlobalFree(data); return false; }
    memcpy(p, bytes, length);
    GlobalUnlock(data);
    if (!SetClipboardData(format, data)) { GlobalFree(data); return false; }
    return true;
}

static void markPrivate(void) {
    DWORD zero = 0;
    for (unsigned i = 0; i < ARRAYSIZE(markers); i++)
        put(RegisterClipboardFormatW(markers[i]), &zero, sizeof(zero), 0);
}

bool cw_clipboard_changed(void) {
    DWORD now = GetClipboardSequenceNumber();
    return now != observed && now != temporary;
}

bool restoreClipboard(void) {
    if (!saved) return true;
    if (!OpenClipboard(host)) return false;
    if (GetClipboardSequenceNumber() == temporary && GetClipboardOwner() == host) {
        EmptyClipboard();
        for (size_t i = 0; i < count; i++) {
            if (SetClipboardData(saved[i].format, saved[i].data)) saved[i].data = NULL;
        }
        markPrivate();
    }
    CloseClipboard();
    if (GetClipboardOwner() == host) observed = GetClipboardSequenceNumber();
    clearBackup();
    KillTimer(host, Restore);
    return true;
}

uint64_t readText(uint8_t *buffer, size_t size) {
    static char *pending;
    static size_t n;
    if (size) {
        if (n == size && pending) memcpy(buffer, pending, n);
        free(pending);
        pending = NULL;
        return n;
    }
    if (!restoreClipboard() || !OpenClipboard(host)) return 0;
    observed = GetClipboardSequenceNumber();
    n = 0;
    HANDLE data = GetClipboardData(CF_UNICODETEXT);
    wchar_t *text = data ? GlobalLock(data) : NULL;
    if (text) {
        size_t limit = GlobalSize(data) / sizeof(*text);
        size_t len = wcsnlen(text, limit);
        if (len && len <= INT_MAX) {
            int bytes = WideCharToMultiByte(CP_UTF8, 0, text, (int)len, NULL, 0, NULL, NULL);
            pending = bytes > 0 ? malloc(bytes) : NULL;
            if (pending) n = WideCharToMultiByte(CP_UTF8, 0, text, (int)len, pending, bytes, NULL, NULL);
        }
        GlobalUnlock(data);
    }
    CloseClipboard();
    return n;
}

static bool snapshot(void) {
    int capacity = CountClipboardFormats();
    if (capacity < 0) return false;
    saved = calloc((size_t)capacity + 1, sizeof(*saved));
    if (!saved) return false;
    for (UINT f = EnumClipboardFormats(0); f; f = EnumClipboardFormats(f)) {
        if (f == CF_OWNERDISPLAY || (f >= CF_GDIOBJFIRST && f <= CF_GDIOBJLAST)) continue;
        HANDLE data = GetClipboardData(f);
        HANDLE copy = data ? OleDuplicateData(data, (CLIPFORMAT)f, GMEM_MOVEABLE) : NULL;
        if (!copy || count >= (size_t)capacity) {
            releaseData(f, copy);
            clearBackup();
            return false;
        }
        saved[count++] = (Format){f, copy};
    }
    return true;
}

bool writeFormats(const uint8_t *text, size_t length, const uint8_t *html, size_t hlen,
                  const uint8_t *rtf, size_t rlen) {
    if (!restoreClipboard()) return false;
    wchar_t *s = wide(text, length);
    if (!s || !OpenClipboard(host)) { free(s); return false; }
    if (!snapshot() || !EmptyClipboard()) {
        clearBackup();
        CloseClipboard();
        free(s);
        return false;
    }
    bool ok = put(CF_UNICODETEXT, s, wcslen(s) * sizeof(*s), sizeof(*s));
    free(s);
    if (hlen) put(RegisterClipboardFormatW(L"HTML Format"), html, hlen, 1);
    if (rlen) put(RegisterClipboardFormatW(L"Rich Text Format"), rtf, rlen, 1);
    markPrivate();
    // Closing a Unicode clipboard may synthesize additional Windows formats
    // and advance the sequence. Record the final number, then recheck the owner.
    CloseClipboard();
    temporary = GetClipboardSequenceNumber();
    SetTimer(host, Restore, 700, NULL);
    if (!ok) restoreClipboard();
    return ok;
}
