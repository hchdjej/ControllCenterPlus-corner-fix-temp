#import "ModuleGIFRuntime.h"
#import "ModuleGlow.h"
#import "CCPMContinuity.h"
#import "Surface55.h"
#import "VideoPresentation.h"
#import "GroupAppearance.h"
#import "VideoBackdrop.h"
#import "Runtime.h"
#import "Split.h"
#import "ModuleIDs.h"
#import "StackOptions.h"
#import "StackPlacement.h"
#import <stdatomic.h>
#import <notify.h>
#import <mach-o/dyld.h>

extern void MSHookMessageEx(Class,SEL,IMP,IMP *);
@interface ControllCenterPlusSnapshot : NSObject
@property(atomic,copy) NSDictionary *current;
@end
@implementation ControllCenterPlusSnapshot
@end
static ControllCenterPlusSnapshot *state;
static NSUInteger installedHooks;
NSDictionary *CCActive(void) { return state.current; }

static BOOL hasArgument(Method m,unsigned index,const char *types) {
    char t[128]={0};
    method_getArgumentType(m,index,t,sizeof(t));
    return t[0] && strchr(types,t[0])!=NULL;
}
// Some runtimes include the decimal argument offset in their type
// string. Accept that suffix only, never a prefix match on a structure.
static BOOL exactArgumentType(const char *type,const char *encoding) {
    size_t n=strlen(encoding);
    if (strncmp(type,encoding,n)) return NO;
    const char *s=type+n;
    while (*s>='0' && *s<='9') ++s;
    return *s==0;
}
BOOL CCHook(const char *cls,BOOL meta,const char *name,char returns,IMP replacement,IMP *original) {
    if (*original) return YES;
    Class target=objc_lookUpClass(cls);
    if (!target) return NO;
    if (meta) target=object_getClass(target);
    SEL s=sel_registerName(name);
    Method m=class_getInstanceMethod(target,s);
    if (!m) return NO;
    unsigned expected=2;
    for (const char *p=name;*p;p++) expected+=*p==':';
    if (method_getNumberOfArguments(m)!=expected) return NO;
    // Reject incompatible layouts before casting a private method implementation.
    if (s==@selector(setFrame:)) {
        char frame[128]={0};
        method_getArgumentType(m,2,frame,sizeof(frame));
        if (strcmp(frame,@encode(CGRect))) return NO;
    }
    if ((!strcmp(name,"setPresentationProgress:") || !strcmp(name,"_setPresentationProgress:")) &&
        !hasArgument(m,2,@encode(CGFloat))) return NO;
    if (!strcmp(name,"beginPresentationWithLocation:translation:velocity:") ||
        !strcmp(name,"updatePresentationWithLocation:translation:velocity:") ||
        !strcmp(name,"cancelPresentationWithLocation:translation:velocity:")) {
        for (unsigned i=2;i<5;i++) {
            char point[96]={0};
            method_getArgumentType(m,i,point,sizeof(point));
            if (!exactArgumentType(point,@encode(CGPoint))) return NO;
        }
    } else if (!strcmp(name,"_beginPresentationAnimated:interactive:") ||
        !strcmp(name,"_beginDismissalAnimated:interactive:")) {
        if (!hasArgument(m,2,"Bc") || !hasArgument(m,3,"Bc")) return NO;
    } else if (!strcmp(name,"_endPresentationWithUUID:success:")) {
        if (!hasArgument(m,2,"@") || !hasArgument(m,3,"Bc")) return NO;
    } else if (!strcmp(name,"_endPresentationWithUUID:")) {
        if (!hasArgument(m,2,"@")) return NO;
    } else if (!strcmp(name,"_updatePresentationForTransitionState:withCompletionHander:") ||
               !strcmp(name,"_updatePresentationForTransitionState:withCompletionHandler:")) {
        char block[16]={0};
        method_getArgumentType(m,3,block,sizeof(block));
        if (!hasArgument(m,2,"@") || (!exactArgumentType(block,"@?") && !exactArgumentType(block,"@"))) return NO;
    } else if (!strcmp(name,"buttonTapped:forEvent:") ||
        !strcmp(name,"regenerateRectsWithOrderedIdentifiers:orderedSizes:") ||
        !strcmp(name,"contentModuleContainerViewController:willOpenExpandedModule:") ||
        !strcmp(name,"contentModuleContainerViewController:didCloseExpandedModule:")) {
        if (!hasArgument(m,2,"@") || !hasArgument(m,3,"@")) return NO;
    } else if (!strcmp(name,"layoutRectForIdentifier:") || !strcmp(name,"frameForSubview:")) {
        if (!hasArgument(m,2,"@")) return NO;
    } else if (!strcmp(name,"moduleSettingsForModuleIdentifier:prototypeSize:")) {
        char pair[128]={0};
        method_getArgumentType(m,3,pair,sizeof(pair));
        if (!CCIsGridEncoding(pair) || !hasArgument(m,2,"@")) return NO;
    } else if (!strcmp(name,"moduleLayoutSizeForContentModuleContext:forOrientation:")) {
        if (!hasArgument(m,2,"@") || !hasArgument(m,3,"qQ")) return NO;
    } else if (!strcmp(name,"_sizesForModuleIdentifiers:moduleInstanceByIdentifier:interfaceOrientation:")) {
        if (!hasArgument(m,2,"@") || !hasArgument(m,3,"@") || !hasArgument(m,4,"qQ")) return NO;
    } else if (!strcmp(name,"moduleLayoutSizeForOrientation:") || !strcmp(name,"layoutSizeForInterfaceOrientation:")) {
        if (!hasArgument(m,2,"qQ")) return NO;
    } else if (!strcmp(name,"descriptionForPackageNamed:inBundle:")) {
        if (!hasArgument(m,2,"@") || !hasArgument(m,3,"@")) return NO;
    } else if (!strcmp(name,"setStateName:") || !strcmp(name,"setSubtitle:") || !strcmp(name,"objectForInfoDictionaryKey:") || !strcmp(name,"buttonTapped:")) {
        if (!hasArgument(m,2,"@")) return NO;
    } else if (!strcmp(name,"viewDidAppear:") || !strcmp(name,"viewWillAppear:") ||
               !strcmp(name,"viewWillDisappear:") || !strcmp(name,"viewDidDisappear:")) {
        if (!hasArgument(m,2,"Bc")) return NO;
    }
    char type[128]={0}; method_getReturnType(m,type,sizeof(type));
    if (type[0]!=returns) return NO;
    if (returns=='{') {
        if (!strcmp(name,"glyphCenter")) {
            if (strcmp(type,@encode(CGPoint))) return NO;
        } else if (!strcmp(name,"frameForSubview:")) {
            if (strcmp(type,@encode(CGRect))) return NO;
        } else if (!strcmp(name,"layoutRectForIdentifier:")) {
            if (!CCPGridRectEncoding(type)) return NO;
        } else if (!CCIsGridEncoding(type)) return NO;
    }
    MSHookMessageEx(target,s,replacement,original);
    if (*original) installedHooks++;
    return *original!=NULL;
}
void CCVisit(UIView *root,int depth,void (^visit)(UIView *)) {
    if (!root || depth<0) return;
    visit(root);
    if (depth) for (UIView *v in root.subviews) CCVisit(v,depth-1,visit);
}
BOOL CCInside(UIView *view,NSString *component) {
    for (UIView *v=view;v;v=v.superview) if (CCNamed(v,component)) return YES;
    return NO;
}
UIViewController *CCController(UIView *view,NSString *component) {
    UIResponder *r=view;
    for (int i=0;r && i<50;i++,r=r.nextResponder)
        if ([r isKindOfClass:UIViewController.class] && CCNamed(r,component)) return (UIViewController *)r;
    return nil;
}
id CCField(id obj,NSString *key) {
    if (!obj) return nil;
    @try { return [obj valueForKey:key]; }
    @catch (NSException *exception) { return nil; }
}
static __weak UIViewController *overlay;
static BOOL layoutNeedsRefresh=YES;
static int changeToken=-1;
static CFTimeInterval lastRead;
static void applyPreferences(NSDictionary *p);
static BOOL fallbackPending;
static uint64_t preferenceRevision;
// A missed change notification is checked immediately. The periodic
// out-of-band fallback never synchronizes cfprefsd on a pull's main thread.
static BOOL needsPreferenceRead(void) {
    // notify_check consults notifyd's change counter. Keep a bounded
    // fallback for out-of-band edits that did not send our notification.
    int pending=1;
    if (changeToken<0 || notify_check(changeToken,&pending)!=NOTIFY_STATUS_OK) return YES;
    if (pending) return YES;
    if (!fallbackPending && CACurrentMediaTime()-lastRead>15.0) {
        fallbackPending=YES;
        uint64_t revision=preferenceRevision;
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY,0),^{
            NSDictionary *snapshot=CCRead();
            dispatch_async(dispatch_get_main_queue(),^{
                fallbackPending=NO;
                if (revision==preferenceRevision) applyPreferences(snapshot);
            });
        });
    }
    return NO;
}
static void refresh(void);
static void applyPendingLayout(void) {
    if (!layoutNeedsRefresh) return;
    // Keep the request for the next presentation if the module collection
    // is not ready. This includes changes made while disabling ControllCenter Plus.
    layoutNeedsRefresh=NO;
    if (!CCRebuildLayout()) layoutNeedsRefresh=YES;
}
// Some versions deliver the first progress from inside viewWillAppear:.
// Retain the latest native sample only for this owner and this call.
static __weak UIViewController *openingOwner;
static CGFloat openingProgress;
// Register only while a live Control Center uses glow. Handle interrupted
// window/background exits even when the video module is disabled.
// Some OS versions start the dismiss pan long before willDisappear.
// Observe only existing overlay recognizers. Never install a gesture,
// claim touches or change a scroll view's delegate.
static NSHashTable<UIPanGestureRecognizer *> *glowPans;
static __weak UIPanGestureRecognizer *glowDrag,*gridDismiss,*headerDismiss;
static __weak UIView *panRoot,*panGrid;
static uint64_t panGeneration;
@interface CCPGlowWindowEvents : NSObject
@end
@implementation CCPGlowWindowEvents
+ (void)edge:(UIPanGestureRecognizer *)pan {
    UIView *view=panRoot;
    UIViewController *owner=overlay;
    if (!view.window || owner.viewIfLoaded!=view || !CCPGlowWatching()) return;
    CGFloat h=view.bounds.size.height;
    if (!(h>0)) return;
    CGPoint d=[pan translationInView:view];
    if (pan.state==UIGestureRecognizerStateBegan) {
        if (glowDrag && glowDrag!=pan) return;
        CGPoint v=CGPointEqualToPoint(d,CGPointZero)?[pan velocityInView:view]:d;
        CGFloat y=[pan locationInView:view].y-d.y;
        // The native dismissal pans can also start in the header or
        // collection. Other gestures retain the original edge restriction.
        BOOL known=pan==gridDismiss || pan==headerDismiss;
        if ((!known && y<CGRectGetMaxY(view.bounds)-MIN(100.,.16*h)) ||
            v.y>=0 || fabs(v.x)>fabs(v.y)) return;
        glowDrag=pan;
        ++panGeneration;
    }
    if (pan!=glowDrag) return;
    if (pan.state==UIGestureRecognizerStateBegan || pan.state==UIGestureRecognizerStateChanged) {
        CCPGlowEdgeMotion122(owner,d.y,h);
        return;
    }
    glowDrag=nil;
    BOOL commit=CCVEndDismiss(pan.state==UIGestureRecognizerStateEnded,d.y,[pan velocityInView:view].y,h);
    CCPGlowEdge(owner,commit?0:1,!commit);
    if (!commit) return;
    // A fast flick may be rejected by UIKit without a coordinator. A
    // confirmed dismissal or another drag invalidates this single check.
    uint64_t stamp=panGeneration;
    __weak UIViewController *weakOwner=owner;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,450*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
        UIViewController *current=weakOwner;
        if (stamp==panGeneration && current && current==overlay && panRoot.window)
            CCPGlowRecoverEdge(current);
    });
}
+ (void)event:(NSNotification *)note {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(),^{ [self event:note]; });
        return;
    }
    if ([note.name isEqual:NSProcessInfoThermalStateDidChangeNotification] ||
        [note.name isEqual:UIAccessibilityReduceMotionStatusDidChangeNotification]) {
        BOOL hot=NSProcessInfo.processInfo.thermalState>=NSProcessInfoThermalStateSerious;
        CCPGlowThermal(hot || UIAccessibilityIsReduceMotionEnabled());
        if (hot) CCPGlowDropCaches();
        return;
    }
    if ([note.name isEqual:UIApplicationDidReceiveMemoryWarningNotification]) {
        CCPGlowDropCaches();return;
    }
    if ([note.name isEqual:UIScreenCapturedDidChangeNotification]) {
        UIScreen *screen=overlay.viewIfLoaded.window.screen;
        if (screen && note.object==screen) CCPGlowCapture(screen.isCaptured);
        return;
    }
    BOOL lost=[note.name isEqual:UIWindowDidBecomeHiddenNotification];
    if (lost || [note.name isEqual:UIWindowDidBecomeVisibleNotification]) {
        UIWindow *w=note.object;
        if ([w isKindOfClass:UIWindow.class] && w.hidden==lost) CCPGlowVisibility(w,lost);
    } else {
        CCPGlowVisibility(nil,[note.name isEqual:UIApplicationDidEnterBackgroundNotification]);
    }
}
@end
UIPanGestureRecognizer *CCPSystemDismissPan116(UIViewController *owner,BOOL header) {
    const char *field=header?"_headerPocketViewDismissalPanGesture":"_collectionViewDismissalPanGesture";
    if (!owner) return nil;
    Ivar iv=class_getInstanceVariable(object_getClass(owner),field);
    const char *encoding=iv?ivar_getTypeEncoding(iv):NULL;
    if (!encoding || *encoding!='@') return nil;
    id value=object_getIvar(owner,iv);
    return [value isKindOfClass:UIPanGestureRecognizer.class]?value:nil;
}
static void observePan(UIPanGestureRecognizer *g) {
    if (!g || [glowPans containsObject:g]) return;
    [g addTarget:CCPGlowWindowEvents.class action:@selector(edge:)];
    [glowPans addObject:g];
}
static void watchEdges(UIView *view) {
    UIView *grid=view?CCPVisibleModuleCollection():nil;
    if (panRoot==view && panGrid==grid && glowPans.count && view) return;
    ++panGeneration;
    for (UIPanGestureRecognizer *pan in glowPans)
        [pan removeTarget:CCPGlowWindowEvents.class action:@selector(edge:)];
    glowPans=nil;glowDrag=nil;gridDismiss=headerDismiss=nil;panRoot=view;panGrid=grid;
    if (!view.window) return;
    glowPans=[NSHashTable weakObjectsHashTable];
    gridDismiss=CCPSystemDismissPan116(overlay,NO);
    headerDismiss=CCPSystemDismissPan116(overlay,YES);
    observePan(gridDismiss);observePan(headerDismiss);
    for (UIView *v=[grid isDescendantOfView:view]?grid:view;v;v=v.superview) {
        for (UIGestureRecognizer *g in v.gestureRecognizers) {
            if (![g isKindOfClass:UIPanGestureRecognizer.class]) continue;
            if ([v isKindOfClass:UIScrollView.class] && g==[(UIScrollView *)v panGestureRecognizer]) continue;
            observePan((UIPanGestureRecognizer *)g);
        }
    }
}
void CCPGlowObserveWindows(BOOL active) {
    watchEdges(active?overlay.viewIfLoaded:nil);
    static BOOL listening;
    if (active==listening) return;
    listening=active;
    NSNotificationCenter *center=NSNotificationCenter.defaultCenter;
    if (!active) { [center removeObserver:CCPGlowWindowEvents.class]; return; }
    CCPGlowThermal(NSProcessInfo.processInfo.thermalState>=NSProcessInfoThermalStateSerious ||
                   UIAccessibilityIsReduceMotionEnabled());
    for (NSString *name in @[UIApplicationDidReceiveMemoryWarningNotification,NSProcessInfoThermalStateDidChangeNotification,
                              UIAccessibilityReduceMotionStatusDidChangeNotification,UIScreenCapturedDidChangeNotification,
                              UIWindowDidBecomeHiddenNotification,UIWindowDidBecomeVisibleNotification,
                              UIApplicationDidEnterBackgroundNotification,UIApplicationDidBecomeActiveNotification])
        [center addObserver:CCPGlowWindowEvents.class selector:@selector(event:) name:name object:nil];
}
// An older interactive completion cannot replace a newer presentation.
static uint64_t glowTicket;
static void watchGlowCancellation(UIViewController *owner,BOOL opening) {
    uint64_t ticket=++glowTicket;
    if (!CCPGlowWatching()) return;
    id<UIViewControllerTransitionCoordinator> coordinator=owner.transitionCoordinator;
    if (!coordinator) return;
    __weak UIViewController *weakOwner=owner;
    if (!opening && coordinator.isInteractive) {
        // An interactive drag can end halfway and stop sending samples.
        // Cancellation is the only event that should reveal the grid again.
        [coordinator notifyWhenInteractionChangesUsingBlock:^(id<UIViewControllerTransitionCoordinatorContext> context){
            UIViewController *strongOwner=weakOwner;
            if (!strongOwner || strongOwner!=overlay || ticket!=glowTicket) return;
            if (context.isCancelled) { ++glowTicket;CCPGlowDriverAppeared(strongOwner,YES);CCPGlowPresent(strongOwner); }
            else CCPGlowClosing(strongOwner);
        }];
    }
    [coordinator animateAlongsideTransition:nil completion:^(id<UIViewControllerTransitionCoordinatorContext> context){
        UIViewController *strongOwner=weakOwner;
        if (!strongOwner || strongOwner!=overlay || ticket!=glowTicket || !context.isCancelled) return;
        if (opening) {CCPGlowForgetDriver(strongOwner);CCPGlowDismiss();}
        else {CCPGlowDriverAppeared(strongOwner,YES);CCPGlowPresent(strongOwner);}
    }];
}
// Share the actual Control Center view, never the SpringBoard window.
// A module may first load after viewDidAppear. Only answer while presented.
static __weak UIView *musicHost95;
static uint64_t musicTicket95;
static BOOL musicHeld95,musicOpening96;
static double musicPeak98;
static void musicShown96(UIView *host) {
    [NSNotificationCenter.defaultCenter postNotificationName:CCPMHostShown object:host
        userInfo:musicOpening96?@{@"opening97":@YES}:nil];
}
void CCPMusicProgress95(UIViewController *owner,double progress) {
    if (!NSThread.isMainThread || owner!=overlay) return;
    UIView *host=musicHost95;
    if (!host || host!=owner.viewIfLoaded) return;
    // An increasing pull starts near zero. The close thresholds only
    // make sense once the overlay has actually been presented.
    if (musicOpening96 || !isfinite(progress) || progress<0 || progress>1) return;
    // Some hosts finish viewDidAppear before their first increasing progress
    // samples. Wait for measured downward movement or a real willDismiss.
    if (progress>musicPeak98) musicPeak98=progress;
    if (!musicHeld95 && musicPeak98<.999 && musicPeak98-progress<.01) return;
    BOOL held=CCPMHoldCorner95(musicHeld95,progress);
    if (held==musicHeld95) return;
    musicHeld95=held;
    if (held) [NSNotificationCenter.defaultCenter postNotificationName:CCPMHostClosing95 object:host];
    else musicShown96(host);
}
static void musicPresented95(UIViewController *controller,BOOL opening) {
    ++musicTicket95;
    musicOpening96=opening;
    musicPeak98=0;
    musicHeld95=NO;
    musicHost95=controller.viewIfLoaded;
    if (musicHost95) musicShown96(musicHost95);
}
static void musicClosing95(UIViewController *controller) {
    uint64_t ticket=++musicTicket95;
    musicHost95=nil;
    [NSNotificationCenter.defaultCenter postNotificationName:CCPMHostClosing95 object:controller.viewIfLoaded];
    id<UIViewControllerTransitionCoordinator> transition=controller.transitionCoordinator;
    if (!transition) return;
    __weak UIViewController *weakOwner=controller;
    [transition animateAlongsideTransition:nil completion:^(id<UIViewControllerTransitionCoordinatorContext> context){
        UIViewController *owner=weakOwner;
        if (context.isCancelled && owner && owner==overlay && ticket==musicTicket95 &&
            owner.viewIfLoaded.window) musicPresented95(owner,NO);
    }];
}
static void (*willPresentOriginal)(UIViewController *,SEL,BOOL);
static void willPresent(UIViewController *controller,SEL cmd,BOOL animated) {
    overlay=controller;
    CCPGlowPrepareDriver(controller);
    // Avoid synchronous preferences I/O on repeated, unchanged pulls.
    if (needsPreferenceRead()) refresh();
    CCPGIFPanel(controller.viewIfLoaded,YES);
    musicPresented95(controller,YES);
    openingOwner=controller;openingProgress=NAN;
    @try {willPresentOriginal(controller,cmd,animated);}
    @finally {openingOwner=nil;}
    CGFloat early=openingProgress;
    CCVOverlayEvent(controller,CCVOpening,animated);
    if (isfinite(early) && early>0) CCVProgressChanged(controller,early);
    CCWatchTheme(controller.viewIfLoaded,YES);
    // Consume a pending change before the presentation animation when the
    // system created its controller only on this first pull.
    CCPResumeStackRegistration();
    // A bundle may have built its cached sizes before its classes were hookable.
    // Recompute once after installation, not on every presentation.
    applyPendingLayout();
    if (CCPStackIsOn(CCActive())) CCPGroupWillPresent();
    CCPGlowOpening(controller,animated && !UIAccessibilityIsReduceMotionEnabled(),early);
    watchGlowCancellation(controller,YES);
    if (animated) CCPStartSeams();
}
static void (*didPresentOriginal)(UIViewController *,SEL,BOOL);
static void didPresent(UIViewController *controller,SEL cmd,BOOL animated) {
    CCPStopSeams();
    didPresentOriginal(controller,cmd,animated);
    CCPGIFPanel(controller.viewIfLoaded,YES);
    overlay=controller;
    applyPendingLayout();
    CCWatchTheme(controller.viewIfLoaded,YES);
    CCUpdateSliders(controller.viewIfLoaded);
    CCPSplitSetPresented(YES);
    if (CCPStackIsOn(CCActive())) CCPGroupPresented();
    CCVOverlayEvent(controller,CCVPresented,animated);
    musicPresented95(controller,NO);
    ++glowTicket;CCPGlowDriverAppeared(controller,NO);CCPGlowPresent(controller);
}
static void (*willDismissOriginal)(UIViewController *,SEL,BOOL);
static void willDismiss(UIViewController *controller,SEL cmd,BOOL animated) {
    if (controller==overlay) {
        musicClosing95(controller);
        CCPResetPowerSync();
        if (animated) CCPStartSeams();
        CCPGlowWillClose111(controller);
        watchGlowCancellation(controller,NO);
        CCVOverlayEvent(controller,CCVClosing,animated);
    }
    willDismissOriginal(controller,cmd,animated);
}
static void (*didDismissOriginal)(UIViewController *,SEL,BOOL);
static void didDismiss(UIViewController *controller,SEL cmd,BOOL animated) {
    if (controller==overlay) {
        CCPResetPowerSync();
        ++musicTicket95;
        musicHost95=nil;
        CCPGIFPanel(nil,NO);
        CCWatchTheme(nil,NO);
        CCVOverlayEvent(controller,CCVHidden,animated);
        [NSNotificationCenter.defaultCenter postNotificationName:CCPMHostGone object:controller.viewIfLoaded];
        ++glowTicket;CCPGlowForgetDriver(controller);CCPGlowDismiss();
    }
    didDismissOriginal(controller,cmd,animated);
    if (controller==overlay) {
        CCPStopSeams();
        CCPSplitSetPresented(NO);
    }
}
// Optional, signature-checked transition updates. UIKit appearance
// callbacks continue to work on versions without either selector.
static void (*panelLayoutOriginal)(UIViewController *,SEL);
static void panelLayout(UIViewController *owner,SEL cmd) {
    panelLayoutOriginal(owner,cmd);
    CCPGlowFirstLayout(owner);
    CCVOverlayLayout(owner);
}
static void (*presentationProgressOriginal)(UIViewController *,SEL,CGFloat);
static void presentationProgress(UIViewController *owner,SEL cmd,CGFloat value) {
    presentationProgressOriginal(owner,cmd,value);
    if (owner==openingOwner) {openingProgress=value;return;}
    CCPMusicProgress95(owner,value);
    CCPGlowProgress(owner,value);
    CCVProgressChanged(owner,value);
}
static void install(void) {
    NSUInteger before=installedHooks;
    BOOL splitReady=CCPUseSplit(CCActive());
    CCInstallLayout();
    const char *presentation=objc_lookUpClass("CCUIModularControlCenterOverlayViewController") ?
        "CCUIModularControlCenterOverlayViewController" : "CCUIModularControlCenterViewController";
    CCPGlowInstallDriver(presentation);
    HOOK(presentation,"viewWillAppear:",'v',willPresent);
    HOOK(presentation,"viewDidAppear:",'v',didPresent);
    if (installedHooks!=before) layoutNeedsRefresh=YES;
    HOOK(presentation,"viewDidLayoutSubviews",'v',panelLayout);
    HOOK(presentation,"viewWillDisappear:",'v',willDismiss);
    HOOK(presentation,"viewDidDisappear:",'v',didDismiss);
    if (!HOOK(presentation,"setPresentationProgress:",'v',presentationProgress))
        HOOK(presentation,"_setPresentationProgress:",'v',presentationProgress);
    if (!splitReady && CCPUseSplit(CCActive()) && NSThread.isMainThread && overlay.viewIfLoaded.window) {
        applyPendingLayout();
        CCPSplitRefresh();
    }
    CCInstallStyling();
    CCPInstallPowerSync();
    before=installedHooks;
    CCInstallSliders();
    BOOL foundSliders=installedHooks!=before;
    CCInstallThemes();
    if (foundSliders && NSThread.isMainThread && CCActive() && overlay.viewIfLoaded.window)
        CCUpdateSliders(overlay.viewIfLoaded);
}
// Classify changed keys once. A mixed edit or a master switch always
// uses the complete path, including the normal restoration on disable.
typedef enum { EditNone, EditModuleGIF, EditVideo, EditGlow, EditStack, EditCells, EditMusic, EditFull } CCEdit;
static CCEdit classifyEdit(CCEdit prior,NSString *key) {
    CCEdit kind=EditFull;
    if ([key hasPrefix:@"ccbModuleGIF"]) kind=EditModuleGIF;
    else if ([key hasPrefix:@"ccbMusic"]) kind=EditMusic;
    else if ([key hasPrefix:@"ccbVideo"]) kind=EditVideo;
    else if ([key hasPrefix:@"ccbGlow"]) kind=EditGlow;
    else if ([key hasPrefix:@"ccbStack"]) kind=EditStack;
    else if ([key hasPrefix:@"ccbConnectivitySize"] || [key isEqual:CCPSplitOrder]) kind=EditCells;
    return prior==EditNone || prior==kind ? kind : EditFull;
}
static CCEdit changedOptions(NSDictionary *old,NSDictionary *next) {
    if (old==next) return EditNone;
    if (!old || !next) return EditFull;
    CCEdit edit=EditNone;
    for (NSString *key in old) {
        if ([old[key] isEqual:next[key]]) continue;
        edit=classifyEdit(edit,key);
        if (edit==EditFull) return edit;
    }
    for (NSString *key in next) {
        if (old[key]) continue;
        edit=classifyEdit(edit,key);
        if (edit==EditFull) return edit;
    }
    return edit;
}
static void refresh(void) { applyPreferences(CCRead()); }
static void applyPreferences(NSDictionary *p) {
    preferenceRevision++;
    lastRead=CACurrentMediaTime();
    NSDictionary *next=CCFlag(p,CCMaster)?p:nil;
    NSDictionary *previous=state.current;
    CCEdit edit=changedOptions(previous,next);
    if (edit==EditNone) return;
    if (edit==EditModuleGIF) { state.current=next; CCPGIFPreferences();return; }
    if (edit==EditMusic) {
        state.current=next;
        if (CCLayoutOptionsChanged(previous,next)) {
            layoutNeedsRefresh=YES;
            applyPendingLayout();
        }
        return;
    }
    BOOL video=edit==EditVideo;
    if (!video) CCPPrepareSplit(previous,next);
    state.current=next;
    if (CCFlag(previous,@"ccbHideModuleBackground") && !CCFlag(next,@"ccbHideModuleBackground"))
        CCPRestoreModuleBackgrounds();
    if (edit==EditFull) CCPGIFPreferences();
    if (!video) {
        CCPGlowPreferences();
        if (CCFlag(previous,@"ccbGlowEnabled") &&
            (!CCFlag(next,@"ccbGlowEnabled") ||
             [previous[@"ccbGlowStyle"] integerValue]!=[next[@"ccbGlowStyle"] integerValue])) CCPGlowDropCaches();
    }
    if (edit==EditGlow) return;
    if (!next) CCPResetPowerSync();
    CCVConfigure(next);
    if (video) return; // CCVConfigure handles only the affected video sinks.
    CCPUpdateStackRegistration(previous,next);
    // The membership change schedules the single rebuild for a stack edit.
    if (edit==EditStack) return;
    CCPGroupInvalidate();
    CCReloadThemes(previous,next);
    BOOL resize=CCLayoutOptionsChanged(previous,next);
    if (resize) layoutNeedsRefresh=YES;
    applyPendingLayout();
    BOOL wasSplit=CCPUseSplit(previous),split=CCPUseSplit(next);
    if (wasSplit || split) CCPSplitRefresh();
    if (!resize && edit==EditCells && wasSplit && split) return;
    UIView *root=overlay.viewIfLoaded;
    if (!root) { CCUpdateSliders(nil); return; }
    CCRefreshPanelSliders(root,YES);
    if (root.window) dispatch_async(dispatch_get_main_queue(),^{
        if (root.window && root==overlay.viewIfLoaded) [root layoutIfNeeded];
    });
}

// Control Center loads some frameworks and module bundles on demand. Defer
// Objective-C work until the loader returns and merge bursts into one pass.
static atomic_bool scheduled;
static void imageLoaded(const struct mach_header *header,intptr_t slide) {
    if (atomic_exchange_explicit(&scheduled,true,memory_order_relaxed)) return;
    dispatch_async(dispatch_get_main_queue(),^{
        atomic_store_explicit(&scheduled,false,memory_order_relaxed);
        install();
    });
}
__attribute__((constructor)) static void start(void) {
    @autoreleasepool {
        state=[ControllCenterPlusSnapshot new];
        if (notify_register_check(CCReload,&changeToken)==NOTIFY_STATUS_OK) {
            int initial=0;
            (void)notify_check(changeToken,&initial);
        } else changeToken=-1;
        NSDictionary *p=CCRead();
        lastRead=CACurrentMediaTime();
        state.current=CCFlag(p,CCMaster)?p:nil;
        [NSNotificationCenter.defaultCenter addObserverForName:CCPMHostQuery95 object:nil queue:nil
            usingBlock:^(NSNotification *note) {
                if (!NSThread.isMainThread) return;
                UIView *host=musicHost95;
                if (!musicHeld95 && host.window && [note.object isKindOfClass:UIView.class] &&
                    [(UIView *)note.object isDescendantOfView:host])
                    musicShown96(host);
            }];
        CCPGIFStart();
        CCVConfigure(state.current);
        install();
        CCPStartStackRegistration(p);
        _dyld_register_func_for_add_image(imageLoaded);
        int token;
        // Register even with the master switch off. A single trailing
        // reread covers a batched write or a delayed preferences sync.
        __block NSUInteger change=0;
        notify_register_dispatch(CCReload,&token,dispatch_get_main_queue(),^(int t){
            NSUInteger serial=++change;
            // A switch notification always wins over the presentation
            // cache. Consume its counter before reading the new snapshot.
            int pending=0;
            if (changeToken>=0) (void)notify_check(changeToken,&pending);
            refresh();
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,90*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
                if (serial==change) refresh();
            });
        });
    }
}
