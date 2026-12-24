#import "Options.h"
#import "ModuleGIFSwitches.h"
#import "CCPrefs.h"
#import <notify.h>
#if defined(CCP_ROOTHIDE)
extern const char *jbroot(const char *path);
#else
#import <dlfcn.h>
#endif

NSString *CCThemeRoot(void) {
    static NSString *folder;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        const char *rel="/Library/Application Support/ControllCenter Plus";
#if defined(CCP_ROOTHIDE)
        const char *path=jbroot(rel);
        folder=path ? @(path) : @(rel);
#else
        const char *(*root)(const char *) = dlsym(RTLD_DEFAULT,"jbrootpath");
        const char *path = root ? root(rel) : NULL;
        folder = path ? @(path) : [@"/var/jb" stringByAppendingString:@(rel)];
#endif
    });
    return folder;
}
NSString *CCSafeName(id v) {
    return [v isKindOfClass:NSString.class] && [v length] && ![v hasPrefix:@"."] &&
        [v isEqualToString:[v lastPathComponent]] && ![v containsString:@"/"] ? v : nil;
}
// Existing installations can keep their themes in CCPlus. A new theme with
// the same name takes precedence, without moving or overwriting any files.
NSArray<NSString *> *CCThemeRoots(void) {
    static NSArray *roots;
    static dispatch_once_t once;
    dispatch_once(&once,^{
        NSString *primary=CCThemeRoot();
        NSString *legacy=[primary.stringByDeletingLastPathComponent stringByAppendingPathComponent:@"CCPlus"];
        roots=@[primary,legacy];
    });
    return roots;
}
NSString *CCThemeFolder(NSString *name) {
    if (!CCSafeName(name)) return nil;
    NSFileManager *fm=NSFileManager.defaultManager;
    for (NSString *root in CCThemeRoots()) {
        BOOL directory=NO;
        NSString *path=[root stringByAppendingPathComponent:name];
        if ([fm fileExistsAtPath:path isDirectory:&directory] && directory && [fm isReadableFileAtPath:path])
            return path;
    }
    return nil;
}
static BOOL scalar(id x) {
    return ([x isKindOfClass:NSString.class] && [x length]<=1024) ||
           ([x isKindOfClass:NSNumber.class] && isfinite([x doubleValue]));
}
static BOOL featureKey(id key) {
    return [key isKindOfClass:NSString.class] && CCKeyIsOption([key UTF8String]);
}
static NSDictionary *readRaw(NSString *domain, NSString *file) {
    CFStringRef app=(__bridge CFStringRef)domain;
    CFPreferencesSynchronize(app,kCFPreferencesCurrentUser,kCFPreferencesAnyHost);
    NSDictionary *stored=CFBridgingRelease(CFPreferencesCopyMultiple(NULL,app,kCFPreferencesCurrentUser,kCFPreferencesAnyHost));
    if (!stored.count) stored=[NSDictionary dictionaryWithContentsOfFile:file];
    return stored ?: @{};
}
// Compatibility with older installations. Consult legacy settings only while the new
// domain is empty. Never write to the legacy domain, even on migration.
static NSDictionary *readOptions(BOOL *migrating) {
    NSDictionary *raw=readRaw(CCDomain, CCFile);
    if (!raw.count) {
        static NSDictionary *legacy;
        static dispatch_once_t once;
        dispatch_once(&once, ^{
            legacy=readRaw(@"con.saoqiang.ccplus", @"/var/mobile/Library/Preferences/con.saoqiang.ccplus.plist");
        });
        if (migrating) *migrating=legacy.count>0;
        raw=legacy;
    }
    // Missing keys inherit the compact readout. Explicit OFF values survive upgrades.
    NSMutableDictionary *p=[@{@"ccbSliderPercentEnabled":@YES,
                               @"ccbSliderCustomIDEnabled":@YES} mutableCopy];
    for (NSString *k in raw) {
        id value=raw[k];
        if (!featureKey(k) || !scalar(value)) continue;
        if ([k isEqual:CCTheme] && !CCSafeName(value)) continue;
        p[k]=value;
    }
    // Legacy connectivity was one switch. Inherit it only for an existing
    // selection. A new explicit OFF must survive subsequent reads and writes.
    if ([p[@"ccbModuleGIFConnectivityEnabled"] boolValue]) for (int i=0;i<6;i++) {
        NSString *gate=CCGIFGate(i);
        id asset=p[[NSString stringWithFormat:@"ccbModuleGIF%dAsset",i]];
        if (!p[gate] && [asset isKindOfClass:NSString.class] && [asset length]) p[gate]=@YES;
    }
    return [p copy];
}
#include <stdatomic.h>
static atomic_bool chinese84;
BOOL CCChinese84(void) { return atomic_load(&chinese84); }
NSDictionary *CCRead(void) {
    NSDictionary *p=readOptions(NULL);
    atomic_store(&chinese84,[p[CCLanguage84] boolValue]);
    return p;
}
BOOL CCMutate(void (^mutation)(NSMutableDictionary *)) {
    @synchronized ([NSFileManager defaultManager]) {
        BOOL migrating=NO;
        NSDictionary *before=readOptions(&migrating);
        NSMutableDictionary *p=[before mutableCopy];
        mutation(p);
        NSMutableDictionary *updates=[NSMutableDictionary new];
        NSMutableArray *deletions=[NSMutableArray new];
        for (NSString *k in p)
            if (featureKey(k) && scalar(p[k]) && (migrating || ![before[k] isEqual:p[k]])) updates[k]=p[k];
        if (migrating) updates[@"migrationComplete"]=@YES;
        else for (NSString *k in before) if (!p[k]) [deletions addObject:k];
        if (!updates.count && !deletions.count) return YES;
        // Purge obsolete values on the next save in our domain only.
        [deletions addObjectsFromArray:@[@"ccbSliderManualOffsetEnabled",@"ccbSliderIconOffset",
            @"ccbSliderIconColorEnabled",@"ccbSliderBrightnessIconColorHex",
            @"ccbSliderVolumeIconColorHex",@"ccbSliderTextColorHex"]];
        CFStringRef app=(__bridge CFStringRef)CCDomain;
        CFPreferencesSetMultiple((__bridge CFDictionaryRef)updates,(__bridge CFArrayRef)deletions,app,
                                 kCFPreferencesCurrentUser,kCFPreferencesAnyHost);
        if (!CFPreferencesSynchronize(app,kCFPreferencesCurrentUser,kCFPreferencesAnyHost)) return NO;
        notify_post(CCReload);
        return YES;
    }
}
double CCNumber(id v,double fallback,double min,double max) {
    if (![v respondsToSelector:@selector(doubleValue)] || ([v isKindOfClass:NSString.class] && ![v length])) return fallback;
    double x=[v doubleValue];
    return isfinite(x) ? fmin(max,fmax(min,x)) : fallback;
}
UIColor *CCColor(NSString *value, NSNumber *alpha) {
    NSArray *parts=[[value description] componentsSeparatedByString:@"/"];
    NSString *s=parts.firstObject;
    if ([s hasPrefix:@"#"]) s=[s substringFromIndex:1];
    unsigned rgb=0;
    NSScanner *sc=[NSScanner scannerWithString:s ?: @""];
    if (s.length!=6 || ![sc scanHexInt:&rgb] || !sc.isAtEnd) rgb=0xffffff;
    double a=CCNumber(alpha ?: (parts.count>1?parts[1]:nil),100,0,100)/100.0;
    return [UIColor colorWithRed:(rgb>>16)/255. green:((rgb>>8)&255)/255. blue:(rgb&255)/255. alpha:a];
}
NSString *CCColorString(UIColor *c) {
    CGFloat r=1,g=1,b=1,a=1;
    [c getRed:&r green:&g blue:&b alpha:&a];
    return [NSString stringWithFormat:@"#%02X%02X%02X/%ld",
            (unsigned)lround(fmin(1,fmax(0,r))*255),(unsigned)lround(fmin(1,fmax(0,g))*255),
            (unsigned)lround(fmin(1,fmax(0,b))*255),lround(a*100)];
}
NSString *CCStoredColor(NSDictionary *p,NSString *key,NSString *fallback) {
    return [p[key] isKindOfClass:NSString.class] ? p[key] : fallback;
}
