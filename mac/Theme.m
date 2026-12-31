#import "Bridge.h"
#import <ScreenCaptureKit/ScreenCaptureKit.h>

bool CWIsDark(NSAppearance *appearance) {
    return [[appearance bestMatchFromAppearancesWithNames:
        @[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]] isEqual:NSAppearanceNameDarkAqua];
}

// Read only geometry and ownership, in front-to-back order. A click on the
// desktop activates Finder even when a Finder window is open elsewhere.
static CGWindowID foregroundWindow(NSArray *windows, pid_t pid, BOOL finder, CGPoint cursor) {
    for (NSDictionary *window in windows) {
        if ([window[(__bridge id)kCGWindowOwnerPID] intValue] != pid ||
            [window[(__bridge id)kCGWindowLayer] intValue] != 0) continue;
        CGRect frame;
        if (!CGRectMakeWithDictionaryRepresentation((__bridge CFDictionaryRef)window[(__bridge id)kCGWindowBounds], &frame)
            || frame.size.width < 80 || frame.size.height < 80) continue;
        if (finder && !CGRectContainsPoint(frame, cursor)) continue;
        return [window[(__bridge id)kCGWindowNumber] unsignedIntValue];
    }
    return kCGNullWindowID;
}

enum { Columns = 48, Rows = 32 };

static NSAppearance *appearanceForImage(CGImageRef image, NSAppearance *fallback) {
    if (!image) return fallback;
    uint8_t rgba[Rows * Columns * 4] = {0};
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef context = CGBitmapContextCreate(rgba, Columns, Rows, 8, Columns * 4, space,
                                                 kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(space);
    if (!context) return fallback;
    CGContextDrawImage(context, CGRectMake(0, 0, Columns, Rows), image);
    CGContextRelease(context);
    bool dark = cw_window_dark(CWIsDark(fallback), rgba, sizeof(rgba));
    return [NSAppearance appearanceNamed:dark ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua];
}

void CWChooseAppearance(void (^result)(NSAppearance *)) {
    NSAppearance *system = NSApp.effectiveAppearance;
    if (CWTesting || ![NSUserDefaults.standardUserDefaults boolForKey:CWMatchWindow] ||
        IsSecureEventInputEnabled() || !CGPreflightScreenCaptureAccess()) {
        result(system);
        return;
    }
    NSRunningApplication *app = NSWorkspace.sharedWorkspace.frontmostApplication;
    NSPoint cursor = NSEvent.mouseLocation;
    cursor.y = NSMaxY(NSScreen.screens.firstObject.frame) - cursor.y;
    NSArray *windows = CFBridgingRelease(CGWindowListCopyWindowInfo(
        kCGWindowListOptionOnScreenOnly | kCGWindowListExcludeDesktopElements, kCGNullWindowID));
    CGWindowID target = foregroundWindow(windows, app.processIdentifier,
        [app.bundleIdentifier isEqualToString:@"com.apple.finder"], cursor);
    if (!target) { result(system); return; }

    // Only a hold that opens the wheel gets a sample. Never stall the event tap
    // or change colors after presentation if ScreenCaptureKit answers late.
    __block BOOL done = NO;
    void (^finish)(CGImageRef) = ^(CGImageRef image) {
        if (done) return;
        done = YES;
        result(appearanceForImage(image, system));
    };
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 180 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
        finish(NULL);
    });
    [SCShareableContent getShareableContentExcludingDesktopWindows:YES onScreenWindowsOnly:YES
        completionHandler:^(SCShareableContent *content, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (done) return;
            if (error || IsSecureEventInputEnabled() || !app.active || !CWOverlay.contentView.subviews.count) {
                finish(NULL);
                return;
            }
            for (SCWindow *window in content.windows) {
                if (window.windowID != target || window.owningApplication.processID != app.processIdentifier) continue;
                SCContentFilter *filter = [[SCContentFilter alloc] initWithDesktopIndependentWindow:window];
                SCStreamConfiguration *config = [SCStreamConfiguration new];
                config.width = Columns;
                config.height = Rows;
                // Fill the grid without letterboxing tall or ultrawide windows.
                config.scalesToFit = YES;
                config.preservesAspectRatio = NO;
                config.showsCursor = NO;
                config.ignoreShadowsSingleWindow = YES;
                [SCScreenshotManager captureImageWithFilter:filter configuration:config
                    completionHandler:^(CGImageRef image, NSError *failure) {
                    CGImageRef retained = failure || !image ? NULL : CGImageRetain(image);
                    dispatch_async(dispatch_get_main_queue(), ^{
                        finish(app.active ? retained : NULL);
                        if (retained) CGImageRelease(retained);
                    });
                }];
                return;
            }
            finish(NULL);
        });
    }];
}

// The smoke test does not request access or inspect other apps.
bool CWCheckThemes(void) {
    NSArray *windows = @[@{(__bridge id)kCGWindowOwnerPID:@42, (__bridge id)kCGWindowNumber:@17,
        (__bridge id)kCGWindowLayer:@0, (__bridge id)kCGWindowBounds:
        CFBridgingRelease(CGRectCreateDictionaryRepresentation(CGRectMake(40,40,400,300)))}];
    if (foregroundWindow(windows, 42, YES, CGPointZero) ||
        foregroundWindow(windows, 42, NO, CGPointZero) != 17 ||
        foregroundWindow(windows, 42, YES, CGPointMake(80, 80)) != 17) return false;
    NSAppearance *light = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
    NSAppearance *dark = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    if (appearanceForImage(NULL, light) != light || appearanceForImage(NULL, dark) != dark) return false;
    NSBitmapImageRep *image = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
        pixelsWide:Columns pixelsHigh:Rows bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES
        isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:Columns*4 bitsPerPixel:32];
    for (int i = 0; i < 2; i++) {
        memset(image.bitmapData, i ? 255 : 25, image.bytesPerPlane);
        for (NSInteger j = 3; j < image.bytesPerPlane; j += 4) image.bitmapData[j] = 255;
        if (CWIsDark(appearanceForImage(image.CGImage, i ? dark : light)) != (i == 0)) return false;
    }
    return true;
}
