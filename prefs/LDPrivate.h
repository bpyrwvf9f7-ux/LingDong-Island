#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

/*
 只做编译期声明，不链接 Preferences.framework。
 运行时 Settings 进程里本来就有这两个类，链接阶段用 dynamic_lookup 解析。
 */
@interface PSSpecifier : NSObject
- (id)propertyForKey:(NSString *)key;
- (void)setProperty:(id)value forKey:(NSString *)key;
- (void)setTarget:(id)target;
- (NSString *)identifier;
@end

@interface PSListController : UIViewController
- (NSArray *)loadSpecifiersFromPlistName:(NSString *)name target:(id)target;
- (void)reloadSpecifiers;
- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier;
- (id)readPreferenceValue:(PSSpecifier *)specifier;
@end
