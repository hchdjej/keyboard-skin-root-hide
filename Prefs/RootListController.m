#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <Preferences/PSTableCell.h>

@interface KeyboardSkinRootListController : PSListController
@end

@implementation KeyboardSkinRootListController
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

        PSSpecifier *theme = [PSSpecifier preferenceSpecifierNamed:@"选择皮肤"
            target:self set:@selector(setPreferenceValue:specifier:) get:@selector(readPreferenceValue:)
            detail:nil cell:PSLinkListCell edit:nil];
        [theme setProperty:@"theme" forKey:@"key"];
        [theme setProperty:@"com.minis.keyboardskin" forKey:@"defaults"];
        [theme setProperty:@0 forKey:@"default"];
        [theme setProperty:@[@"mint", @"neon", @"sakura", @"amethyst"] forKey:@"values"];
        [theme setProperty:@[@"薄荷奶油", @"深海霓虹", @"樱花粉雾", @"午夜紫晶"] forKey:@"titles"];
        [items addObject:theme];

        [items addObject:[PSSpecifier groupSpecifierWithName:@"键盘宿主兼容性仍在验证中；如出现系统崩溃，请立即停用本插件。"]];
        _specifiers = [items copy];
    }
    return _specifiers;
}
@end
