#import "LDCommon.h"

@interface LDPrefs : NSObject

+ (instancetype)sharedInstance;
- (void)reload;

@property (nonatomic, assign) BOOL enabled;             // 总开关
@property (nonatomic, assign) BOOL replaceBanner;       // 用灵动岛替换系统横幅
@property (nonatomic, assign) BOOL onlyWhenUnlocked;    // 仅在解锁时上岛
@property (nonatomic, assign) BOOL showAppIcon;         // 显示 App 图标
@property (nonatomic, assign) BOOL showContent;         // 显示通知正文
@property (nonatomic, assign) BOOL haptic;              // 触感反馈
@property (nonatomic, assign) CGFloat compactWidth;     // 紧凑态宽度
@property (nonatomic, assign) CGFloat compactHeight;    // 紧凑态高度
@property (nonatomic, assign) CGFloat expandedWidth;    // 展开态宽度
@property (nonatomic, assign) CGFloat expandedHeight;   // 展开态高度
@property (nonatomic, assign) CGFloat topOffset;        // 垂直偏移
@property (nonatomic, assign) CGFloat expandDuration;   // 展开停留秒数
@property (nonatomic, assign) CGFloat hideDuration;     // 收起后停留秒数
@property (nonatomic, assign) NSInteger maxQueue;       // 队列上限

@end
