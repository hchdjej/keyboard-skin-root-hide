#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <Preferences/PSTableCell.h>
#import <objc/runtime.h>
#import <CoreFoundation/CoreFoundation.h>

@interface KeyboardSkinRootListController : PSListController
@end

@implementation KeyboardSkinRootListController
- (id)readPreferenceValue:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    NSString *domain = [specifier propertyForKey:@"defaults"] ?: @"com.minis.keyboardskin";
    CFPropertyListRef value = CFPreferencesCopyAppValue((__bridge CFStringRef)key, (__bridge CFStringRef)domain);
    if (value) return CFBridgingRelease(value);
    id fallback = [specifier propertyForKey:@"default"];
    if (fallback) return fallback;
    return [key isEqualToString:@"theme"] ? @"mint" : @NO;
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    NSString *domain = [specifier propertyForKey:@"defaults"] ?: @"com.minis.keyboardskin";
    if (!key || !value) return;
    CFPreferencesSetAppValue((__bridge CFStringRef)key, (__bridge CFPropertyListRef)value, (__bridge CFStringRef)domain);
    CFPreferencesAppSynchronize((__bridge CFStringRef)domain);
}

- (NSArray *)specifiers {
    if (!_specifiers) {
        NSMutableArray *items = [NSMutableArray array];
        [items addObject:[PSSpecifier groupSpecifierWithName:@"原创键盘皮肤"]];

        PSSpecifier *toggle = [PSSpecifier preferenceSpecifierNamed:@"启用键盘皮肤"
            target:self set:@selector(setPreferenceValue:specifier:) get:@selector(readPreferenceValue:)
            detail:nil cell:PSSwitchCell edit:nil];
        [toggle setProperty:@"enabled" forKey:@"key"];
        [toggle setProperty:@"com.minis.keyboardskin" forKey:@"defaults"];
        [toggle setProperty:@YES forKey:@"default"];
        [items addObject:toggle];

        Class listController = objc_getClass("PSListItemsController");
        PSSpecifier *theme = [PSSpecifier preferenceSpecifierNamed:@"选择皮肤"
            target:self set:@selector(setPreferenceValue:specifier:) get:@selector(readPreferenceValue:)
            detail:listController cell:PSLinkListCell edit:nil];
        [theme setProperty:@"theme" forKey:@"key"];
        [theme setProperty:@"com.minis.keyboardskin" forKey:@"defaults"];
        [theme setProperty:@"mint" forKey:@"default"];
        [theme setProperty:@[@"mint", @"neon", @"sakura", @"amethyst", @"caramel", @"glacier", @"forest", @"sunset", @"mono", @"stargold"] forKey:@"values"];
        [theme setProperty:@[@"薄荷奶油", @"深海霓虹", @"樱花粉雾", @"午夜紫晶", @"奶茶焦糖", @"冰川蓝", @"森林苔原", @"落日橘光", @"黑白极简", @"星夜鎏金"] forKey:@"titles"];
        [items addObject:theme];

        for (NSArray *row in @[
            @[@"薄荷奶油", @"mint"], @[@"深海霓虹", @"neon"],
            @[@"樱花粉雾", @"sakura"], @[@"午夜紫晶", @"amethyst"],
            @[@"奶茶焦糖", @"caramel"], @[@"冰川蓝", @"glacier"], @[@"森林苔原", @"forest"],
            @[@"落日橘光", @"sunset"], @[@"黑白极简", @"mono"], @[@"星夜鎏金", @"stargold"]
        ]) {
            PSSpecifier *preview = [PSSpecifier preferenceSpecifierNamed:row[0]
                target:self set:NULL get:NULL detail:nil cell:PSStaticTextCell edit:nil];
            [preview setProperty:@"每个按键使用主题对应的键帽配色" forKey:@"footerText"];
            [items addObject:preview];
        }
        [items addObject:[PSSpecifier groupSpecifierWithName:@"注意：系统键盘覆盖范围仍需实机验证。发生系统崩溃时请禁用插件。"]];
        _specifiers = [items copy];
    }
    return _specifiers;
}
@end
