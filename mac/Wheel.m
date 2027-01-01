#import "Bridge.h"
#import <QuartzCore/QuartzCore.h>

NSPanel *CWOverlay;
static NSPoint origin;
static NSColor *accent;
static NSInteger strength;
static NSPoint lastLight;
static NSView *deck;
static NSTextField *pill;

static NSBitmapImageRep *bitmap(NSRect bounds, CGFloat scale) {
    NSInteger width = lround(NSWidth(bounds) * scale), height = lround(NSHeight(bounds) * scale);
    NSBitmapImageRep *image = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
        pixelsWide:width pixelsHigh:height bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES
        isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:width*4 bitsPerPixel:32];
    image.size = bounds.size;
    return image;
}

// The mask contains only the light reflected at the rim. The system glass
// view composites the live background behind it without screen capture.
static CAGradientLayer *rim(NSRect bounds, CGFloat radius, CGFloat scale) {
    NSBitmapImageRep *image = bitmap(bounds, scale);
    if (!image || !cw_glass_mask(image.pixelsWide, image.pixelsHigh, radius, scale,
                                 image.bitmapData, image.bytesPerPlane)) return nil;
    CALayer *mask = [CALayer layer];
    mask.contents = (__bridge id)image.CGImage;
    mask.contentsScale = scale;
    mask.frame = bounds;
    CAGradientLayer *shine = [CAGradientLayer layer];
    shine.frame = bounds;
    shine.colors = @[(__bridge id)[NSColor colorWithWhite:1 alpha:0.98].CGColor,
                     (__bridge id)[NSColor colorWithWhite:1 alpha:0.46].CGColor,
                     (__bridge id)[NSColor colorWithWhite:0 alpha:0.11].CGColor,
                     (__bridge id)[NSColor colorWithWhite:1 alpha:0.35].CGColor,
                     (__bridge id)[NSColor colorWithWhite:1 alpha:0.86].CGColor];
    CWGlassLight light = cw_glass_light(0, 0);
    shine.startPoint = CGPointMake(light.x, light.y);
    shine.endPoint = CGPointMake(1-light.x, 1-light.y);
    shine.mask = mask;
    return shine;
}

@interface CWPane : NSView
@property NSView *material;
@property NSView *body;
@property NSColor *foreground;
@property CAGradientLayer *highlight;
@property CAShapeLayer *selection;
@property NSView *ink;
@property CALayer *row;
- (instancetype)initWithFrame:(NSRect)frame radius:(CGFloat)radius opacity:(NSInteger)value;
- (void)setOpacity:(NSInteger)value;
- (void)useAppearance:(NSAppearance *)appearance opacity:(NSInteger)value;
- (void)respond;
@end

@implementation CWPane
- (instancetype)initWithFrame:(NSRect)frame radius:(CGFloat)radius opacity:(NSInteger)value {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.wantsLayer = YES;
    _body = [[NSView alloc] initWithFrame:self.bounds];
    _body.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    _body.wantsLayer = YES;
    _body.layer.cornerRadius = radius;
    _body.layer.masksToBounds = YES;
    _body.layer.borderWidth = 0.65;
    _body.layer.borderColor = [NSColor colorWithWhite:0 alpha:0.16].CGColor;
    if (@available(macOS 26.0, *)) {
        NSGlassEffectView *glass = [[NSGlassEffectView alloc] initWithFrame:self.bounds];
        glass.style = NSGlassEffectViewStyleClear;
        glass.cornerRadius = radius;
#if __MAC_OS_X_VERSION_MAX_ALLOWED >= 270000
        if (@available(macOS 27.0, *)) glass.effectIsInteractive = radius >= 40;
#endif
        _material = glass;
    } else {
        NSVisualEffectView *blur = [[NSVisualEffectView alloc] initWithFrame:self.bounds];
        blur.blendingMode = NSVisualEffectBlendingModeBehindWindow;
        blur.material = NSVisualEffectMaterialPopover;
        blur.state = NSVisualEffectStateActive;
        blur.maskImage = [NSImage imageWithSize:frame.size flipped:NO drawingHandler:^BOOL(NSRect rect) {
            [NSColor.blackColor setFill];
            [[NSBezierPath bezierPathWithRoundedRect:rect xRadius:radius yRadius:radius] fill];
            return YES;
        }];
        _material = blur;
    }
    // A glass container lifts the material above sibling views, so keep each
    // lens independent. Vary only the backdrop and keep all content above it.
    [self addSubview:_material];
    [self addSubview:_body];

    CGFloat scale = CWOverlay.screen.backingScaleFactor ?: NSScreen.mainScreen.backingScaleFactor;
    _highlight = rim(self.bounds, radius, scale);
    if (_highlight) {
        [_body.layer addSublayer:_highlight];
        _material.wantsLayer = YES;
        // The same Blood mask keeps the refractive edge visible at 1%.
        CALayer *lens = [CALayer layer];
        lens.frame = self.bounds;
        lens.contents = _highlight.mask.contents;
        lens.contentsScale = scale;
        _material.layer.mask = lens;
    }
    _ink = [[NSView alloc] initWithFrame:self.bounds];
    _ink.wantsLayer = YES;
    [_body addSubview:_ink];
    _ink.layer.shadowOffset = CGSizeZero;
    _ink.layer.shadowRadius = 0.8;
    _ink.layer.shadowOpacity = 0.58;
    _selection = [CAShapeLayer layer];
    _selection.frame = self.bounds;
    CGPathRef path = CGPathCreateWithRoundedRect(NSInsetRect(self.bounds, 2.5, 2.5), radius-2.5, radius-2.5, NULL);
    _selection.path = path;
    CGPathRelease(path);
    _selection.fillColor = nil;
    _selection.lineWidth = 2;
    _selection.hidden = YES;
    [_body.layer addSublayer:_selection];
    [self useAppearance:CWOverlay.appearance ?: NSApp.effectiveAppearance opacity:value];
    return self;
}

- (void)useAppearance:(NSAppearance *)appearance opacity:(NSInteger)value {
    self.appearance = appearance;
    BOOL dark = CWIsDark(appearance);
    self.foreground = [NSColor colorWithWhite:dark ? 0.98 : 0.09 alpha:1];
    self.ink.layer.shadowColor = (dark ? NSColor.blackColor : NSColor.whiteColor).CGColor;
    for (NSView *child in self.ink.subviews) {
        if ([child isKindOfClass:NSTextField.class]) ((NSTextField *)child).textColor = self.foreground;
        if ([child isKindOfClass:NSImageView.class]) ((NSImageView *)child).contentTintColor = self.foreground;
    }
    [self setOpacity:value];
}

- (void)setOpacity:(NSInteger)value {
    CWGlassOptics optics = cw_glass_optics(value);
    NSColor *tint = CWIsDark(self.appearance) ? [NSColor colorWithSRGBRed:0.23 green:0.26 blue:0.30 alpha:optics.tint]
                              : [NSColor colorWithSRGBRed:0.72 green:0.76 blue:0.82 alpha:optics.tint];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (self.material.layer.mask) {
        self.material.layer.mask.backgroundColor = [NSColor colorWithWhite:1 alpha:optics.material].CGColor;
    } else self.material.alphaValue = optics.material;
    self.body.layer.backgroundColor = tint.CGColor;
    self.selection.opacity = optics.outline;
    [CATransaction commit];
}

// The overlay passes clicks through to the foreground app. Drive the spring
// from Blood's selection changes without moving the hit targets or taking focus.
- (void)respond {
    if (NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion) return;
    CALayer *layer = self.layer;
    CGFloat dx = (0.5 - layer.anchorPoint.x) * NSWidth(self.bounds);
    CGFloat dy = (0.5 - layer.anchorPoint.y) * NSHeight(self.bounds);
    double sizes[31];
    CAKeyframeAnimation *spring = [CAKeyframeAnimation animationWithKeyPath:@"transform"];
    spring.duration = cw_glass_spring(sizes, sizeof(sizes) / sizeof(sizes[0]));
    NSMutableArray *values = [NSMutableArray arrayWithCapacity:31];
    for (NSUInteger i = 0; i < sizeof(sizes) / sizeof(sizes[0]); i++) {
        CATransform3D press = CATransform3DMakeTranslation(dx, dy, 0);
        press = CATransform3DScale(press, sizes[i], sizes[i], 1);
        press = CATransform3DTranslate(press, -dx, -dy, 0);
        [values addObject:[NSValue valueWithCATransform3D:press]];
    }
    spring.values = values;
    [layer addAnimation:spring forKey:@"selection"];
}
@end

static NSMutableArray<CWPane *> *buttons;
static CWPane *card;
static CWPane *center;

NSRect cw_screen(void) {
    NSPoint cursor = NSEvent.mouseLocation;
    for (NSScreen *screen in NSScreen.screens) {
        if (NSPointInRect(cursor, screen.frame)) return screen.visibleFrame;
    }
    return NSScreen.mainScreen.visibleFrame;
}

static NSTextField *label(CWPane *pane, NSRect frame, NSString *text, CGFloat size, CGFloat weight) {
    NSTextField *field = [NSTextField labelWithString:text];
    field.frame = frame;
    field.font = [NSFont systemFontOfSize:size weight:weight];
    field.textColor = pane.foreground;
    field.lineBreakMode = NSLineBreakByTruncatingTail;
    field.maximumNumberOfLines = 1;
    [pane.ink addSubview:field];
    return field;
}

static CWPane *surface(NSRect frame, CGFloat radius) {
    CWPane *pane = [[CWPane alloc] initWithFrame:frame radius:radius opacity:strength];
    [deck addSubview:pane];
    return pane;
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
        deck = CWOverlay.contentView;
    }
    CWOverlay.appearance = NSApp.effectiveAppearance;
    [CWOverlay setFrame:frame display:NO];
    origin = NSMakePoint(x - frame.origin.x, y - frame.origin.y);
    accent = CWColor(hex, len);
    strength = opacity;
    lastLight = NSMakePoint(-1, -1);
    buttons = [NSMutableArray array];
    center = surface(NSMakeRect(origin.x - 43, origin.y - 14, 86, 28), 14);
    pill = label(center, NSMakeRect(2, 5, 82, 17), @"Paste", 12, NSFontWeightSemibold);
    pill.alignment = NSTextAlignmentCenter;
}

void cw_button(double x, double y, const uint8_t *title, size_t length, const uint8_t *icon, size_t iconLen) {
    NSString *name = CWString(title, length);
    CWPane *pane = surface(NSMakeRect(origin.x + x - 46, origin.y + y - 46, 92, 92), 46);
    NSImage *symbol = [NSImage imageWithSystemSymbolName:CWString(icon, iconLen) accessibilityDescription:name];
    NSImageView *image = [NSImageView imageViewWithImage:[symbol imageWithSymbolConfiguration:
        [NSImageSymbolConfiguration configurationWithPointSize:18 weight:NSFontWeightMedium]]];
    image.frame = NSMakeRect(30, 45, 32, 24);
    image.contentTintColor = pane.foreground;
    [pane.ink addSubview:image];
    NSTextField *caption = label(pane, NSMakeRect(4, 24, 84, 17), name, 12, NSFontWeightSemibold);
    caption.alignment = NSTextAlignmentCenter;
    [buttons addObject:pane];
}

static void highlight(CWPane *pane, BOOL active) {
    BOOL wasActive = !pane.selection.hidden;
    if (active == wasActive) return;
    pane.selection.strokeColor = accent.CGColor;
    pane.selection.hidden = !active;
    if (active) [pane respond];
}

void CWUpdateLight(NSPoint screenPoint) {
    if (!CWOverlay.visible) return;
    NSPoint p = [CWOverlay convertPointFromScreen:screenPoint];
    if (NSEqualPoints(p, lastLight)) return;
    lastLight = p;
    if (NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion) return;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    for (CWPane *pane in deck.subviews) {
        CWGlassLight light = cw_glass_light(p.x - NSMidX(pane.frame), p.y - NSMidY(pane.frame));
        pane.highlight.startPoint = CGPointMake(light.x, light.y);
        pane.highlight.endPoint = CGPointMake(1-light.x, 1-light.y);
    }
    [CATransaction commit];
}

void cw_highlight(int64_t index, const uint8_t *text, size_t len) {
    pill.stringValue = CWString(text, len);
    highlight(center, index < 0);
    for (NSUInteger i = 0; i < buttons.count; i++) highlight(buttons[i], (int64_t)i == index);
}

void cw_card(double top, double height, const uint8_t *title, size_t len, const uint8_t *meta, size_t metaLen) {
    NSRect frame = NSMakeRect(origin.x - 170, origin.y + top - height, 340, height);
    if (!card || !NSEqualRects(card.frame, frame)) {
        [card removeFromSuperview];
        card = surface(frame, MIN(18, height/2));
    } else {
        // Reuse the lens when another section needs the same frame.
        card.ink.subviews = @[];
        [card.row removeFromSuperlayer];
        card.row = nil;
    }
    if (height == 28) {
        NSTextField *hint = label(card, NSMakeRect(4, 5, 332, 17), CWString(title, len), 12, NSFontWeightRegular);
        hint.alignment = NSTextAlignmentCenter;
    } else if (len) {
        label(card, NSMakeRect(16, height - 30, 90, 18), CWString(title, len), 13, NSFontWeightSemibold);
        NSTextField *detail = label(card, NSMakeRect(106, height - 30, 218, 18), CWString(meta, metaLen), 12, NSFontWeightRegular);
        detail.alignment = NSTextAlignmentRight;
    } else {
        label(card, NSMakeRect(16, height - 26, 308, 18), CWString(meta, metaLen), 13, NSFontWeightSemibold);
    }
}

void cw_select_row(double offset) {
    if (!card.row) {
        card.row = [CALayer layer];
        card.row.cornerRadius = 6;
        card.row.backgroundColor = [accent colorWithAlphaComponent:0.22].CGColor;
        [card.body.layer insertSublayer:card.row atIndex:0];
    }
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    card.row.frame = CGRectMake(8, NSHeight(card.bounds) - offset - 11, 324, 22);
    [CATransaction commit];
}

void cw_line(double offset, const uint8_t *bytes, size_t len) {
    CGFloat y = NSHeight(card.bounds) - offset;
    label(card, NSMakeRect(16, y - 9, 308, 18), CWString(bytes, len), 13, NSFontWeightRegular);
}

void cw_show(void) {
    // A canceled wheel or a subsequent press must ignore a late sample.
    __weak CWPane *request = center;
    CWChooseAppearance(^(NSAppearance *appearance) {
        if (!center || request != center || CWOverlay.visible) return;
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        CWOverlay.appearance = appearance;
        for (CWPane *pane in deck.subviews) [pane useAppearance:appearance opacity:strength];
        [CATransaction commit];
        if (!CWTesting) [CWOverlay orderFrontRegardless];
        [CWOverlay displayIfNeeded];
    });
}

void cw_hide(void) {
    [CWOverlay orderOut:nil];
    deck.subviews = @[];
    buttons = nil;
    card = center = nil;
    pill = nil;
}

// The slider uses a sample, never the clipboard or a live shortcut.
static __weak CWPane *sample;

NSView *CWGlassSample(NSInteger value, NSColor *color) {
    NSView *canvas = [[NSView alloc] initWithFrame:NSMakeRect(0, 62, 280, 76)];
    canvas.wantsLayer = YES;
    canvas.layer.cornerRadius = 14;
    canvas.layer.masksToBounds = YES;
    CAGradientLayer *gradient = [CAGradientLayer layer];
    gradient.frame = canvas.bounds;
    gradient.colors = @[(__bridge id)NSColor.whiteColor.CGColor,
                        (__bridge id)[NSColor colorWithSRGBRed:0.91 green:0.94 blue:1 alpha:1].CGColor,
                        (__bridge id)NSColor.systemTealColor.CGColor,
                        (__bridge id)NSColor.systemIndigoColor.CGColor];
    gradient.locations = @[@0, @0.45, @0.62, @1];
    gradient.startPoint = CGPointMake(0, 0);
    gradient.endPoint = CGPointMake(1, 0.6);
    [canvas.layer addSublayer:gradient];
    for (int i = 0; i < 10; i++) {
        CALayer *stripe = [CALayer layer];
        stripe.backgroundColor = [NSColor colorWithWhite:i < 5 ? 0.28 : 1 alpha:0.3].CGColor;
        stripe.frame = CGRectMake(i * 32, -12, i % 3 == 0 ? 6 : 1, 100);
        stripe.transform = CATransform3DMakeRotation(-0.4, 0, 0, 1);
        [canvas.layer addSublayer:stripe];
    }
    CWPane *pane = [[CWPane alloc] initWithFrame:NSMakeRect(74, 15, 132, 46) radius:23 opacity:value];
    [pane useAppearance:NSApp.effectiveAppearance opacity:value];
    pane.selection.strokeColor = color.CGColor;
    pane.selection.hidden = NO;
    label(pane, NSMakeRect(3, 14, 126, 18), @"Plain text", 13, NSFontWeightSemibold).alignment = NSTextAlignmentCenter;
    [canvas addSubview:pane];
    sample = pane;
    return canvas;
}

void CWPreviewOpacity(NSInteger value) { [sample setOpacity:value]; }

static bool checkOptics(CWPane *pane, NSInteger value) {
    CWGlassOptics optics = cw_glass_optics(value);
    CGColorRef mask = pane.material.layer.mask.backgroundColor;
    CGColorRef fill = pane.body.layer.backgroundColor;
    return mask && fill && fabs(CGColorGetAlpha(mask) - optics.material) < 0.001 &&
        fabs(CGColorGetAlpha(fill) - optics.tint) < 0.001 &&
        fabs(pane.selection.opacity - optics.outline) < 0.001 &&
        pane.body.superview == pane && pane.body.alphaValue == 1.0 &&
        pane.subviews.lastObject == pane.body;
}

bool CWCheckHistoryRow(void) {
    NSTextField *last = (NSTextField *)card.ink.subviews.lastObject;
    return card.row && card.ink.subviews.count == 3 && [pill.stringValue isEqual:@"2 / 2"] &&
        [last.stringValue isEqual:@"2   previous"] && NSMidY(last.frame) == CGRectGetMidY(card.row.frame);
}

bool CWCheckSurfaces(NSInteger value) {
    [CWOverlay.contentView layoutSubtreeIfNeeded];
    if (deck.subviews.count != 6 || !card || !center || buttons.count != 4) return false;
    for (CWPane *pane in deck.subviews) {
        if (!checkOptics(pane, value) || pane.highlight.superlayer != pane.body.layer ||
            pane.selection.superlayer != pane.body.layer || pane.ink.subviews.count == 0 ||
            pane.ink.layer.compositingFilter || ![pane.foreground isEqual:center.foreground] ||
            pane.appearance != center.appearance ||
            !NSEqualSizes(pane.bounds.size, pane.body.bounds.size)) return false;
        for (NSView *child in pane.ink.subviews) {
            NSColor *color = [child isKindOfClass:NSTextField.class] ? ((NSTextField *)child).textColor
                                                                  : ((NSImageView *)child).contentTintColor;
            if (![color isEqual:center.foreground]) return false;
        }
        if (@available(macOS 26.0, *)) {
            if (![pane.material isKindOfClass:NSGlassEffectView.class]) return false;
            NSGlassEffectView *glass = (NSGlassEffectView *)pane.material;
            if (glass.style != NSGlassEffectViewStyleClear ||
                glass.cornerRadius != pane.body.layer.cornerRadius) return false;
        } else if (![pane.material isKindOfClass:NSVisualEffectView.class]) return false;
    }
    NSView *canvas = CWGlassSample(1, accent);
    CWPane *preview = canvas.subviews.firstObject;
    if (!checkOptics(preview, 1) || preview.selection.hidden ||
        !CGColorEqualToColor(preview.selection.strokeColor, accent.CGColor)) return false;
    CWPreviewOpacity(50);
    if (!checkOptics(preview, 50)) return false;
    CWPreviewOpacity(value);
    return checkOptics(preview, value);
}
