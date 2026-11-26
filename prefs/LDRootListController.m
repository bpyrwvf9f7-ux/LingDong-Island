#import "LDRootListController.h"

#define LD_PREFS_DOMAIN @"com.lingdong.island"
#define LD_PREFS_DOMAIN_C "com.lingdong.island"
#define LD_PREFS_CHANGED "com.lingdong.island/prefschanged"
#define LD_TEST_NOTIFY "com.lingdong.island/test"
#define LD_RESPRING_NOTIFY "com.lingdong.island/respring"

@implementation LDRootListController {
    NSArray *_ldSpecifiers;
}

- (NSArray *)specifiers {
    if (!_ldSpecifiers) {
        _ldSpecifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];

        /* 按钮类 cell 的 target 默认不一定是控制器，这里显式补上。 */
        for (PSSpecifier *specifier in _ldSpecifiers) {
            NSString *action = [specifier propertyForKey:@"action"];
            if (action.length > 0) {
                if ([specifier respondsToSelector:@selector(setTarget:)]) {
                    [specifier setTarget:self];
                } else {
                    [specifier setProperty:self forKey:@"target"];
                }
            }
        }
    }
    return _ldSpecifiers;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"灵动动动岛";
}

#pragma mark - Preferences

- (id)readPreferenceValue:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (key.length == 0) return nil;

    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:LD_PREFS_DOMAIN];
    id value = [defaults objectForKey:key];
    if (value) return value;

    CFPropertyListRef preference = CFPreferencesCopyAppValue((__bridge CFStringRef)key,
                                                             CFSTR(LD_PREFS_DOMAIN_C));
    value = (__bridge_transfer id)preference;
    return value ?: [specifier propertyForKey:@"default"];
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (key.length == 0) return;

    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:LD_PREFS_DOMAIN];
    [defaults setObject:value forKey:key];
    [defaults synchronize];

    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         CFSTR(LD_PREFS_CHANGED),
                                         NULL, NULL, YES);
}

#pragma mark - Buttons

- (void)ldTestNotification {
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         CFSTR(LD_TEST_NOTIFY),
                                         NULL, NULL, YES);
}

- (void)ldRespring {
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         CFSTR(LD_RESPRING_NOTIFY),
                                         NULL, NULL, YES);
}

- (void)ldResetDefaults {
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:LD_PREFS_DOMAIN];
    [defaults removePersistentDomainForName:LD_PREFS_DOMAIN];
    [defaults synchronize];

    _ldSpecifiers = nil;
    [self reloadSpecifiers];

    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         CFSTR(LD_PREFS_CHANGED),
                                         NULL, NULL, YES);
}

@end
