#pragma once
#import <UIKit/UIKit.h>
#define CCDomain @"com.saoqiang.controllcenter"
#define CCFile @"/var/mobile/Library/Preferences/com.saoqiang.controllcenter.plist"
#define CCMaster @"ccbMasterEnabled"
#define CCThemeArchive @"CCPlusAssets.plist"
#define CCTheme @"ccbCurrentThemeName"
#define CCThemeRefresh "com.saoqiang.controllcenter.refresh-theme.v30"
#define CCReload "com.saoqiang.controllcenter.settings-changed"

NSDictionary *CCRead(void);
BOOL CCMutate(void (^mutation)(NSMutableDictionary *));
NSString *CCThemeRoot(void);
NSArray<NSString *> *CCThemeRoots(void);
NSString *CCThemeFolder(NSString *name);
NSString *CCSafeName(id value);
UIColor *CCColor(NSString *value, NSNumber *alpha);
NSString *CCColorString(UIColor *color);
NSString *CCStoredColor(NSDictionary *p, NSString *key, NSString *fallback);
double CCNumber(id value, double fallback, double min, double max);

#define CCLanguage84 @"ccbLanguageZH"
BOOL CCChinese84(void);
