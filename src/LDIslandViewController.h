#import "LDCommon.h"
#import "LDNotificationItem.h"

typedef NS_ENUM(NSInteger, LDIslandState) {
    LDIslandStateHidden = 0,
    LDIslandStateCompact,
    LDIslandStateExpanded,
};

@interface LDIslandViewController : UIViewController

@property (nonatomic, copy) void (^onOpen)(LDNotificationItem *item);
@property (nonatomic, copy) void (^onDismiss)(void);
@property (nonatomic, copy) void (^onExpand)(void);

- (void)presentItem:(LDNotificationItem *)item badge:(NSInteger)badge;
- (void)collapseAnimated:(BOOL)animated;
- (void)hideAnimated:(BOOL)animated completion:(void (^)(void))completion;
- (void)reloadAppearance;

@end
