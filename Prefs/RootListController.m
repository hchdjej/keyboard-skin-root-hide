#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>

@interface KeyboardSkinRootListController : PSListController
@end

@implementation KeyboardSkinRootListController
- (NSArray *)specifiers {
    if (!_specifiers) {
        NSMutableArray *items = [NSMutableArray array];
        PSSpecifier *group = [PSSpecifier groupSpecifierWithName:@"键盘皮肤实验版"];
        [items addObject:group];
        PSSpecifier *toggle = [PSSpecifier preferenceSpecifierNamed:@"启用皮肤"
            target:self set:@selector(setPreferenceValue:specifier:) get:@selector(readPreferenceValue:)
            detail:nil cell:PSSwitchCell edit:nil];
        [toggle setProperty:@"enabled" forKey:@"key"];
        [toggle setProperty:@"com.minis.keyboardskin" forKey:@"defaults"];
        [items addObject:toggle];
        PSSpecifier *note = [PSSpecifier groupSpecifierWithName:@"修改在重新打开键盘后生效。若没有变化，说明当前 iOS 键盘视图尚未匹配。"];
        [items addObject:note];
        _specifiers = [items copy];
    }
    return _specifiers;
}
@end
