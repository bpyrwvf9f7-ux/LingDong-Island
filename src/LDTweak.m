#import "LDCommon.h"
#import "LDNotifier.h"
#import "LDNotificationItem.h"

typedef void (*LDMSHookMessageExFunction)(Class, SEL, IMP, IMP *);

static LDMSHookMessageExFunction LDMSHook = NULL;
static NSMutableDictionary<NSString *, NSValue *> *LDOriginalIMPs = nil;

static NSString *LDHookKey(Class cls, SEL sel) {
    return [NSString stringWithFormat:@"%s|%s", class_getName(cls), sel_getName(sel)];
}

/*
 安装一个实例方法钩子，并把原始 IMP 记下来。
 这里用 dlsym 解析 MSHookMessageEx，这样即使注入环境里没有 Substrate 符号也不会
 在 dyld 加载阶段直接失败；类或方法不存在时安静跳过，避免在别的系统版本上崩溃。
 */
static BOOL LDInstallHook(Class cls, SEL sel, IMP replacement) {
    if (!cls || !sel || !replacement || !LDMSHook) return NO;
    if (!class_getInstanceMethod(cls, sel)) return NO;

    IMP original = NULL;
    LDMSHook(cls, sel, replacement, &original);
    if (!original) return NO;

    if (!LDOriginalIMPs) LDOriginalIMPs = [NSMutableDictionary dictionary];
    LDOriginalIMPs[LDHookKey(cls, sel)] = [NSValue valueWithPointer:(const void *)original];
    return YES;
}

static IMP LDOriginalFor(id object, SEL selector);

static void LDHookPresentBannerOne(id self, SEL _cmd, id banner) {
    if ([[LDNotifier sharedInstance] handleBanner:banner]) return;

    IMP original = LDOriginalFor(self, _cmd);
    if (original) {
        ((void (*)(id, SEL, id))original)(self, _cmd, banner);
    }
}

static void LDHookPresentBannerTwo(id self, SEL _cmd, id banner, BOOL animated) {
    if ([[LDNotifier sharedInstance] handleBanner:banner]) return;

    IMP original = LDOriginalFor(self, _cmd);
    if (original) {
        ((void (*)(id, SEL, id, BOOL))original)(self, _cmd, banner, animated);
    }
}

static void LDHookPresentBannerThree(id self, SEL _cmd, id banner, BOOL animated, id completion) {
    if ([[LDNotifier sharedInstance] handleBanner:banner]) return;

    IMP original = LDOriginalFor(self, _cmd);
    if (original) {
        ((void (*)(id, SEL, id, BOOL, id))original)(self, _cmd, banner, animated, completion);
    }
}

static void LDHookConfigureRequest(id self, SEL _cmd, id request) {
    LDRememberNotificationRequest(request);

    IMP original = LDOriginalFor(self, _cmd);
    if (original) {
        ((void (*)(id, SEL, id))original)(self, _cmd, request);
    }
}

/*
 判断某个 IMP 是不是我们自己装的替换函数。
 当同一个 selector 同时钩住父类和子类、而子类本身没有实现（继承父类）时，
 MSHookMessageEx 交给子类的 "原始 IMP" 其实是我们挂在父类上的替换函数；
 直接调用它会在 LDOriginalFor 里再次查到它自己，形成无限递归。
 这里把这类 IMP 跳过，继续沿类链向上找真正的原始实现。
 */
static BOOL LDIsReplacementIMP(IMP imp) {
    return imp == (IMP)LDHookPresentBannerOne
        || imp == (IMP)LDHookPresentBannerTwo
        || imp == (IMP)LDHookPresentBannerThree
        || imp == (IMP)LDHookConfigureRequest;
}

static IMP LDOriginalFor(id object, SEL selector) {
    for (Class cls = object_getClass(object); cls; cls = class_getSuperclass(cls)) {
        NSValue *value = LDOriginalIMPs[LDHookKey(cls, selector)];
        if (!value) continue;

        IMP imp = (IMP)[value pointerValue];
        if (LDIsReplacementIMP(imp)) continue;
        return imp;
    }
    return NULL;
}

static void LDInstallHooks(void) {
    LDMSHook = (LDMSHookMessageExFunction)dlsym(RTLD_DEFAULT, "MSHookMessageEx");
    if (!LDMSHook) {
        LDMSHook = (LDMSHookMessageExFunction)dlsym(RTLD_DEFAULT, "_MSHookMessageEx");
    }
    if (!LDMSHook) {
        LDLog(@"未找到 hook 引擎，请确认已经安装 ElleKit");
        return;
    }

    /* 通知横幅的入口，不同 iOS 16 小版本上可能落在不同的类里，全部尝试。 */
    NSArray<NSString *> *bannerClasses = @[
        @"SBBannerManager",
        @"SBNotificationBannerDestination",
        @"SBBannerController"
    ];

    for (NSString *name in bannerClasses) {
        Class cls = NSClassFromString(name);
        if (!cls) continue;
        BOOL one = LDInstallHook(cls, @selector(presentBanner:), (IMP)LDHookPresentBannerOne);
        BOOL two = LDInstallHook(cls, @selector(presentBanner:animated:), (IMP)LDHookPresentBannerTwo);
        BOOL three = LDInstallHook(cls, @selector(presentBanner:animated:completion:), (IMP)LDHookPresentBannerThree);
        LDLog(@"%@: %d%d%d", name, one, two, three);
    }

    /* 内容视图会先拿到 NCNotificationRequest，留一份备用。 */
    NSArray<NSString *> *contentClasses = @[
        @"NCNotificationContentView",
        @"NCNotificationSeamlessContentView",
        @"NCNotificationShortLookView"
    ];

    for (NSString *name in contentClasses) {
        Class cls = NSClassFromString(name);
        if (!cls) continue;
        LDInstallHook(cls, @selector(configureWithNotificationRequest:), (IMP)LDHookConfigureRequest);
    }

    LDLog(@"钩子安装完成");
}

__attribute__((constructor)) static void LDTweakEntry(void) {
    @autoreleasepool {
        NSString *bundleID = [NSBundle mainBundle].bundleIdentifier;
        if (bundleID.length == 0) {
            bundleID = [NSProcessInfo processInfo].processName;
        }
        if (![bundleID isEqualToString:@"com.apple.springboard"] &&
            ![bundleID isEqualToString:@"SpringBoard"]) {
            return;
        }

        LDLog(@"正在启动");
        [[LDNotifier sharedInstance] start];
        LDInstallHooks();
    }
}
