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
// Stateless rendering entry points exported by glass.blood.
typedef struct { double x, y; } CWGlassLight;
typedef struct { double material, tint, outline; } CWGlassOptics;
CWGlassOptics cw_glass_optics(uint64_t percent);
bool cw_glass_ink(bool dark, uint8_t *bytes, size_t length);
CWGlassLight cw_glass_light(double dx, double dy);
bool cw_glass_mask(uint64_t width, uint64_t height, double radius, double scale, uint8_t *bytes, size_t length);
double cw_glass_spring(double *values, size_t count);

bool CWCheckSurfaces(NSInteger value);
void CWUpdateLight(NSPoint screenPoint);
NSView *CWGlassSample(NSInteger value, NSColor *color);
void CWPreviewOpacity(NSInteger value);
