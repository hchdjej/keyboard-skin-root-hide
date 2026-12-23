#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <substrate.h>

static NSString * const KSDefaults = @"com.minis.keyboardskin";
static NSInteger const KSOverlayTag = 0x4B534B53;

static NSUserDefaults *KSPreferences(void) {
    NSUserDefaults *prefs = [[NSUserDefaults alloc] initWithSuiteName:KSDefaults];
    [prefs registerDefaults:@{@"enabled": @YES}];
    return prefs;
}

static BOOL KSIsEnabled(void) {
    return [KSPreferences() boolForKey:@"enabled"];
}

static UIColor *KSColor(NSString *key, UIColor *fallback) {
    NSString *value = [KSPreferences() stringForKey:key];
    if (![value isKindOfClass:NSString.class] || value.length == 0) return fallback;
    unsigned int rgb = 0;
    NSScanner *scanner = [NSScanner scannerWithString:value];
    if (![scanner scanHexInt:&rgb]) return fallback;
    return [UIColor colorWithRed:((rgb >> 16) & 0xff) / 255.0
                           green:((rgb >> 8) & 0xff) / 255.0
                            blue:(rgb & 0xff) / 255.0 alpha:1.0];
}

static BOOL KSLooksLikeKeyboardKey(UIView *view) {
    // Keep matching conservative: UIKBKeyView is the only class supported by
    // the local header research; broad "UIKB" matching can style non-key views.
    NSString *name = NSStringFromClass(view.class);
    return [name isEqualToString:@"UIKBKeyView"] ||
           [name hasPrefix:@"UIKBKeyView_"] ||
           [name hasSuffix:@"KeyboardKeyView"];
}

static void KSRemoveOverlay(UIView *view) {
    for (UIView *child in [view.subviews copy]) {
        if (child.tag == KSOverlayTag) [child removeFromSuperview];
    }
}

static void KSStyleKey(UIView *view, BOOL animated) {
    if (!KSIsEnabled() || !KSLooksLikeKeyboardKey(view)) return;
    if (view.bounds.size.width < 8 || view.bounds.size.height < 8) return;

    KSRemoveOverlay(view);
    UIColor *fill = KSColor(@"keyColor", [UIColor colorWithWhite:0.16 alpha:0.94]);
    UIColor *border = KSColor(@"borderColor", [UIColor colorWithWhite:1.0 alpha:0.10]);
    UIView *overlay = [[UIView alloc] initWithFrame:view.bounds];
    overlay.tag = KSOverlayTag;
    overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    overlay.userInteractionEnabled = NO;
    overlay.backgroundColor = fill;
    overlay.layer.cornerRadius = MIN(12.0, view.bounds.size.height * 0.22);
    overlay.layer.borderWidth = 0.5;
    overlay.layer.borderColor = border.CGColor;
    overlay.layer.shadowColor = UIColor.blackColor.CGColor;
    overlay.layer.shadowOpacity = 0.20;
    overlay.layer.shadowRadius = 2.0;
    overlay.layer.shadowOffset = CGSizeMake(0, 1);
    if (animated) {
        overlay.alpha = 0.0;
        [view insertSubview:overlay atIndex:0];
        [UIView animateWithDuration:0.16 animations:^{ overlay.alpha = 1.0; }];
    } else {
        [view insertSubview:overlay atIndex:0];
    }
}

static void KSRestyleTree(UIView *root) {
    if (!KSIsEnabled()) return;
    if (KSLooksLikeKeyboardKey(root)) KSStyleKey(root, NO);
    for (UIView *child in root.subviews) KSRestyleTree(child);
}

%group KeyboardSkinHooks
%hook UIView
- (void)didMoveToWindow {
    %orig;
    if (self.window && KSIsEnabled() && KSLooksLikeKeyboardKey(self)) KSStyleKey(self, NO);
}
- (void)layoutSubviews {
    %orig;
    if (KSIsEnabled()) {
        NSString *name = NSStringFromClass(self.class);
        if (KSLooksLikeKeyboardKey(self)) {
            KSStyleKey(self, NO);
        } else if ([name hasPrefix:@"UIKBKeyplaneView"] ||
                   [name hasSuffix:@"KeyboardView"]) {
            KSRestyleTree(self);
        }
    }
}
%end

%hook UIControl
- (void)setHighlighted:(BOOL)highlighted {
    %orig;
    if (KSIsEnabled() && KSLooksLikeKeyboardKey(self)) {
        if (!highlighted) {
            KSStyleKey(self, NO);
            return;
        }
        KSRemoveOverlay(self);
        UIView *overlay = [[UIView alloc] initWithFrame:self.bounds];
        overlay.tag = KSOverlayTag;
        overlay.userInteractionEnabled = NO;
        overlay.backgroundColor = KSColor(@"highlightColor", [UIColor colorWithRed:0.28 green:0.55 blue:1 alpha:0.92]);
        overlay.layer.cornerRadius = MIN(12.0, self.bounds.size.height * 0.22);
        [self insertSubview:overlay atIndex:0];
    }
}
%end
%end

%ctor {
    @autoreleasepool {
        NSString *bundle = NSBundle.mainBundle.bundleIdentifier ?: @"";
        // iOS 16 keyboard UI is expected in TextInputUI. Do not inject into
        // UIKit or Preferences: those are not keyboard host bundle IDs.
        BOOL target = [bundle isEqualToString:@"com.apple.TextInputUI"];
        if (target && [UIView class]) {
            %init(KeyboardSkinHooks);
            dispatch_async(dispatch_get_main_queue(), ^{
                [[NSNotificationCenter defaultCenter] postNotificationName:@"com.minis.keyboardskin.loaded" object:nil];
            });
        }
    }
}
