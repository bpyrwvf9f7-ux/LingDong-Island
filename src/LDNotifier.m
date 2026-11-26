#import "LDNotifier.h"
#import "LDIslandViewController.h"
#import "LDNotificationItem.h"
#import "LDPrefs.h"
#import <stdlib.h>

/* 只有落在岛上的点才属于我们，其余区域完全穿透给系统/App。 */
@interface LDIslandWindow : UIWindow
@end

@implementation LDIslandWindow

- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    if (self.hidden) return NO;
    return [super pointInside:point withEvent:event];
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *view = [super hitTest:point withEvent:event];
    if (view == self.rootViewController.view) return nil;
    return view;
}

@end

static BOOL LDDeviceIsLocked(void) {
    Class managerClass = NSClassFromString(@"SBLockScreenManager");
    if (managerClass) {
        id manager = LDMsg(managerClass, @"sharedInstance");
        if (manager) {
            if ([manager respondsToSelector:NSSelectorFromString(@"isLockScreenVisible")]) {
                return LDBoolMsg(manager, @"isLockScreenVisible", NO);
            }
            if ([manager respondsToSelector:NSSelectorFromString(@"isUILocked")]) {
                return LDBoolMsg(manager, @"isUILocked", NO);
            }
        }
    }
    return NO;
}

static void LDPreferencesChangedCallback(CFNotificationCenterRef center,
                                         void *observer,
                                         CFNotificationName name,
                                         const void *object,
                                         CFDictionaryRef userInfo) {
    dispatch_async(dispatch_get_main_queue(), ^{
        [[LDPrefs sharedInstance] reload];
        [[LDNotifier sharedInstance] refreshAppearance];
    });
}

static void LDTestNotificationCallback(CFNotificationCenterRef center,
                                       void *observer,
                                       CFNotificationName name,
                                       const void *object,
                                       CFDictionaryRef userInfo) {
    dispatch_async(dispatch_get_main_queue(), ^{
        [[LDNotifier sharedInstance] showTestNotification];
    });
}

static void LDRespringCallback(CFNotificationCenterRef center,
                               void *observer,
                               CFNotificationName name,
                               const void *object,
                               CFDictionaryRef userInfo) {
    dispatch_async(dispatch_get_main_queue(), ^{
        exit(0);
    });
}

@implementation LDNotifier {
    LDIslandWindow *_window;
    LDIslandViewController *_controller;
    NSMutableArray<LDNotificationItem *> *_queue;
    NSString *_lastIdentifier;
    CFTimeInterval _lastTime;
    NSUInteger _generation;
    BOOL _visible;
}

+ (instancetype)sharedInstance {
    static LDNotifier *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[LDNotifier alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _queue = [NSMutableArray array];
        _lastTime = 0.0;
        _generation = 0;
        _visible = NO;
    }
    return self;
}

- (void)start {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        [[LDPrefs sharedInstance] reload];

        CFNotificationCenterRef center = CFNotificationCenterGetDarwinNotifyCenter();
        CFNotificationCenterAddObserver(center, (__bridge const void *)(self),
                                        LDPreferencesChangedCallback,
                                        CFSTR(LD_NOTIFY_PREFS_CHANGED), NULL,
                                        CFNotificationSuspensionBehaviorDeliverImmediately);
        CFNotificationCenterAddObserver(center, (__bridge const void *)(self),
                                        LDTestNotificationCallback,
                                        CFSTR(LD_NOTIFY_TEST), NULL,
                                        CFNotificationSuspensionBehaviorDeliverImmediately);
        CFNotificationCenterAddObserver(center, (__bridge const void *)(self),
                                        LDRespringCallback,
                                        CFSTR(LD_NOTIFY_RESPRING), NULL,
                                        CFNotificationSuspensionBehaviorDeliverImmediately);

        LDLog(@"已加载");
    });
}

#pragma mark - Banner entry

- (BOOL)handleBanner:(id)banner {
    LDPrefs *prefs = [LDPrefs sharedInstance];
    if (!prefs.enabled) return NO;

    LDNotificationItem *item = [LDNotificationItem itemFromBanner:banner];
    if (!item) return NO;
    if (item.bundleID.length == 0 && item.title.length == 0) return NO;
    if ([item.bundleID isEqualToString:LD_PREFS_DOMAIN]) return NO;

    /* 锁屏时默认交给系统自己处理，避免和锁屏通知列表重复。 */
    if (LDDeviceIsLocked() && prefs.onlyWhenUnlocked) return NO;

    BOOL duplicate = NO;
    if (item.identifier.length > 0 &&
        _lastIdentifier.length > 0 &&
        [item.identifier isEqualToString:_lastIdentifier] &&
        (CACurrentMediaTime() - _lastTime) < 2.0) {
        duplicate = YES;
    }

    if (!duplicate) {
        _lastIdentifier = item.identifier;
        _lastTime = CACurrentMediaTime();
        LDLog(@"上岛: %@ | %@", item.bundleID, item.title);
        [self enqueueItem:item];
    }

    /* 同一个通知被多个钩子点命中时，也要把重复的系统横幅吞掉。 */
    return prefs.replaceBanner;
}

- (void)enqueueItem:(LDNotificationItem *)item {
    LDPrefs *prefs = [LDPrefs sharedInstance];
    [_queue addObject:item];
    while ((NSInteger)_queue.count > prefs.maxQueue) {
        [_queue removeObjectAtIndex:0];
    }
    [self presentItem:item];
}

- (void)presentItem:(LDNotificationItem *)item {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self presentItem:item];
        });
        return;
    }

    [self ensureUI];
    _window.hidden = NO;
    _visible = YES;

    [_controller presentItem:item badge:(NSInteger)_queue.count];
    [self scheduleTimers];
    [self triggerHaptic];
}

- (void)showTestNotification {
    [[LDPrefs sharedInstance] reload];
    [self ensureUI];

    LDNotificationItem *item = [LDNotificationItem testItem];
    [_queue removeAllObjects];
    [_queue addObject:item];
    [self presentItem:item];
}

#pragma mark - Timers

- (void)scheduleTimers {
    _generation += 1;
    NSUInteger generation = _generation;

    LDPrefs *prefs = [LDPrefs sharedInstance];
    NSTimeInterval expand = MAX(1.5, prefs.expandDuration);
    NSTimeInterval hide = MAX(1.0, prefs.hideDuration);

    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(expand * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        LDNotifier *strongSelf = weakSelf;
        if (!strongSelf || strongSelf->_generation != generation) return;
        [strongSelf->_controller collapseAnimated:YES];
    });

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)((expand + hide) * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        LDNotifier *strongSelf = weakSelf;
        if (!strongSelf || strongSelf->_generation != generation) return;
        [strongSelf hideIsland];
    });
}

- (void)hideIsland {
    _generation += 1;
    NSUInteger generation = _generation;
    _visible = NO;
    [_queue removeAllObjects];

    if (!_controller) return;
    __weak typeof(self) weakSelf = self;
    [_controller hideAnimated:YES completion:^{
        LDNotifier *strongSelf = weakSelf;
        if (!strongSelf) return;
        /* 动画期间如果又来了新通知，generation 会变化，此时不能再把窗口藏起来。 */
        if (strongSelf->_generation != generation) return;
        strongSelf->_window.hidden = YES;
    }];
}

#pragma mark - Actions

- (void)openItem:(LDNotificationItem *)item {
    [self hideIsland];
    if (item.bundleID.length > 0) {
        [self openBundleID:item.bundleID];
    }
}

- (void)openBundleID:(NSString *)bundleID {
    Class workspaceClass = NSClassFromString(@"LSApplicationWorkspace");
    if (!workspaceClass) return;

    id workspace = LDMsg(workspaceClass, @"defaultWorkspace");
    SEL selector = NSSelectorFromString(@"openApplicationWithBundleID:");
    if (!workspace || ![workspace respondsToSelector:selector]) return;

    ((void (*)(id, SEL, NSString *))objc_msgSend)(workspace, selector, bundleID);
}

- (void)refreshAppearance {
    if (!_controller) return;
    [_controller reloadAppearance];
}

- (void)triggerHaptic {
    if (![LDPrefs sharedInstance].haptic) return;
    UIImpactFeedbackGenerator *generator =
        [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [generator prepare];
    [generator impactOccurred];
}

#pragma mark - UI

- (void)ensureUI {
    if (_window) return;

    CGRect bounds = [UIScreen mainScreen].bounds;
    _window = [[LDIslandWindow alloc] initWithFrame:bounds];
    _window.windowLevel = UIWindowLevelAlert + 40.0;
    _window.backgroundColor = [UIColor clearColor];
    _window.opaque = NO;

    _controller = [[LDIslandViewController alloc] init];

    __weak typeof(self) weakSelf = self;
    _controller.onOpen = ^(LDNotificationItem *item) {
        [weakSelf openItem:item];
    };
    _controller.onDismiss = ^{
        [weakSelf hideIsland];
    };
    _controller.onExpand = ^{
        [weakSelf scheduleTimers];
    };

    _window.rootViewController = _controller;

    /* 优先挂到 SpringBoard 已有窗口所在的场景上，拿不到再退回 connectedScenes。 */
    UIWindowScene *scene = nil;
    for (UIWindow *existing in [UIApplication sharedApplication].windows) {
        if (existing.windowScene) {
            scene = existing.windowScene;
            break;
        }
    }
    if (!scene) {
        for (UIScene *candidate in [UIApplication sharedApplication].connectedScenes) {
            if ([candidate isKindOfClass:[UIWindowScene class]]) {
                scene = (UIWindowScene *)candidate;
                break;
            }
        }
    }
    if (scene) _window.windowScene = scene;

    _window.hidden = YES;
}

@end
