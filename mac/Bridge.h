#pragma once
#import <AppKit/AppKit.h>
#import <Carbon/Carbon.h>

#include "../native/Bridge.h"
extern bool cw_hint_dismissed(uint64_t handle);

static inline NSString *CWString(const uint8_t *bytes, size_t length) {
    return [[NSString alloc] initWithBytes:bytes length:length encoding:NSUTF8StringEncoding] ?: @"";
}

static inline NSColor *CWColor(const uint8_t *bytes, size_t length) {
    unsigned hex = 0;
    [[NSScanner scannerWithString:CWString(bytes, length)] scanHexInt:&hex];
    return [NSColor colorWithSRGBRed:(hex >> 16) / 255.0 green:((hex >> 8) & 255) / 255.0
                                blue:(hex & 255) / 255.0 alpha:1];
}

enum { CWPasteMark = 0xC711 };
extern NSPanel *CWOverlay;
extern NSPasteboard *CWBoard;
extern bool CWTesting;
extern NSUInteger CWTestPastes;
void CWRestoreClipboard(void);
void cw_hide(void);
