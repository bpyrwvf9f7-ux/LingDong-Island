#import "LDNotificationItem.h"

@interface LDNotificationItem ()
+ (instancetype)itemFromObject:(id)object;
@end

static id LDLastRequest = nil;
static NSTimeInterval LDLastRequestTime = 0.0;

void LDRememberNotificationRequest(id request) {
    if (!request) return;
    LDLastRequest = request;
    LDLastRequestTime = [NSDate timeIntervalSinceReferenceDate];
}

id LDRecentNotificationRequest(void) {
    if (!LDLastRequest) return nil;
    NSTimeInterval age = [NSDate timeIntervalSinceReferenceDate] - LDLastRequestTime;
    if (age < 0.0 || age > 1.5) return nil;
    return LDLastRequest;
}

/*
 横幅对象的结构在不同系统版本上并不一致：
 有时本身就是 NCNotificationRequest，有时藏在 request / notificationRequest /
 presentable / bannerView 等属性里。这里按深度优先逐层尝试，全部用
 respondsToSelector: 保护，取不到就返回 nil，绝不因为私有 API 改名而崩溃。
 */
static id LDResolveRequest(id object, NSInteger depth) {
    if (!object || depth > 4) return nil;

    Class requestClass = NSClassFromString(@"NCNotificationRequest");
    if (requestClass && [object isKindOfClass:requestClass]) return object;

    if ([object isKindOfClass:[NSString class]] ||
        [object isKindOfClass:[NSNumber class]] ||
        [object isKindOfClass:[NSArray class]] ||
        [object isKindOfClass:[NSDictionary class]]) {
        return nil;
    }

    NSArray<NSString *> *keys = @[
        @"notificationRequest", @"_notificationRequest",
        @"request", @"_request",
        @"presentable", @"_presentable",
        @"bannerView", @"_bannerView",
        @"contentView", @"_contentView"
    ];

    for (NSString *key in keys) {
        id child = LDValue(object, key);
        if (!child || child == object) continue;
        id found = LDResolveRequest(child, depth + 1);
        if (found) return found;
    }
    return nil;
}

static UIImage *LDApplicationIcon(NSString *bundleID) {
    if (bundleID.length == 0) return nil;

    SEL selector = NSSelectorFromString(@"_applicationIconImageForBundleIdentifier:format:scale:");
    if (![[UIImage class] respondsToSelector:selector]) return nil;

    UIImage *(*function)(id, SEL, NSString *, int, CGFloat) =
        (UIImage *(*)(id, SEL, NSString *, int, CGFloat))objc_msgSend;
    UIImage *image = function([UIImage class], selector, bundleID, 0, [UIScreen mainScreen].scale);
    if ([image isKindOfClass:[UIImage class]]) return image;
    return nil;
}

static NSString *LDApplicationName(NSString *bundleID) {
    if (bundleID.length == 0) return @"通知";

    Class proxyClass = NSClassFromString(@"LSApplicationProxy");
    if (proxyClass) {
        SEL selector = NSSelectorFromString(@"applicationProxyForIdentifier:");
        if ([proxyClass respondsToSelector:selector]) {
            id (*function)(id, SEL, NSString *) = (id (*)(id, SEL, NSString *))objc_msgSend;
            id proxy = function(proxyClass, selector, bundleID);
            NSString *name = LDStr(proxy, @"localizedName");
            if (name.length > 0) return name;
        }
    }

    NSString *lastComponent = [bundleID componentsSeparatedByString:@"."].lastObject;
    if (lastComponent.length > 0) return lastComponent;
    return @"通知";
}

@implementation LDNotificationItem

+ (instancetype)itemFromBanner:(id)banner {
    id resolved = LDResolveRequest(banner, 0);
    if (!resolved) resolved = LDRecentNotificationRequest();

    LDNotificationItem *fallback = nil;
    NSArray *candidates = @[ resolved ?: [NSNull null], banner ?: [NSNull null] ];

    for (id candidate in candidates) {
        if (candidate == [NSNull null]) continue;
        LDNotificationItem *item = [self itemFromObject:candidate];
        if (!item) continue;
        if (item.title.length > 0 || item.message.length > 0 || item.bundleID.length > 0) {
            return item;
        }
        if (!fallback) fallback = item;
    }
    return fallback;
}

+ (instancetype)itemFromRequest:(id)request {
    return [self itemFromObject:request];
}

+ (instancetype)itemFromObject:(id)object {
    if (!object) return nil;

    id content = LDValue(object, @"content") ?: LDValue(object, @"notificationContent");

    NSString *title = LDStr(content, @"title")
        ?: LDStr(object, @"title")
        ?: LDStr(object, @"_title");
    NSString *message = LDStr(content, @"message")
        ?: LDStr(object, @"message")
        ?: LDStr(object, @"_message");
    NSString *subtitle = LDStr(content, @"subtitle")
        ?: LDStr(object, @"subtitle");
    NSString *bundleID = LDStr(object, @"sectionIdentifier")
        ?: LDStr(object, @"bundleIdentifier")
        ?: LDStr(object, @"applicationIdentifier")
        ?: LDStr(object, @"_applicationIdentifier")
        ?: @"";

    if (title.length == 0 && message.length == 0 && bundleID.length == 0) return nil;

    LDNotificationItem *item = [[LDNotificationItem alloc] init];
    item.identifier = LDStr(object, @"notificationIdentifier")
        ?: LDStr(object, @"identifier")
        ?: LDStr(object, @"bulletinID");
    item.bundleID = bundleID;
    item.title = title ?: @"";
    item.subtitle = subtitle ?: @"";
    item.message = message ?: @"";

    id date = LDValue(content, @"date");
    item.date = [date isKindOfClass:[NSDate class]] ? (NSDate *)date : [NSDate date];

    item.appName = LDApplicationName(bundleID);
    item.icon = LDApplicationIcon(bundleID);

    /* 有些横幅只带一张现成的图标图（没有 bundle id），这里兜底用上。 */
    if (!item.icon) {
        id fallbackIcon = LDValue(content, @"icon") ?: LDValue(object, @"iconImage");
        if ([fallbackIcon isKindOfClass:[UIImage class]]) {
            item.icon = (UIImage *)fallbackIcon;
        }
    }

    if (item.title.length == 0 && item.message.length > 0) {
        item.title = item.message;
        item.message = @"";
    }
    return item;
}

+ (instancetype)testItem {
    LDNotificationItem *item = [[LDNotificationItem alloc] init];
    item.identifier = [NSString stringWithFormat:@"lingdong-test-%f",
                       [NSDate timeIntervalSinceReferenceDate]];
    item.bundleID = @"com.apple.MobileSMS";
    item.appName = @"信息";
    item.title = @"灵动动动岛";
    item.message = @"通知已经成功登上灵动岛，点按可以打开对应的 App，上滑可以收起。";
    item.date = [NSDate date];
    item.icon = LDApplicationIcon(item.bundleID);
    return item;
}

@end
