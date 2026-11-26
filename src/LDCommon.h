#ifndef LD_COMMON_H
#define LD_COMMON_H

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreGraphics/CoreGraphics.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <dlfcn.h>

#define LD_PREFS_DOMAIN @"com.lingdong.island"
#define LD_PREFS_DOMAIN_C "com.lingdong.island"
#define LD_NOTIFY_PREFS_CHANGED "com.lingdong.island/prefschanged"
#define LD_NOTIFY_TEST "com.lingdong.island/test"
#define LD_NOTIFY_RESPRING "com.lingdong.island/respring"
#define LD_DISPLAY_NAME @"灵动动动岛"

/* 保留一行日志，方便用 idevicesyslog 排查注入与钩子是否生效。 */
#define LDLog(fmt, ...) NSLog(@"[灵动动动岛] " fmt, ##__VA_ARGS__)

/* 安全地给任意对象发消息：对象不响应时返回 nil / 默认值，绝不抛异常。 */
static inline id LDMsg(id object, NSString *selectorName) {
    if (!object || selectorName.length == 0) return nil;
    SEL selector = NSSelectorFromString(selectorName);
    if (!selector || ![object respondsToSelector:selector]) return nil;
    return ((id (*)(id, SEL))objc_msgSend)(object, selector);
}

static inline BOOL LDBoolMsg(id object, NSString *selectorName, BOOL fallback) {
    if (!object || selectorName.length == 0) return fallback;
    SEL selector = NSSelectorFromString(selectorName);
    if (!selector || ![object respondsToSelector:selector]) return fallback;
    return ((BOOL (*)(id, SEL))objc_msgSend)(object, selector);
}

/*
 先按属性名找 getter，再退回 KVC（KVC 能读到没有 getter 的私有 ivar）。
 两条路都包在异常保护里，私有类改名时只会拿到 nil，不会把 SpringBoard 干掉。
 */
static inline id LDValue(id object, NSString *propertyName) {
    if (!object || propertyName.length == 0) return nil;

    id value = LDMsg(object, propertyName);
    if (value) return value;

    @try {
        value = [object valueForKey:propertyName];
    } @catch (__unused NSException *exception) {
        value = nil;
    }
    return value;
}

static inline NSString *LDStr(id object, NSString *propertyName) {
    id value = LDValue(object, propertyName);
    if ([value isKindOfClass:[NSString class]]) return (NSString *)value;
    if ([value isKindOfClass:[NSAttributedString class]]) return [(NSAttributedString *)value string];
    return nil;
}

#endif
