#import "Bridge.h"
#import <QuartzCore/QuartzCore.h>

NSPanel *CWOverlay;
static NSPoint origin;
static NSColor *accent;
static CGFloat frost;
static NSMutableArray<NSView *> *buttons;
static NSTextField *pill;
static NSView *card;
static NSView *center;

NSRect cw_screen(void) {
    NSPoint cursor = NSEvent.mouseLocation;
    for (NSScreen *screen in NSScreen.screens) {
        if (NSPointInRect(cursor, screen.frame)) return screen.visibleFrame;
    }
    return NSScreen.mainScreen.visibleFrame;
}

static NSTextField *label(NSView *view, NSRect frame, NSString *text, CGFloat size, CGFloat weight) {
    NSTextField *field = [NSTextField labelWithString:text];
    field.frame = frame;
    field.font = [NSFont systemFontOfSize:size weight:weight];
    field.textColor = NSColor.labelColor;
    field.lineBreakMode = NSLineBreakByTruncatingTail;
    field.maximumNumberOfLines = 1;
    [view addSubview:field];
    return field;
}

static NSView *surface(NSRect frame, CGFloat radius, BOOL preview) {
    NSView *view = [[NSView alloc] initWithFrame:frame];
    view.wantsLayer = YES;
    view.layer.cornerRadius = radius;
    view.layer.masksToBounds = YES;
    view.layer.borderWidth = 1;
    view.layer.borderColor = [NSColor.separatorColor colorWithAlphaComponent:0.48].CGColor;
    [CWOverlay.contentView addSubview:view];

    NSVisualEffectView *blur = [[NSVisualEffectView alloc] initWithFrame:view.bounds];
    blur.blendingMode = NSVisualEffectBlendingModeBehindWindow;
    blur.material = NSVisualEffectMaterialPopover;
    blur.state = NSVisualEffectStateActive;
    blur.maskImage = [NSImage imageWithSize:frame.size flipped:NO drawingHandler:^BOOL(NSRect rect) {
        [NSColor.blackColor setFill];
        [[NSBezierPath bezierPathWithRoundedRect:rect xRadius:radius yRadius:radius] fill];
        return YES;
    }];
    [view addSubview:blur];
    if (@available(macOS 26.0, *)) {
        if (!preview) {
            NSGlassEffectView *glass = [[NSGlassEffectView alloc] initWithFrame:view.bounds];
            glass.cornerRadius = radius;
            glass.style = NSGlassEffectViewStyleClear;
            blur.alphaValue = 0.35 + 0.65 * frost;
            [view addSubview:glass];
        }
    }
    NSView *tint = [[NSView alloc] initWithFrame:view.bounds];
    tint.wantsLayer = YES;
    tint.layer.backgroundColor = [NSColor.windowBackgroundColor colorWithAlphaComponent:
        preview ? 0.88 : frost * frost].CGColor;
    [view addSubview:tint];
    return view;
}

void cw_begin(double x, double y, const uint8_t *hex, size_t len, uint64_t opacity) {
    NSRect frame = NSIntersectionRect(cw_screen(), NSMakeRect(x - 190, y - 430, 380, 860));
    if (!CWOverlay) {
        CWOverlay = [[NSPanel alloc] initWithContentRect:frame
            styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel
            backing:NSBackingStoreBuffered defer:NO];
        CWOverlay.backgroundColor = NSColor.clearColor;
        CWOverlay.opaque = NO;
        CWOverlay.hasShadow = NO;
        CWOverlay.hidesOnDeactivate = NO;
        CWOverlay.ignoresMouseEvents = YES;
        CWOverlay.level = NSScreenSaverWindowLevel;
        CWOverlay.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces |
            NSWindowCollectionBehaviorFullScreenAuxiliary | NSWindowCollectionBehaviorIgnoresCycle;
        CWOverlay.animationBehavior = NSWindowAnimationBehaviorNone;
    }
    [CWOverlay setFrame:frame display:NO];
    origin = NSMakePoint(x - frame.origin.x, y - frame.origin.y);
    accent = CWColor(hex, len);
    frost = (opacity - 1) / 99.0;
    buttons = [NSMutableArray array];
    center = surface(NSMakeRect(origin.x - 43, origin.y - 14, 86, 28), 14, NO);
    pill = label(center, NSMakeRect(2, 5, 82, 17), @"Paste", 12, NSFontWeightSemibold);
    pill.alignment = NSTextAlignmentCenter;
}

void cw_button(double x, double y, const uint8_t *title, size_t length, const uint8_t *icon, size_t iconLen) {
    NSString *name = CWString(title, length);
    NSView *view = surface(NSMakeRect(origin.x + x - 46, origin.y + y - 46, 92, 92), 46, NO);
    NSImage *symbol = [NSImage imageWithSystemSymbolName:CWString(icon, iconLen) accessibilityDescription:name];
    NSImageView *image = [NSImageView imageViewWithImage:[symbol imageWithSymbolConfiguration:
        [NSImageSymbolConfiguration configurationWithPointSize:18 weight:NSFontWeightMedium]]];
    image.frame = NSMakeRect(30, 45, 32, 24);
    image.contentTintColor = NSColor.labelColor;
    [view addSubview:image];
    NSTextField *caption = label(view, NSMakeRect(4, 24, 84, 17), name, 12, NSFontWeightSemibold);
    caption.alignment = NSTextAlignmentCenter;
    [buttons addObject:view];
}

static void highlight(NSView *view, BOOL active) {
    view.layer.borderWidth = active ? 2 : 1;
    view.layer.borderColor = active ? accent.CGColor : [NSColor.separatorColor colorWithAlphaComponent:0.5].CGColor;
}

void cw_highlight(int64_t index, const uint8_t *text, size_t len) {
    pill.stringValue = CWString(text, len);
    highlight(center, index < 0);
    for (NSUInteger i = 0; i < buttons.count; i++) highlight(buttons[i], (int64_t)i == index);
}

void cw_card(double top, double height, const uint8_t *title, size_t len, const uint8_t *meta, size_t metaLen) {
    [card removeFromSuperview];
    card = surface(NSMakeRect(origin.x - 170, origin.y + top - height, 340, height), MIN(16, height/2), YES);
    if (height == 28) {
        NSTextField *hint = label(card, NSMakeRect(4, 5, 332, 17), CWString(title, len), 12, NSFontWeightRegular);
        hint.alignment = NSTextAlignmentCenter;
    } else if (len) {
        label(card, NSMakeRect(16, height - 30, 90, 18), CWString(title, len), 13, NSFontWeightSemibold);
        NSTextField *detail = label(card, NSMakeRect(106, height - 30, 218, 18), CWString(meta, metaLen), 12, NSFontWeightRegular);
        detail.alignment = NSTextAlignmentRight;
        detail.textColor = NSColor.secondaryLabelColor;
    } else {
        label(card, NSMakeRect(16, height - 26, 308, 18), CWString(meta, metaLen), 13, NSFontWeightSemibold);
    }
}

void cw_line(double offset, const uint8_t *bytes, size_t len, bool selected) {
    CGFloat y = NSHeight(card.bounds) - offset;
    if (selected) {
        NSView *band = [[NSView alloc] initWithFrame:NSMakeRect(8, y - 11, 324, 22)];
        band.wantsLayer = YES;
        band.layer.cornerRadius = 6;
        band.layer.backgroundColor = [accent colorWithAlphaComponent:0.22].CGColor;
        [card addSubview:band];
    }
    label(card, NSMakeRect(16, y - 9, 308, 18), CWString(bytes, len), 13, NSFontWeightRegular);
}

void cw_show(void) {
    if (!CWTesting) [CWOverlay orderFrontRegardless];
    [CWOverlay displayIfNeeded];
}

void cw_hide(void) {
    [CWOverlay orderOut:nil];
    CWOverlay.contentView.subviews = @[];
    buttons = nil;
    card = center = pill = nil;
}
