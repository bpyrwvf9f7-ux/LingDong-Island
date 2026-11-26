#import "LDPrefs.h"

/*
 设置面板用 NSUserDefaults(suite) 写盘，文件固定落在下面这个路径。
 SpringBoard 里直接读文件最可靠：CFPreferences 有进程内缓存，跨进程改设置后
 不一定能立刻看到新值；文件读取没有这个问题。读不到时再退回 CFPreferences。
 */
static NSString *const kLDPrefsFilePath = @"/var/mobile/Library/Preferences/com.lingdong.island.plist";

static id LDPreferenceObject(NSString *key) {
    CFPropertyListRef value = CFPreferencesCopyAppValue((__bridge CFStringRef)key,
                                                        CFSTR(LD_PREFS_DOMAIN_C));
    return (__bridge_transfer id)value;
}

static id LDPreferenceValue(NSDictionary *fileValues, NSString *key) {
    id value = fileValues[key];
    if (value) return value;
    return LDPreferenceObject(key);
}

static BOOL LDPreferenceBool(NSDictionary *fileValues, NSString *key, BOOL fallback) {
    id value = LDPreferenceValue(fileValues, key);
    if (!value) return fallback;
    return [value boolValue];
}

static CGFloat LDPreferenceFloat(NSDictionary *fileValues, NSString *key, CGFloat fallback) {
    id value = LDPreferenceValue(fileValues, key);
    if (!value) return fallback;
    return (CGFloat)[value doubleValue];
}

static NSInteger LDPreferenceInteger(NSDictionary *fileValues, NSString *key, NSInteger fallback) {
    id value = LDPreferenceValue(fileValues, key);
    if (!value) return fallback;
    return [value integerValue];
}

@implementation LDPrefs

+ (instancetype)sharedInstance {
    static LDPrefs *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[LDPrefs alloc] init];
        [instance reload];
    });
    return instance;
}

- (void)reload {
    CFPreferencesAppSynchronize(CFSTR(LD_PREFS_DOMAIN_C));

    NSDictionary *fileValues = [NSDictionary dictionaryWithContentsOfFile:kLDPrefsFilePath];
    if (![fileValues isKindOfClass:[NSDictionary class]]) fileValues = @{};

    _enabled = LDPreferenceBool(fileValues, @"enabled", YES);
    _replaceBanner = LDPreferenceBool(fileValues, @"replaceBanner", YES);
    _onlyWhenUnlocked = LDPreferenceBool(fileValues, @"onlyWhenUnlocked", YES);
    _showAppIcon = LDPreferenceBool(fileValues, @"showAppIcon", YES);
    _showContent = LDPreferenceBool(fileValues, @"showContent", YES);
    _haptic = LDPreferenceBool(fileValues, @"haptic", YES);

    _compactWidth = LDPreferenceFloat(fileValues, @"compactWidth", 126.0);
    _compactHeight = LDPreferenceFloat(fileValues, @"compactHeight", 37.33);
    _expandedWidth = LDPreferenceFloat(fileValues, @"expandedWidth", 371.0);
    _expandedHeight = LDPreferenceFloat(fileValues, @"expandedHeight", 104.0);
    _topOffset = LDPreferenceFloat(fileValues, @"topOffset", 0.0);
    _expandDuration = LDPreferenceFloat(fileValues, @"expandDuration", 4.0);
    _hideDuration = LDPreferenceFloat(fileValues, @"hideDuration", 7.0);
    _maxQueue = LDPreferenceInteger(fileValues, @"maxQueue", 3);

    if (_compactWidth < 80.0) _compactWidth = 126.0;
    if (_compactHeight < 24.0) _compactHeight = 37.33;
    if (_expandedWidth < 200.0) _expandedWidth = 371.0;
    if (_expandedHeight < 70.0) _expandedHeight = 104.0;
    if (_expandDuration < 1.0) _expandDuration = 4.0;
    if (_hideDuration < 1.0) _hideDuration = 7.0;
    if (_maxQueue < 1) _maxQueue = 3;
    if (_maxQueue > 8) _maxQueue = 8;
}

@end
