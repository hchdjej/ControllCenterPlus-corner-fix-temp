#pragma once
#import "CCPrefs.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <QuartzCore/QuartzCore.h>

NSDictionary *CCActive(void);
void CCPMusicProgress95(UIViewController *owner,double progress);
BOOL CCHook(const char *cls, BOOL meta, const char *selector, char returns, IMP impl, IMP *original);
#define HOOK(cls,sel,ret,fn) CCHook(cls,NO,sel,ret,(IMP)fn,(IMP *)&fn##Original)
#define CLASS_HOOK(cls,sel,ret,fn) CCHook(cls,YES,sel,ret,(IMP)fn,(IMP *)&fn##Original)
void CCPInstallNativeGroup(void);
void CCPInstallGroupMembership(void);
id CCPActiveModuleManager(void);
void CCPIdentifyVisibleRows(NSArray *keys,NSDictionary *instances);
void CCPGroupStyle(UIView *view);
BOOL CCPGroupedView(UIView *view);
void CCPGroupChange(NSArray *rows);
void CCPGroupRefresh(void);
void CCPGroupWillPresent(void);
void CCPGroupWillExpand(id owner);
void CCPGroupInvalidate(void);
void CCPGroupReset(void);
void CCPGroupPresented(void);
BOOL CCPNativeGridSupported(void);
NSArray<NSString *> *CCPGroupIdentifiers(void);
void CCPSetGroupAvailability(unsigned mask);
void CCPStartStackRegistration(NSDictionary *preferences);
void CCPResumeStackRegistration(void);
void CCPStackCollectionReady(void);
UIView *CCPVisibleModuleCollection(void);
BOOL CCPDeferForExpansion(void);
BOOL CCPChangingGroup(void);
BOOL CCPApplyStackMembership(NSArray *required,NSArray *former);
void CCPUpdateStackRegistration(NSDictionary *before,NSDictionary *after);
void CCInstallLayout(void);
void CCInstallStyling(void);
void CCPModuleBackground(UIView *host,BOOL slider);
void CCPRestoreModuleBackgrounds(void);
void CCPPrepareVideoHost93(CALayer *layer);
void CCPInstallPowerSync(void);
void CCPResetPowerSync(void);
BOOL CCPPowerDisplayOn(void);
void CCInstallThemes(void);
BOOL CCLayoutOptionsChanged(NSDictionary *previous, NSDictionary *next);
BOOL CCRebuildLayout(void);
void CCReloadThemes(NSDictionary *previous,NSDictionary *next);
void CCRefreshThemeView(UIView *view);
void CCUpdateSliders(UIView *root);
void CCRefreshPanelSliders(UIView *root,BOOL invalidateLayout);
void CCRegisterVideoSliders(BOOL brightness,BOOL volume);
void CCStyleSlider(UIView *v);
void CCInstallSliders(void);
void CCVisit(UIView *root, int depth, void (^visit)(UIView *));
BOOL CCInside(UIView *view,NSString *component);
UIViewController *CCController(UIView *view,NSString *component);
id CCField(id obj, NSString *key);
static inline BOOL CCNamed(id obj,NSString *name) {
    return obj && [NSStringFromClass([obj class]) containsString:name];
}
static inline BOOL CCFlag(NSDictionary *p,NSString *k) {
    return [p[k] respondsToSelector:@selector(boolValue)] && [p[k] boolValue];
}
static inline BOOL CCExpanded(id c) {
    SEL sel=sel_registerName("isExpanded");
    return [c respondsToSelector:sel] && ((BOOL(*)(id,SEL))objc_msgSend)(c,sel);
}
void CCWatchTheme(UIView *view,BOOL showing);
void CCCheckTheme(void);
void CCThemeBeginPresentation(void);
void CCInvalidateThemeFiles(void);
