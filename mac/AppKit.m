#import "Bridge.h"
#import <ServiceManagement/ServiceManagement.h>
#import <ApplicationServices/ApplicationServices.h>

bool CWTesting;
static uint64_t session;
static NSStatusItem *tray;
static CFMachPortRef tap;
static NSTimer *timer;
static BOOL tracking;
static BOOL inDialog;
static CGEventType swallowUp;

@interface CtrlWheel : NSObject <NSApplicationDelegate, NSMenuDelegate>
@property NSTextField *readout;
- (void)selectItem:(NSMenuItem *)sender;
@end

// Items added manually in System Settings are stored in the user's login list.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
int isManualLoginItem(void) {
    LSSharedFileListRef list = LSSharedFileListCreate(NULL, kLSSharedFileListSessionLoginItems, NULL);
    if (!list) return 0;
    NSArray *items = CFBridgingRelease(LSSharedFileListCopySnapshot(list, NULL));
    CFRelease(list);
    NSURL *bundle = NSBundle.mainBundle.bundleURL.URLByResolvingSymlinksInPath;
    for (id entry in items) {
        NSURL *url = CFBridgingRelease(LSSharedFileListItemCopyResolvedURL(
            (__bridge LSSharedFileListItemRef)entry,
            kLSSharedFileListNoUserInteraction | kLSSharedFileListDoNotMountVolumes, NULL));
        if ([url.URLByResolvingSymlinksInPath.path isEqualToString:bundle.path]) return 1;
    }
    return 0;
}
#pragma clang diagnostic pop

static bool deliver(CWEvent event) {
    NSPoint p = tracking ? NSEvent.mouseLocation : NSZeroPoint;
    uint64_t now = (uint64_t)(NSProcessInfo.processInfo.systemUptime * 1000);
    bool handled = cw_event(session, event, now, p.x, p.y);
    if (tracking && event == CWTick) CWUpdateLight(p);
    return handled;
}

void cw_tracking(bool active) {
    tracking = active;
    if (CWTesting) return;
    [timer invalidate];
    timer = [NSTimer timerWithTimeInterval:active ? 1.0/60 : 0.15 repeats:YES block:^(__unused NSTimer *t) {
        if (inDialog || !tap) return;
        if (IsSecureEventInputEnabled()) {
            if (tracking) deliver(CWReset);
            return;
        }
        deliver(CWTick);
    }];
    [NSRunLoop.mainRunLoop addTimer:timer forMode:NSRunLoopCommonModes];
}

static CGEventRef filter(__unused CGEventTapProxy proxy, CGEventType type, CGEventRef event, __unused void *ctx) {
    if (type == kCGEventTapDisabledByTimeout || type == kCGEventTapDisabledByUserInput) {
        swallowUp = 0;
        deliver(CWReset);
        CGEventTapEnable(tap, true);
        return event;
    }
    if (CGEventGetIntegerValueField(event, kCGEventSourceUserData) == CWPasteMark) return event;
    if (swallowUp && type == swallowUp) { swallowUp = 0; return NULL; }
    if (inDialog || (!CWTesting && IsSecureEventInputEnabled())) return event;
    if (type == kCGEventKeyDown || type == kCGEventKeyUp) {
        int64_t key = CGEventGetIntegerValueField(event, kCGKeyboardEventKeycode);
        if (key == kVK_Escape && type == kCGEventKeyDown && tracking)
            return deliver(CWEscape) ? NULL : event;
        if (key != kVK_ANSI_V) return event;
        if (type == kCGEventKeyUp) return tracking && deliver(CWRelease) ? NULL : event;
        if (CGEventGetIntegerValueField(event, kCGKeyboardEventAutorepeat))
            return tracking && deliver(CWRepeat) ? NULL : event;
        CGEventFlags mods = kCGEventFlagMaskCommand | kCGEventFlagMaskControl |
                            kCGEventFlagMaskShift | kCGEventFlagMaskAlternate;
        if ((CGEventGetFlags(event) & mods) != kCGEventFlagMaskCommand) return event;
        return deliver(CWPress) ? NULL : event;
    }
    if (tracking && (type == kCGEventLeftMouseDown || type == kCGEventRightMouseDown ||
                     type == kCGEventOtherMouseDown)) {
        if (deliver(type == kCGEventLeftMouseDown ? CWClick : CWOtherClick)) {
            swallowUp = type == kCGEventLeftMouseDown ? kCGEventLeftMouseUp :
                type == kCGEventRightMouseDown ? kCGEventRightMouseUp : kCGEventOtherMouseUp;
            return NULL;
        }
    }
    return event;
}

static void installTap(void) {
    if (tap && CFMachPortIsValid(tap)) {
        if (!CGEventTapIsEnabled(tap)) CGEventTapEnable(tap, true);
        return;
    }
    if (tap) { CFRelease(tap); tap = NULL; deliver(CWReset); }
    if (!AXIsProcessTrusted() || !CGPreflightListenEventAccess()) return;
    CGEventMask mask = CGEventMaskBit(kCGEventKeyDown) | CGEventMaskBit(kCGEventKeyUp) |
        CGEventMaskBit(kCGEventLeftMouseDown) | CGEventMaskBit(kCGEventLeftMouseUp) |
        CGEventMaskBit(kCGEventRightMouseDown) | CGEventMaskBit(kCGEventRightMouseUp) |
        CGEventMaskBit(kCGEventOtherMouseDown) | CGEventMaskBit(kCGEventOtherMouseUp);
    tap = CGEventTapCreate(kCGSessionEventTap, kCGHeadInsertEventTap, kCGEventTapOptionDefault, mask, filter, NULL);
    if (!tap) return;
    CFRunLoopSourceRef source = CFMachPortCreateRunLoopSource(NULL, tap, 0);
    if (!source) { CFRelease(tap); tap = NULL; return; }
    CFRunLoopAddSource(CFRunLoopGetMain(), source, kCFRunLoopCommonModes);
    CFRelease(source);
    CGEventTapEnable(tap, true);
    if (cw_hint_dismissed(session)) cw_action(session, 32, 0);
}

void cw_retry(void) { dispatch_async(dispatch_get_main_queue(), ^{ installTap(); }); }
void cw_quit(void) { dispatch_async(dispatch_get_main_queue(), ^{ [NSApp terminate:nil]; }); }
static void chooseThemeAccess(void) {
    inDialog = YES;
    NSAlert *alert = [NSAlert new];
    alert.messageText = @"Match the active window’s theme?";
    alert.informativeText = @"With Screen Recording permission, CtrlWheel checks a 48 × 32 image of the active window when the wheel opens. It never saves or sends the image. You can also use the Mac’s appearance everywhere.";
    [alert addButtonWithTitle:@"Match Active Window"];
    [alert addButtonWithTitle:@"Use System Theme"];
    [NSApp activate];
    BOOL match = [alert runModal] == NSAlertFirstButtonReturn;
    [NSUserDefaults.standardUserDefaults setBool:match forKey:CWMatchWindow];
    if (match && !CGPreflightScreenCaptureAccess() && !CGRequestScreenCaptureAccess()) {
        cw_action(session, 26, 0);
    }
    inDialog = NO;
}

void cw_theme_prompt(void) { dispatch_async(dispatch_get_main_queue(), ^{ chooseThemeAccess(); }); }

static uint64_t requested;

static void checkAccess(void) {
    if (inDialog || tracking) return;
    installTap();
    BOOL hooked = tap && CGEventTapIsEnabled(tap);
    if (!hooked && cw_hint_dismissed(session)) return;
    BOOL answered = [NSUserDefaults.standardUserDefaults objectForKey:CWMatchWindow] != nil;
    CWMacAccess state = { .accessible = AXIsProcessTrusted(), .input = CGPreflightListenEventAccess(),
                          .hooked = hooked, .themeAnswered = answered };
    uint64_t step = cw_permission_step(&state);
    if (step == requested) return;
    requested = step;
    if (step == 25) { chooseThemeAccess(); return; }
    if (!step || step == 24) return;
    // The timer advances to the next step after macOS reports a grant.
    // Do not reopen a denied prompt on every timer tick.
    inDialog = YES;
    NSAlert *alert = [NSAlert new];
    alert.messageText = step == 21 ? @"Allow CtrlWheel to paste" : @"Allow CtrlWheel to detect Command+V";
    alert.informativeText = step == 21
        ? @"Enable CtrlWheel under Accessibility (Device management & data access on some Macs). This lets the app send your chosen paste."
        : @"Enable CtrlWheel under Input Monitoring. After both permissions are granted the shortcut starts automatically. If macOS asks about pasting, allow access to format text and keep recent copies in memory.";
    [alert addButtonWithTitle:@"Continue"];
    [alert addButtonWithTitle:@"Later"];
    [NSApp activate];
    if ([alert runModal] == NSAlertFirstButtonReturn) {
        if (step == 21) {
            NSDictionary *options = @{(__bridge NSString *)kAXTrustedCheckOptionPrompt: @YES};
            AXIsProcessTrustedWithOptions((__bridge CFDictionaryRef)options);
        } else if (!CGRequestListenEventAccess()) {
            cw_action(session, 22, 0);
        }
    } else {
        cw_action(session, 31, 0);
    }
    inDialog = NO;
}

void cw_prompt(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        cw_action(session, 32, 0);
        requested = 0;
        checkAccess();
    });
}

void cw_open_settings(const uint8_t *bytes, size_t length) {
    [NSWorkspace.sharedWorkspace openURL:[NSURL URLWithString:CWString(bytes, length)]];
}

void cw_item(uint64_t parent, uint64_t tag, const uint8_t *bytes, size_t length, bool checked) {
    NSMenu *root = tray.menu;
    NSMenu *menu = parent ? [root itemWithTag:parent].submenu : root;
    if (!length) { [menu addItem:NSMenuItem.separatorItem]; return; }
    NSString *title = CWString(bytes, length);
    BOOL group = tag >= 2 && tag <= 4;
    NSMenuItem *item = [menu addItemWithTitle:title action:tag && !group ? @selector(selectItem:) : NULL keyEquivalent:@""];
    item.tag = tag;
    item.enabled = tag != 0;
    item.target = NSApp.delegate;
    item.state = checked ? NSControlStateValueOn : NSControlStateValueOff;
    if (group) {
        item.submenu = [[NSMenu alloc] initWithTitle:title];
        item.submenu.autoenablesItems = NO;
    }
}

void cw_pick_color(const uint8_t *bytes, size_t len) {
    NSColorPanel *picker = NSColorPanel.sharedColorPanel;
    picker.mode = NSColorPanelModeWheel;
    picker.showsAlpha = NO;
    picker.color = CWColor(bytes, len);
    picker.title = @"Section color";
    NSButton *accept = [NSButton buttonWithTitle:@"Select" target:NSApp.delegate action:@selector(acceptColor:)];
    accept.frame = NSMakeRect(0, 0, 200, 32);
    accept.keyEquivalent = @"\r";
    picker.accessoryView = accept;
    [NSApp activate];
    [picker makeKeyAndOrderFront:nil];
}

void cw_pick_glass(uint64_t opacity, const uint8_t *bytes, size_t len) {
    NSColor *color = CWColor(bytes, len);
    dispatch_async(dispatch_get_main_queue(), ^{
        inDialog = YES;
        CtrlWheel *controller = (CtrlWheel *)NSApp.delegate;
        NSAlert *alert = [NSAlert new];
        alert.messageText = @"Glass opacity";
        alert.informativeText = @"Adjust the glass and selection outline on the wheel and preview.";
        NSView *box = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 280, 138)];
        [box addSubview:CWGlassSample(opacity, color)];
        NSSlider *slider = [NSSlider sliderWithValue:opacity minValue:1 maxValue:100 target:controller action:@selector(slide:)];
        slider.continuous = YES;
        slider.frame = NSMakeRect(0, 0, 280, 26);
        controller.readout = [NSTextField labelWithString:[NSString stringWithFormat:@"%llu%%", opacity]];
        controller.readout.frame = NSMakeRect(0, 30, 280, 22);
        [box addSubview:controller.readout];
        [box addSubview:slider];
        alert.accessoryView = box;
        [alert addButtonWithTitle:@"OK"];
        [alert addButtonWithTitle:@"Cancel"];
        [NSApp activate];
        if ([alert runModal] == NSAlertFirstButtonReturn) cw_action(session, 17, slider.integerValue);
        controller.readout = nil;
        inDialog = NO;
    });
}

static BOOL setupTray(void) {
    NSBundle *bundle = NSBundle.mainBundle;
    NSURL *file = [bundle URLForResource:@"ctrlwheel-tray" withExtension:@"png"];
    NSImage *image = file ? [[NSImage alloc] initWithContentsOfURL:file] : nil;
    if (!image.valid) return NO;
    image.size = NSMakeSize(18, 18);
    image.template = YES;
    tray = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
    tray.button.image = image;
    tray.button.toolTip = @"CtrlWheel";
    tray.menu = [[NSMenu alloc] initWithTitle:@"CtrlWheel"];
    tray.menu.autoenablesItems = NO;
    tray.menu.delegate = (CtrlWheel *)NSApp.delegate;
    return tray.button.image.isTemplate;
}

@implementation CtrlWheel
- (void)menuNeedsUpdate:(NSMenu *)menu {
    [menu removeAllItems];
    BOOL startup = !CWTesting && (SMAppService.mainAppService.status == SMAppServiceStatusEnabled || isManualLoginItem());
    CWMenuStatus status = { .hooked = tap && CGEventTapIsEnabled(tap), .startup = startup };
    cw_menu(session, &status);
}
- (void)selectItem:(NSMenuItem *)sender { cw_action(session, sender.tag, 0); }
- (void)slide:(NSSlider *)slider {
    CWPreviewOpacity(slider.integerValue);
    self.readout.stringValue = [NSString stringWithFormat:@"%ld%%", (long)slider.integerValue];
}
- (void)acceptColor:(id)sender {
    NSColorPanel *panel = NSColorPanel.sharedColorPanel;
    NSColor *color = [panel.color colorUsingColorSpace:NSColorSpace.sRGBColorSpace];
    if (color) {
        NSInteger rgb = (lround(color.redComponent * 255) << 16) | (lround(color.greenComponent * 255) << 8)
                      | lround(color.blueComponent * 255);
        cw_action(session, 16, rgb);
    }
    [panel orderOut:nil];
}
- (void)applicationDidFinishLaunching:(NSNotification *)note {
    if (CWTesting) return;
    if (!setupTray()) { NSLog(@"CtrlWheel tray image unavailable"); [NSApp terminate:nil]; return; }
    cw_tracking(false);
    [NSTimer scheduledTimerWithTimeInterval:2 repeats:YES block:^(__unused NSTimer *t) { checkAccess(); }];
    checkAccess();
}
- (void)applicationWillTerminate:(NSNotification *)note { CWRestoreClipboard(); }
@end

// Exercise the real AppKit views and Blood callbacks without a global tap or the general pasteboard.
static uint8_t smokeTest(CtrlWheel *controller) {
    CWMacAccess access = {0};
    if (cw_permission_step(&access) != 21) return 18;
    access.accessible = true;
    if (cw_permission_step(&access) != 22) return 19;
    access.input = true;
    if (cw_permission_step(&access) != 24) return 20;
    access.hooked = true;
    if (cw_permission_step(&access) != 25) return 21;
    access.themeAnswered = true;
    if (cw_permission_step(&access) != 0) return 22;
    if (!CWCheckThemes()) return 16;
    if (!setupTray() || ![NSBundle.mainBundle URLForResource:@"CtrlWheel" withExtension:@"icns"]) return 2;
    [controller menuNeedsUpdate:tray.menu];
    if ([tray.menu itemWithTag:3].submenu.numberOfItems != 4) return 3;
    NSMenu *permissions = [tray.menu itemWithTag:4].submenu;
    for (NSInteger tag = 21; tag <= 26; tag++) if (![permissions itemWithTag:tag]) return 17;
    NSBitmapImageRep *logo = [NSBitmapImageRep imageRepWithData:tray.button.image.TIFFRepresentation];
    if (!logo || [logo colorAtX:0 y:0].alphaComponent > 0.1 ||
        [logo colorAtX:logo.pixelsWide / 2 y:logo.pixelsHigh * 3 / 10].alphaComponent < 0.9) return 10;
    CWBoard = NSPasteboard.pasteboardWithUniqueName;
    [CWBoard setString:@"previous" forType:NSPasteboardTypeString];
    cw_event(session, CWTick, 0, 0, 0);
    [CWBoard clearContents];
    NSString *original = @"Имя,Qty\nA,2";
    [CWBoard setString:original forType:NSPasteboardTypeString];
    [CWBoard setString:@"<b>test</b>" forType:NSPasteboardTypeHTML];
    NSRect screen = NSScreen.mainScreen.visibleFrame;
    double x = NSMidX(screen), y = NSMidY(screen);
    cw_action(session, 17, 1);
    cw_event(session, CWTick, 0, x, y);
    if (!cw_event(session, CWPress, 1, x, y)) return 4;
    cw_event(session, CWTick, 306, x, y);
    if (!CWCheckSurfaces(1)) return 5;
    cw_event(session, CWTick, 310, x - 92, y);
    cw_event(session, CWTick, 315, x, y - 215);
    if (!CWCheckHistoryRow()) return 23;
    cw_event(session, CWTick, 325, x, y + 92);
    if (!CWCheckSurfaces(1)) return 14;
    cw_event(session, CWClick, 350, x, y + 92);
    cw_event(session, CWRelease, 355, x, y);
    if (CWTestPastes != 1 || ![[CWBoard stringForType:NSPasteboardTypeString] isEqual:@"Имя\tQty\nA\t2"]) return 6;
    CWRestoreClipboard();
    if (![[CWBoard stringForType:NSPasteboardTypeHTML] isEqual:@"<b>test</b>"]) return 7;
    cw_action(session, 17, 100);
    cw_event(session, CWPress, 400, x, y);
    cw_event(session, CWTick, 710, x, y);
    if (!CWCheckSurfaces(100)) return 15;
    cw_event(session, CWRelease, 735, x, y - 92);
    if (![[CWBoard stringForType:NSPasteboardTypeString] isEqual:@"• Имя,Qty\n• A,2"]) return 8;
    [CWBoard clearContents];
    [CWBoard setString:@"newer" forType:NSPasteboardTypeString];
    CWRestoreClipboard();
    if (![[CWBoard stringForType:NSPasteboardTypeString] isEqual:@"newer"]) return 9;
    CGEventRef key = CGEventCreateKeyboardEvent(NULL, kVK_ANSI_V, true);
    if (!key) return 11;
    CGEventSetFlags(key, kCGEventFlagMaskCommand | kCGEventFlagMaskShift);
    BOOL modified = filter(NULL, kCGEventKeyDown, key, NULL) == key;
    CGEventSetFlags(key, kCGEventFlagMaskCommand);
    BOOL suppressed = !filter(NULL, kCGEventKeyDown, key, NULL) && !filter(NULL, kCGEventKeyUp, key, NULL);
    CGEventSetIntegerValueField(key, kCGEventSourceUserData, CWPasteMark);
    BOOL own = filter(NULL, kCGEventKeyDown, key, NULL) == key;
    CFRelease(key);
    if (!modified || !suppressed || !own || CWTestPastes != 3) return 12;
    cw_action(session, 1, 0);
    if (cw_event(session, CWPress, 800, x, y)) return 13;
    puts("CtrlWheel smoke test passed");
    return 0;
}

uint8_t cw_run(uint64_t handle, bool smoke) {
    @autoreleasepool {
        session = handle;
        CWTesting = smoke;
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
        __attribute__((objc_precise_lifetime)) CtrlWheel *controller = [CtrlWheel new];
        NSApp.delegate = controller;
        if (smoke) {
            [NSApp finishLaunching];
            uint8_t result = smokeTest(controller);
            [CWBoard releaseGlobally];
            if (tray) [NSStatusBar.systemStatusBar removeStatusItem:tray];
            return result;
        }
        NSString *identifier = NSBundle.mainBundle.bundleIdentifier;
        if (!identifier) { fputs("Run the packaged CtrlWheel.app\n", stderr); return 1; }
        if ([NSRunningApplication runningApplicationsWithBundleIdentifier:identifier].count > 1) return 0;
        CWBoard = NSPasteboard.generalPasteboard;
        [NSApp run];
        NSApp.delegate = nil;
        return 0;
    }
}
