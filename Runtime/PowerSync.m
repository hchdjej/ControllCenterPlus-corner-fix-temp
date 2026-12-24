#import "Runtime.h"
#import "PowerSync.h"
#import "VideoTintView.h"
#import <notify.h>
#import <dlfcn.h>

// Only the Low Power tile may request recovery. An asynchronous OFF is
// idempotent if a slow native OFF completes between our check and delivery.
@protocol CCPModeService
+ (id)sharedInstance;
- (void)setPowerMode:(long long)mode fromSource:(NSString *)source
      withCompletion:(void (^)(BOOL success, NSError *error))completion;
@end

static __weak UIViewController *owner;
static uint64_t revision;
static BOOL synchronizing,forwarding,toggleOwner;
static int modeToken=-1;
static BOOL notifyOn;

// The process value can lag behind the system notification. Only accept
// explicit ON values. A missing/uninitialised token must not force OFF.
// No notifyd I/O from drawing or video delivery.
BOOL CCPPowerDisplayOn(void) {
    return NSProcessInfo.processInfo.lowPowerModeEnabled || notifyOn;
}
static BOOL readPower(void) {
    uint64_t value=0;
    notifyOn=modeToken>=0 && notify_get_state(modeToken,&value)==NOTIFY_STATUS_OK &&
        (value==1 || value==255);
    return CCPPowerDisplayOn();
}
static BOOL isPowerToggle(UIViewController *vc) {
    Class battery=objc_lookUpClass("CCUILowPowerModule");
    if (!battery || ![vc respondsToSelector:sel_registerName("module")]) return NO;
    return [CCField(vc,@"module") isKindOfClass:battery];
}
static UIControl *nativeButton(UIViewController *vc) {
    Class cls=objc_lookUpClass("CCUIButtonModuleView");
    UIView *root=vc.viewIfLoaded;
    if (!cls || !root) return nil;
    id button=[vc respondsToSelector:sel_registerName("buttonView")]?CCField(vc,@"buttonView"):nil;
    if ([button isKindOfClass:cls] && [button isKindOfClass:UIControl.class] &&
        (button==root || [button isDescendantOfView:root])) return button;
    if ([root isKindOfClass:cls] && [root isKindOfClass:UIControl.class]) return (UIControl *)root;
    // Some menu wrappers have no public buttonView getter. Accept one
    // unambiguous direct child, never a menu action or another module.
    UIControl *only=nil;
    for (UIView *child in root.subviews) {
        if (![child isKindOfClass:cls] || ![child isKindOfClass:UIControl.class]) continue;
        if (only) return nil;
        only=(UIControl *)child;
    }
    return only;
}
// Only use an inherited UI setter. A module-specific setSelected: could
// be a command. Do not call it, poke private fields or post fake events.
static BOOL canReflect(UIViewController *vc) {
    Class base=objc_lookUpClass("CCUIMenuModuleViewController");
    if (!base || ![vc isKindOfClass:base])
        base=objc_lookUpClass("CCUIButtonModuleViewController");
    if (!base || ![vc isKindOfClass:base]) return NO;
    Method setter=class_getInstanceMethod(base,@selector(setSelected:));
    Method getter=class_getInstanceMethod(base,@selector(isSelected));
    if (!getter || !setter || method_getNumberOfArguments(setter)!=3 ||
        method_getNumberOfArguments(getter)!=2 ||
        class_getInstanceMethod(vc.class,@selector(setSelected:))!=setter ||
        class_getInstanceMethod(vc.class,@selector(isSelected))!=getter) return NO;
    char a[16]={0},b[16]={0},c[16]={0};
    method_getArgumentType(setter,2,a,sizeof(a));
    method_getReturnType(setter,b,sizeof(b));
    method_getReturnType(getter,c,sizeof(c));
    return (a[0]==@encode(BOOL)[0]||a[0]=='c') && b[0]=='v' && (c[0]==@encode(BOOL)[0]||c[0]=='c');
}
static void reflectPower(UIViewController *vc) {
    if (!vc || synchronizing || !CCActive() || !vc.viewIfLoaded.window ||
        vc.viewIfLoaded.window.hidden) return;
    synchronizing=YES;
    @try {
        UIControl *button=nativeButton(vc);
        BOOL system=CCPPowerDisplayOn();
        BOOL safe=canReflect(vc);
        BOOL selected=safe && ((BOOL(*)(id,SEL))objc_msgSend)(vc,@selector(isSelected));
        CCPPowerRepair repair=CCPPowerCompare(YES,YES,system,safe,selected,button.selected);
        if (repair.controller)
            ((void(*)(id,SEL,BOOL))objc_msgSend)(vc,@selector(setSelected:),system);
        if (button && (repair.button || repair.controller) && button.selected!=system)
            button.selected=system;
    } @catch (NSException *exception) {
        // A customized controller may not support the stock UI contract.
    } @finally { synchronizing=NO; }
}

// Keep the original ABI for each entry point. A UIEvent belongs to the
// current delivery only. A pending press remembers the sender, never the event.
typedef enum { CCPLegacyTap, CCPEventTap, CCPToggleTap } CCPTapRoute;
static void (*powerTapOriginal)(UIViewController *,SEL,id);
static void (*powerEventOriginal)(UIViewController *,SEL,id,id);
static void (*toggleEventOriginal)(UIViewController *,SEL,id,id);
static CCPPowerSequence sequence;
static __weak id lastSender;
static BOOL hadSender;
static SEL lastAction;
static CCPTapRoute lastRoute;
static double deadline;

static void cancelRequest(void) {
    ++revision;sequence=(CCPPowerSequence){0};
    lastSender=nil;hadSender=NO;lastAction=NULL;deadline=0;
}
void CCPResetPowerSync(void) {
    cancelRequest();owner=nil;toggleOwner=NO;notifyOn=NO;
}
static BOOL attached(UIViewController *vc) {
    UIView *view=vc.viewIfLoaded;
    return view.window && !view.window.hidden && !view.hidden;
}
static BOOL currentControl(UIViewController *vc,id sender) {
    if (!attached(vc) || (hadSender && !sender)) return NO;
    UIView *root=vc.viewIfLoaded;
    if (![sender isKindOfClass:UIView.class]) return YES;
    UIView *button=sender;
    for (UIView *view=button;view;view=view.superview) {
        if (view.hidden) return NO;
        if (view==root) return YES;
    }
    return NO;
}
static void powerObserved(void);
static void armCheck(uint64_t ticket,unsigned step);

// No loop and no extra toggle. Only the third scheduled read (~500 ms)
// can send one explicit OFF, and only while the same tap still wants OFF.
// If the service is missing or has another ABI, leave the native result alone.
static void recoverOff(uint64_t ticket) {
    UIViewController *vc=owner;
    if (!sequence.pending || sequence.requested || sequence.desired ||
        !CCActive() || !currentControl(vc,lastSender)) return;
    @try {
        Class<CCPModeService> cls=objc_lookUpClass("_PMLowPowerMode");
        if (!cls) {
            // Only on a failed native OFF. No launch-time framework dependency.
            static BOOL tried;
            if (tried) return;
            tried=YES;
            dlopen("/System/Library/PrivateFrameworks/LowPowerMode.framework/LowPowerMode",
                   RTLD_LAZY|RTLD_LOCAL);
            cls=objc_lookUpClass("_PMLowPowerMode");
            if (!cls) return;
        }
        Method factory=class_getClassMethod(cls,@selector(sharedInstance));
        if (!factory || method_getNumberOfArguments(factory)!=2) return;
        char type[16]={0};
        method_getReturnType(factory,type,sizeof(type));
        if (type[0]!='@') return;
        id<CCPModeService> service=[cls sharedInstance];
        if (!service) return;
        Method set=class_getInstanceMethod(object_getClass(service),
            @selector(setPowerMode:fromSource:withCompletion:));
        // Both supported iOS architectures are LP64. Inspect the full
        // encoding so an ordinary object or an extra parameter never passes
        // as a completion block. Some runtimes split @? into two arguments.
        const char *abi=set?method_getTypeEncoding(set):NULL;
        if (!abi || (strcmp(abi,"v40@0:8q16@24@?32") &&
                     strcmp(abi,"v40@0:8Q16@24@?32"))) return;
        if (ticket!=revision || vc!=owner || CACurrentMediaTime()>=deadline ||
            sequence.desired || !CCActive() || !currentControl(vc,lastSender) ||
            (toggleOwner && !isPowerToggle(vc)) || !readPower()) return;
        [service setPowerMode:0 fromSource:@"ControlCenter" withCompletion:^(BOOL ok,NSError *error){
            // Success is not a readback. The bounded checks remain armed.
            if (!ok || error) return;
            dispatch_async(dispatch_get_main_queue(),^{
                if (ticket==revision && sequence.pending) powerObserved();
            });
        }];
    } @catch (NSException *exception) {
        // Optional service. Never retry or raise through the system UI.
    }
}
static void checkDue(uint64_t ticket,unsigned step) {
    if (ticket!=revision || !sequence.pending) return;
    powerObserved();
    if (ticket!=revision || !sequence.pending) return;
    if (step==2) recoverOff(ticket);
    if (ticket!=revision || !sequence.pending) return;
    if (step<4) armCheck(ticket,step+1);
    else { cancelRequest();reflectPower(owner); }
}
static void armCheck(uint64_t ticket,unsigned step) {
    static const unsigned delayMS[]={60,140,300,500,820};
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)delayMS[step]*NSEC_PER_MSEC),
                   dispatch_get_main_queue(),^{checkDue(ticket,step);});
}
static void forwardNative(UIViewController *vc,SEL cmd,id sender,id event,CCPTapRoute route) {
    switch (route) {
        case CCPEventTap: powerEventOriginal(vc,cmd,sender,event);break;
        case CCPToggleTap: toggleEventOriginal(vc,cmd,sender,event);break;
        case CCPLegacyTap: powerTapOriginal(vc,cmd,sender);break;
    }
}
static void issuePower(UIViewController *vc,SEL cmd,id sender,id event,CCPTapRoute route) {
    uint64_t ticket=++revision;
    deadline=CACurrentMediaTime()+2.;
    reflectPower(vc);
    if (ticket!=revision || owner!=vc) return;
    // Some controllers chain both selectors for one physical press.
    forwarding=YES;
    @try { forwardNative(vc,cmd,sender,event,route); }
    @finally { forwarding=NO; }
    if (ticket!=revision || owner!=vc) return;
    // Consume a single post-action sample. If the acknowledgement was
    // transient or absent, this request must still have a bounded check.
    powerObserved();
    if (ticket==revision && sequence.pending) armCheck(ticket,0);
}
static void powerObserved(void) {
    UIViewController *vc=owner;
    if (!CCActive() || !attached(vc) || (toggleOwner && !isPowerToggle(vc)) ||
        (sequence.pending && !currentControl(vc,lastSender))) {
        CCPResetPowerSync();return;
    }
    if (sequence.pending && CACurrentMediaTime()>=deadline) cancelRequest();
    BOOL actual=readPower();
    CCPPowerDecision d=CCPPowerAdvance(&sequence,actual,false);
    if (d==CCPPowerWait) return;
    if (d==CCPPowerIssue) {
        id sender=lastSender;
        issuePower(vc,lastAction,sender,nil,lastRoute);
        return;
    }
    cancelRequest();
    reflectPower(vc);
    CCVRefreshPowerTint();
}
static void (*powerAppearOriginal)(UIViewController *,SEL,BOOL);
static void powerAppear(UIViewController *vc,SEL cmd,BOOL animated) {
    powerAppearOriginal(vc,cmd,animated);
    if (!NSThread.isMainThread) return;
    if (owner!=vc) { cancelRequest();owner=vc;toggleOwner=NO; }
    powerObserved();
}
static void (*powerDisappearOriginal)(UIViewController *,SEL,BOOL);
static void powerDisappear(UIViewController *vc,SEL cmd,BOOL animated) {
    if (NSThread.isMainThread && owner==vc) CCPResetPowerSync();
    powerDisappearOriginal(vc,cmd,animated);
}
static void receiveTap(UIViewController *vc,SEL cmd,id sender,id event,CCPTapRoute route) {
    if (!NSThread.isMainThread || forwarding || synchronizing ||
        (route==CCPToggleTap && !isPowerToggle(vc))) {
        forwardNative(vc,cmd,sender,event,route);return;
    }
    if (!CCActive() || !attached(vc)) {
        CCPResetPowerSync();forwardNative(vc,cmd,sender,event,route);return;
    }
    if (owner!=vc || (sequence.pending &&
        (CACurrentMediaTime()>=deadline || !currentControl(vc,lastSender)))) {
        cancelRequest();owner=vc;
    }
    toggleOwner=route==CCPToggleTap;
    lastSender=sender;hadSender=sender!=nil;lastAction=cmd;lastRoute=route;
    BOOL actual=readPower();
    CCPPowerDecision d=CCPPowerAdvance(&sequence,actual,true);
    if (d==CCPPowerIssue) issuePower(vc,cmd,sender,event,route);
    else if (d==CCPPowerIdle) { cancelRequest();reflectPower(vc);CCVRefreshPowerTint(); }
}
static void powerTap(UIViewController *vc,SEL cmd,id sender) {
    receiveTap(vc,cmd,sender,nil,CCPLegacyTap);
}
static void powerEvent(UIViewController *vc,SEL cmd,id sender,id event) {
    receiveTap(vc,cmd,sender,event,CCPEventTap);
}
static void toggleEvent(UIViewController *vc,SEL cmd,id sender,id event) {
    receiveTap(vc,cmd,sender,event,CCPToggleTap);
}
static void installPowerHooks(void) {
    const char *cls="CCUILowPowerModuleViewController";
    if (objc_lookUpClass(cls)) {
        HOOK(cls,"buttonTapped:forEvent:",'v',powerEvent);
        HOOK(cls,"buttonTapped:",'v',powerTap);
        if (powerEventOriginal || powerTapOriginal) {
            HOOK(cls,"viewDidAppear:",'v',powerAppear);
            HOOK(cls,"viewDidDisappear:",'v',powerDisappear);
        }
    }
    if (objc_lookUpClass("CCUILowPowerModule"))
        HOOK("CCUIToggleViewController","buttonTapped:forEvent:",'v',toggleEvent);
}
void CCPInstallPowerSync(void) {
    if (![NSBundle.mainBundle.bundleIdentifier isEqual:@"com.apple.springboard"]) return;
    installPowerHooks();
    if (!powerTapOriginal && !powerEventOriginal && !toggleEventOriginal) return;
    static dispatch_once_t once;
    dispatch_once(&once,^{
        int token;
        if (notify_register_dispatch("com.apple.system.lowpowermode",&token,
            dispatch_get_main_queue(),^(int t){ powerObserved(); })==NOTIFY_STATUS_OK)
            modeToken=token;
        [NSNotificationCenter.defaultCenter addObserverForName:NSProcessInfoPowerStateDidChangeNotification
            object:nil queue:nil usingBlock:^(NSNotification *note){
                dispatch_async(dispatch_get_main_queue(),^{ powerObserved(); });
            }];
    });
}
