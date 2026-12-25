#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <substrate.h>
#import <stdlib.h>
#import <string.h>
#import <dlfcn.h>

static NSInteger const KSOverlayTag = 0x4B534B53;

static NSString *KSThemeName(void) {
    CFPropertyListRef value = CFPreferencesCopyAppValue(CFSTR("theme"), CFSTR("com.minis.keyboardskin"));
    if (!value || CFGetTypeID(value) != CFStringGetTypeID()) {
        if (value) CFRelease(value);
        return @"mint";
    }
    NSString *name = [(__bridge NSString *)value copy];
    CFRelease(value);
    if ([name isEqualToString:@"mint"] || [name isEqualToString:@"neon"] ||
        [name isEqualToString:@"sakura"] || [name isEqualToString:@"amethyst"]) return name;
    return @"mint";
}

static BOOL KSIsEnabled(void) {
    CFPropertyListRef value = CFPreferencesCopyAppValue(CFSTR("enabled"), CFSTR("com.minis.keyboardskin"));
    if (!value) return YES;
    BOOL enabled = CFGetTypeID(value) == CFBooleanGetTypeID() ? CFBooleanGetValue((CFBooleanRef)value) : YES;
    CFRelease(value);
    return enabled;
}

static NSString *KSResourceDirectory(void) {
    Dl_info info;
    if (dladdr((const void *)&KSResourceDirectory, &info) == 0 || !info.dli_fname) return nil;
    NSString *path = [NSString stringWithUTF8String:info.dli_fname];
    NSRange marker = [path rangeOfString:@"/.jbroot-"];
    if (marker.location == NSNotFound) return nil;
    NSRange slash = [path rangeOfString:@"/" options:0 range:NSMakeRange(marker.location + 1, path.length - marker.location - 1)];
    if (slash.location == NSNotFound) return nil;
    NSString *root = [path substringToIndex:slash.location];
    return [root stringByAppendingPathComponent:@"Library/Application Support/KeyboardSkin/Themes"];
}

static UIColor *KSColor(NSString *key, UIColor *fallback) {
    CFPropertyListRef value = CFPreferencesCopyAppValue((__bridge CFStringRef)key, CFSTR("com.minis.keyboardskin"));
    if (!value || CFGetTypeID(value) != CFStringGetTypeID()) {
        if (value) CFRelease(value);
        return fallback;
    }
    NSString *string = (__bridge NSString *)value;
    unsigned int rgb = 0;
    NSScanner *scanner = [NSScanner scannerWithString:string];
    BOOL valid = [scanner scanHexInt:&rgb];
    CFRelease(value);
    if (!valid) return fallback;
    return [UIColor colorWithRed:((rgb >> 16) & 0xff) / 255.0 green:((rgb >> 8) & 0xff) / 255.0 blue:(rgb & 0xff) / 255.0 alpha:1.0];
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
    NSString *root = KSResourceDirectory();
    if (!root) return nil;
    NSString *theme = KSThemeName();
    NSString *name = view.accessibilityLabel.lowercaseString ?: @"";
    NSString *category = @"key";
    if ([name containsString:@"space"] || [name containsString:@"空格"]) category = @"space";
    else if ([name containsString:@"delete"] || [name containsString:@"backspace"] || [name containsString:@"删除"]) category = @"delete";
    else if ([name containsString:@"shift"] || [name containsString:@"大写"]) category = @"shift";
    else if ([name containsString:@"return"] || [name containsString:@"send"] || [name containsString:@"换行"] || [name containsString:@"确定"]) category = @"action";
    else if ([name containsString:@"123"] || [name containsString:@".?123"] || [name containsString:@"numeric"]) category = @"number";
    else if (name.length == 1 && [name rangeOfCharacterFromSet:[NSCharacterSet decimalDigitCharacterSet]].location != NSNotFound) category = @"number";
    else if ([name containsString:@"#+="] || [name containsString:@"symbol"] || [name containsString:@"符号"]) category = @"symbol";
    NSString *file = [NSString stringWithFormat:@"%@-%@.png", theme, category];
    NSString *path = [root stringByAppendingPathComponent:file];
    UIImage *image = [UIImage imageWithContentsOfFile:path];
    if (!image && ![category isEqualToString:@"key"]) image = [UIImage imageWithContentsOfFile:[root stringByAppendingPathComponent:[theme stringByAppendingString:@"-key.png"]]];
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
    // Hard process guard: the injection plist is not sufficient on this device;
    // never install UIView hooks in Spotlight, screenshot services, or arbitrary apps.
    const char *process = getprogname();
    if (!process || strcmp(process, "TextInputUI") != 0) return;
    %init(KeyboardSkinHooks);
}
