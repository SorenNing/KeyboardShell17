#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <UIKit/UIKit.h>
#import "../KS17Preferences.h"

@interface KS17RootListController : PSListController <UIColorPickerViewControllerDelegate>
@property (nonatomic, copy) NSString *activeColorKey;
@end

@implementation KS17RootListController

- (NSArray *)specifiers {
    NSArray *current = [self valueForKey:@"_specifiers"];
    if (!current) {
        current = [self loadSpecifiersFromPlistName:@"Root" target:self];
        [self setValue:current forKey:@"_specifiers"];
    }
    return current;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self ks17_refreshLabels];
}

- (NSMutableDictionary *)ks17_currentConfig {
    return KS17NormalizedConfig(KS17ReadConfigDictionary());
}

- (void)ks17_refreshLabels {
    NSDictionary *cfg = [self ks17_currentConfig];
    NSString *baseHex = cfg[@"CustomBaseColor"] ?: @"#E1E2E6";
    NSString *capHex = cfg[@"CustomCapColor"] ?: @"#FFFFFF";
    for (PSSpecifier *spec in [self specifiers]) {
        NSString *key = [spec propertyForKey:@"id"];
        if ([key isEqualToString:@"PickBaseColor"]) {
            spec.name = [NSString stringWithFormat:@"选择底板底色（%@）", baseHex];
        } else if ([key isEqualToString:@"PickCapColor"]) {
            spec.name = [NSString stringWithFormat:@"选择键帽颜色（%@）", capHex];
        }
    }
    [self reloadSpecifiers];
}

- (id)readPreferenceValue:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (!key.length) return [super readPreferenceValue:specifier];
    NSDictionary *cfg = [self ks17_currentConfig];
    return cfg[key] ?: [specifier propertyForKey:@"default"];
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (key.length && value) {
        NSMutableDictionary *cfg = [self ks17_currentConfig];
        cfg[key] = value;
        KS17WriteConfigDictionary(cfg);
    }
    [super setPreferenceValue:value specifier:specifier];
}

- (void)ks17_presentColorPickerForKey:(NSString *)key title:(NSString *)title fallbackHex:(uint32_t)fallbackHex {
    self.activeColorKey = key;
    NSDictionary *cfg = [self ks17_currentConfig];
    uint32_t hex = fallbackHex;
    KS17ParseHex(cfg[key], &hex);
    UIColorPickerViewController *picker = [[UIColorPickerViewController alloc] init];
    picker.delegate = self;
    picker.title = title;
    picker.supportsAlpha = NO;
    picker.selectedColor = KS17UIColorFromHex(hex);
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)pickBaseColor:(PSSpecifier *)specifier {
    (void)specifier;
    [self ks17_presentColorPickerForKey:@"CustomBaseColor" title:@"选择底板底色" fallbackHex:0xE1E2E6];
}

- (void)pickCapColor:(PSSpecifier *)specifier {
    (void)specifier;
    [self ks17_presentColorPickerForKey:@"CustomCapColor" title:@"选择键帽颜色" fallbackHex:0xFFFFFF];
}

- (void)resetColors:(PSSpecifier *)specifier {
    (void)specifier;
    KS17WriteConfigDictionary(@{
        @"CustomBaseEnabled": @NO,
        @"CustomBaseColor": @"#E1E2E6",
        @"CustomCapEnabled": @NO,
        @"CustomCapColor": @"#FFFFFF",
    });
    [self setValue:nil forKey:@"_specifiers"];
    [self specifiers];
    [self ks17_refreshLabels];
}

- (void)colorPickerViewControllerDidSelectColor:(UIColorPickerViewController *)viewController {
    if (!self.activeColorKey.length) return;
    uint32_t fallback = [self.activeColorKey isEqualToString:@"CustomCapColor"] ? 0xFFFFFF : 0xE1E2E6;
    uint32_t hex = KS17HexFromUIColor(viewController.selectedColor, fallback);
    NSMutableDictionary *cfg = [self ks17_currentConfig];
    cfg[self.activeColorKey] = KS17HexString(hex);
    if ([self.activeColorKey isEqualToString:@"CustomBaseColor"]) cfg[@"CustomBaseEnabled"] = @YES;
    if ([self.activeColorKey isEqualToString:@"CustomCapColor"]) cfg[@"CustomCapEnabled"] = @YES;
    KS17WriteConfigDictionary(cfg);
    [self ks17_refreshLabels];
}

- (void)colorPickerViewControllerDidFinish:(UIColorPickerViewController *)viewController {
    [self colorPickerViewControllerDidSelectColor:viewController];
    self.activeColorKey = nil;
}

@end
