#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <substrate.h>
#import <stdlib.h>
#import <string.h>

static NSString * const KSDefaults = @"com.minis.keyboardskin";
static NSInteger const KSOverlayTag = 0x4B534B53;

static NSUserDefaults *KSPreferences(void) {
    static NSUserDefaults *prefs;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        // Use process-local defaults: cross-process app-group preferences can
        // be unavailable in unrelated clients and must never crash SpringBoard.
        prefs = [NSUserDefaults standardUserDefaults];
        [prefs registerDefaults:@{@"enabled": @YES}];
    });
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
    const char *name = class_getName(object_getClass(view));
    if (!name) return NO;
    return strncmp(name, "UIKBKeyView", 11) == 0 || strstr(name, "KeyboardKeyView") != NULL;
}

static BOOL KSLooksLikeKeyboardContainer(UIView *view) {
    const char *name = class_getName(object_getClass(view));
    if (!name) return NO;
    return strncmp(name, "UIKBKeyplaneView", 16) == 0 || strstr(name, "KeyboardView") != NULL;
}

static void KSRemoveOverlay(UIView *view) {
    for (UIView *child in [view.subviews copy]) {
        if (child.tag == KSOverlayTag) [child removeFromSuperview];
    }
}

static UIImage *KSThemeImageForKey(UIView *view) {
    NSString *root = @"/var/jb/Library/Application Support/KeyboardSkin/WechatTheme";
    NSString *name = view.accessibilityLabel.lowercaseString ?: @"";
    BOOL dark = view.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
    NSString *file = dark ? @"key-dark.png" : @"key-light.png";
    if ([name containsString:@"delete"] || [name containsString:@"backspace"] || [name containsString:@"删除"]) {
        file = dark ? @"delete-dark.png" : @"delete-light.png";
    } else if ([name containsString:@"shift"] || [name containsString:@"uppercase"] || [name containsString:@"大写"]) {
        file = dark ? @"shift-dark.png" : @"shift-light.png";
    } else if ([name containsString:@"return"] || [name containsString:@"send"] || [name containsString:@"换行"]) {
        file = dark ? @"return-dark.png" : @"return-green.png";
    } else if ([name containsString:@"space"] || [name containsString:@"空格"] || view.bounds.size.width > view.bounds.size.height * 3.0) {
        file = dark ? @"space-dark.png" : @"space-light.png";
    } else if ([name containsString:@"done"] || [name containsString:@"确定"] || [name containsString:@"搜索"]) {
        file = dark ? @"enter-dark.png" : @"enter-light.png";
    }
    UIImage *image = [UIImage imageWithContentsOfFile:[root stringByAppendingPathComponent:file]];
    if (!image && dark) image = [UIImage imageWithContentsOfFile:[root stringByAppendingPathComponent:@"key-dark.png"]];
    if (!image) image = [UIImage imageWithContentsOfFile:[root stringByAppendingPathComponent:@"key-light.png"]];
    return image;
}

static void KSStyleKey(UIView *view, BOOL animated) {
    if (!KSIsEnabled() || !KSLooksLikeKeyboardKey(view)) return;
    if (view.bounds.size.width < 8 || view.bounds.size.height < 8) return;

    KSRemoveOverlay(view);
    UIView *overlay = [[UIView alloc] initWithFrame:view.bounds];
    overlay.tag = KSOverlayTag;
    overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    overlay.userInteractionEnabled = NO;
    overlay.backgroundColor = UIColor.clearColor;
    overlay.clipsToBounds = YES;
    overlay.layer.cornerRadius = MIN(12.0, view.bounds.size.height * 0.22);
    UIImage *themeImage = KSThemeImageForKey(view);
    if (themeImage) {
        UIImageView *image = [[UIImageView alloc] initWithFrame:overlay.bounds];
        image.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        image.contentMode = UIViewContentModeScaleToFill;
        image.image = themeImage;
        [overlay addSubview:image];
    } else {
        overlay.backgroundColor = KSColor(@"keyColor", [UIColor colorWithWhite:0.16 alpha:0.94]);
        overlay.layer.borderWidth = 0.5;
        overlay.layer.borderColor = KSColor(@"borderColor", [UIColor colorWithWhite:1 alpha:0.1]).CGColor;
    }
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
    if (!KSIsEnabled()) return;
    if (KSLooksLikeKeyboardKey(self)) {
        KSStyleKey(self, NO);
    } else if (KSLooksLikeKeyboardContainer(self) && self.subviews.count > 0) {
        KSRestyleTree(self);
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
    // The stock iOS keyboard is rendered inside the foreground app process,
    // not reliably inside TextInputUI. Load the tiny UIView hook in clients;
    // actual work is limited to UIKBKeyView / keyboard-container classes.
    %init(KeyboardSkinHooks);
}
