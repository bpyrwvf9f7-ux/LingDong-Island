#import "LDCommon.h"

@interface LDNotificationItem : NSObject

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *bundleID;
@property (nonatomic, copy) NSString *appName;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *message;
@property (nonatomic, strong) UIImage *icon;
@property (nonatomic, strong) NSDate *date;

+ (instancetype)itemFromBanner:(id)banner;
+ (instancetype)itemFromRequest:(id)request;
+ (instancetype)testItem;

@end

/* 有些系统版本会在横幅真正弹出之前先配置内容视图，这里留一份最近的请求备用。 */
void LDRememberNotificationRequest(id request);
id LDRecentNotificationRequest(void);
