#import "LDCommon.h"

@interface LDNotifier : NSObject

+ (instancetype)sharedInstance;
- (void)start;
- (BOOL)handleBanner:(id)banner;
- (void)showTestNotification;
- (void)openBundleID:(NSString *)bundleID;
- (void)refreshAppearance;

@end
