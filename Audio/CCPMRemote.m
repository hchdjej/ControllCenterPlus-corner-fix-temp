// MediaRemoteUI bridge. On iOS 16 the reader requests this only during
// mixer gaps, using a reversible analysis-specific switch if available.
// Private selectors change between builds, so all calls are optional and ABI-checked.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>
extern void MSHookMessageEx(Class, SEL, IMP, IMP *);
#import <os/lock.h>
#import <stdatomic.h>
#import "FMLevelBus.h"
#import "FMEnergy.h"
#import "CCPMMeasured.h"
#import "FMSignalReport.h"
#import "CCPMDemandRetry119.h"

typedef id FMFFTInit(id __attribute__((ns_consumed)), SEL, const float *,
                     NSInteger, float, id) __attribute__((ns_returns_retained));
static FMFFTInit *originalInit;
typedef id FMFFTInitDouble(id __attribute__((ns_consumed)), SEL, const float *,
                           NSInteger, double, id) __attribute__((ns_returns_retained));
static FMFFTInitDouble *originalInitDouble;
static void (*originalAmplitudes)(id, SEL, id);
static void (*originalViewAmplitudes)(id, SEL, id);
static FMLevelBus bus;
static CCPMMeasured meter;
static CCPMWaveRow dataRow,viewRow; // protected by lock and cleared on stop
static os_unfair_lock lock = OS_UNFAIR_LOCK_INIT;
static atomic_bool wantsData, savePower;
static CCPMPace80 offerClock; // protected by lock, like meter
static dispatch_source_t refreshTimer, publishSource;
static FMProfile pending;
static double pendingAt;
static bool demandEvents;

static double FMClock(void) {
    return (double)clock_gettime_nsec_np(CLOCK_UPTIME_RAW) / 1e9;
}

// One coalesced slot. Do not perform synchronous notifyd calls under the
// envelope lock or queue unbounded work when the consumer is slow.
static void FMSendLatest(void) {
    static uint64_t sent;
    if (!atomic_load_explicit(&wantsData, memory_order_relaxed)) return;
    os_unfair_lock_lock(&lock);
    FMProfile next = pending;
    double timestamp = pendingAt;
    os_unfair_lock_unlock(&lock);
    if (!next.metadata || sent==next.metadata || FMClock()-timestamp>=.15) return;
    // The main queue owns the demand bus. Never close or replace its tokens
    // on this publisher queue, even when the two callbacks overlap.
    static FMLevelBus output;
    static CCPMWriterHealth writer;
    uint64_t now=FMNowMS();
    if (!output.valid) {
        if (now<writer.due) return;
        if (!FMOpenBus(&output,false)) { writer.due=now+1000;return; }
    }
    bool ok=FMPublish(&output,next.words,next.metadata);
    CCPMRetryWriter(&output,false,&writer,now,ok);
    if (ok) sent=next.metadata;
}

static void FMForward(const float *magnitudes, size_t count, double rate, CCPMWaveRow *row) {
    if (!atomic_load_explicit(&wantsData, memory_order_relaxed)) return;
    if (!os_unfair_lock_trylock(&lock)) return;
    if (!atomic_load_explicit(&wantsData, memory_order_relaxed)) {
        os_unfair_lock_unlock(&lock);
        return;
    }
    double now = FMClock();
    uint64_t ms=(uint64_t)(now*1000.0+.5);
    bool paced=atomic_load_explicit(&savePower,memory_order_relaxed);
    bool ready=false;
    if (CCPMDue80(&offerClock,ms,paced)) {
        uint64_t sequence=FMFrameID(ms);
        ready=row ? CCPMMeasureRow(&meter,row,magnitudes,count,false,now,sequence,&pending)
                  : CCPMMeasure(&meter,magnitudes,count,rate,true,false,now,sequence,&pending);
        if (ready) {
            pendingAt=now;
            // Muted or rejected FFTs must never reserve a live interval.
            if (meter.live==now) CCPMCommit80(&offerClock,ms,paced);
        }
    }
    os_unfair_lock_unlock(&lock);
    if (ready) dispatch_source_merge_data(publishSource, 1);
}

static id __attribute__((ns_returns_retained))
FMInitWithFFT(id __attribute__((ns_consumed)) obj, SEL sel, const float *samples,
              NSInteger count, float sampleRate, id settings) {
    if (samples && count >= 2) FMForward(samples, (size_t)count, sampleRate, NULL);
    return originalInit(obj, sel, samples, count, sampleRate, settings);
}

static id __attribute__((ns_returns_retained))
FMInitWithFFTDouble(id __attribute__((ns_consumed)) obj, SEL sel, const float *samples,
                    NSInteger count, double sampleRate, id settings) {
    if (samples && count>=2) FMForward(samples,(size_t)count,sampleRate,NULL);
    return originalInitDouble(obj,sel,samples,count,sampleRate,settings);
}

// Accept only numeric amplitude arrays delivered by a waveform setter.
// Never sample a UI bar's appearance or synthesize frequencies from artwork.
static void FMReadAmplitudes(id values, CCPMWaveRow *row) {
    if (!atomic_load_explicit(&wantsData, memory_order_relaxed)) return;
    if (![values respondsToSelector:@selector(count)] || ![values respondsToSelector:@selector(objectAtIndex:)]) return;
    if (!os_unfair_lock_trylock(&lock)) return;
    double lastFFT = meter.env.lastFFT, lastUpdate = meter.live;
    CCPMPace80 clockSnapshot=offerClock;
    os_unfair_lock_unlock(&lock);
    double now = FMClock();
    if ((lastFFT && now - lastFFT <= .12) || FMFrameTooSoon(lastUpdate, now) ||
        !CCPMDue80(&clockSnapshot,(uint64_t)(now*1000.0+.5),atomic_load_explicit(&savePower,memory_order_relaxed))) return;
    @try {
        float magnitudes[FMFFTSize];
        NSUInteger valid = 0, n = MIN((NSUInteger)[values count], (NSUInteger)FMFFTSize);
        for (NSUInteger i = 0; i < n; ++i) {
            id value = [values objectAtIndex:i];
            if (![value respondsToSelector:@selector(doubleValue)]) continue;
            double v = [value doubleValue];
            if (isfinite(v)) magnitudes[valid++] = fabsf((float)v);
        }
        if (valid >= 2) FMForward(magnitudes, valid, 0, row);
    } @catch (__unused NSException *exception) {
        // Some system versions supply a transient collection. Drop this frame.
    }
}

static void FMSetAmplitudes(id obj, SEL sel, id values) {
    originalAmplitudes(obj,sel,values);
    FMReadAmplitudes(values,&dataRow);
}
static void FMSetViewAmplitudes(id obj, SEL sel, id values) {
    originalViewAmplitudes(obj,sel,values);
    FMReadAmplitudes(values,&viewRow);
}
static BOOL FMReturns(Method method, unsigned argc, char result) {
    if (!method || method_getNumberOfArguments(method) != argc) return NO;
    char type[32] = {0};
    method_getReturnType(method, type, sizeof(type));
    return type[0] == result;
}

static BOOL FMArgument(Method method, unsigned index, const char *types) {
    char type[48] = {0};
    method_getArgumentType(method, index, type, sizeof(type));
    const char *p = type + strspn(type, "rnNoORV");
    if (!strcmp(types, "^f")) return !strcmp(p, "^f") || !strcmp(p, "^rf");
    return *p && strchr(types, *p) != NULL;
}

static void FMInstallHooks(void) {
    if ((originalInit || originalInitDouble) && originalAmplitudes && originalViewAmplitudes) return;
    SEL setter=NSSelectorFromString(@"setAmplitudes:");
    if (!originalViewAmplitudes) {
        Class view=NSClassFromString(@"MRUWaveformView");
        Method candidate=view?class_getInstanceMethod(view,setter):NULL;
        if (FMReturns(candidate,3,'v') && FMArgument(candidate,2,"@"))
            MSHookMessageEx(view,setter,(IMP)FMSetViewAmplitudes,(IMP *)&originalViewAmplitudes);
    }
    Class cls = NSClassFromString(@"MRUWaveformData");
    if (!cls) return;
    SEL init = NSSelectorFromString(@"initWithFFTSamples:count:sampleRate:settings:");
    Method m = class_getInstanceMethod(cls, init);
    if (!originalInit && !originalInitDouble && FMReturns(m,6,'@') &&
        FMArgument(m,2,"^f") && FMArgument(m,3,"qQ") && FMArgument(m,5,"@")) {
        if (FMArgument(m,4,"f"))
            MSHookMessageEx(cls,init,(IMP)FMInitWithFFT,(IMP *)&originalInit);
        else if (FMArgument(m,4,"d"))
            MSHookMessageEx(cls,init,(IMP)FMInitWithFFTDouble,(IMP *)&originalInitDouble);
    }
    m = class_getInstanceMethod(cls, setter);
    if (!originalAmplitudes && FMReturns(m, 3, 'v') && FMArgument(m, 2, "@"))
        MSHookMessageEx(cls, setter, (IMP)FMSetAmplitudes, (IMP *)&originalAmplitudes);
}

static id FMGet(id obj, NSString *name) {
    if (!obj) return nil;
    SEL sel = NSSelectorFromString(name);
    Method method = class_getInstanceMethod(object_getClass(obj), sel);
    if (!FMReturns(method, 2, '@')) return nil;
    @try {
        return ((id (*)(id, SEL))objc_msgSend)(obj, sel);
    } @catch (__unused NSException *error) { return nil; }
}

static id FMSharedObject(Class cls) {
    if (!cls) return nil;
    for (NSString *name in @[@"sharedInstance", @"sharedController", @"sharedAnalyzer",
                             @"defaultController", @"defaultAnalyzer", @"controller", @"analyzer"]) {
        id value = FMGet(cls, name);
        if ([value isKindOfClass:cls]) return value;
    }
    return nil;
}

static id FMFindObject(id obj, NSString *name, Class required) {
    if (!obj || !required) return nil;
    id value = FMGet(obj, name);
    if (![value isKindOfClass:required]) {
        @try {
            value = [obj valueForKey:[@"_" stringByAppendingString:name]];
        } @catch (__unused NSException *error) { return nil; }
    }
    return [value isKindOfClass:required] ? value : nil;
}

// Keep the references local to one discovery pass. A previous controller
// may outlive its window after a Control Center transition.
typedef struct {
    Class waveform, equalizer, controller, analyzer;
    id foundController, foundAnalyzer;
    NSUInteger remaining;
} FMViewSearch;

static BOOL FMSearchComplete(const FMViewSearch *search) {
    return !search->remaining || ((!search->controller || search->foundController) &&
                                  (!search->analyzer || search->foundAnalyzer));
}

static void FMFindInView(UIView *view, NSUInteger depth, FMViewSearch *search) {
    // Runtime 0x4928 and 0x7760 bound the amount of work on the main queue.
    if (!view || depth > 12 || FMSearchComplete(search)) return;
    --search->remaining;
    const char *name = class_getName(object_getClass(view));
    if ((search->waveform && [view isKindOfClass:search->waveform]) ||
        (search->equalizer && [view isKindOfClass:search->equalizer]) ||
        (name && (strstr(name, "Waveform") || strstr(name, "Equalizer") || strstr(name, "MRUNowPlayingView")))) {
        if (!search->foundController)
            search->foundController = FMFindObject(view, @"waveformController", search->controller);
        if (!search->foundAnalyzer)
            search->foundAnalyzer = FMFindObject(view, @"audioAnalyzer", search->analyzer)
                ?: FMFindObject(view, @"analyzer", search->analyzer);
    }
    if (depth == 12 || FMSearchComplete(search)) return;
    for (UIView *child in view.subviews) {
        FMFindInView(child, depth + 1, search);
        if (FMSearchComplete(search)) break;
    }
}

// Main queue only. If an existing analyzer is demonstrably inactive, make
// at most one reversible change at a time. Never suppress system stops.
static __weak id activatedObject;
static SEL changedGetter, changedSetter, changedStop;

static BOOL FMReadSwitch(id object, SEL getter, BOOL *value) {
    Method method = class_getInstanceMethod(object_getClass(object), getter);
    if (!FMReturns(method, 2, 'B') && !FMReturns(method, 2, 'c')) return NO;
    *value = ((BOOL (*)(id, SEL))objc_msgSend)(object, getter);
    return YES;
}

static SEL FMReadProperty(id object, NSString *property, BOOL *value) {
    SEL getter = NSSelectorFromString([@"is" stringByAppendingString:property]);
    if (FMReadSwitch(object, getter, value)) return getter;
    getter = NSSelectorFromString([property isEqualToString:@"AnalyzingAudio"] ? @"analyzingAudio" : property.lowercaseString);
    return FMReadSwitch(object, getter, value) ? getter : NULL;
}

static BOOL FMSuspended(id obj) {
    BOOL suspended = NO;
    return obj && FMReadProperty(obj, @"Suspended", &suspended) && suspended;
}

static void FMRestoreSwitch(void) {
    id obj = activatedObject;
    activatedObject = nil;
    if (!obj) return;
    @try {
        BOOL enabled = NO;
        if (!FMReadSwitch(obj, changedGetter, &enabled) || !enabled) return;
        if (changedStop) {
            Method stop = class_getInstanceMethod(object_getClass(obj), changedStop);
            if (FMReturns(stop, 2, 'v')) ((void (*)(id, SEL))objc_msgSend)(obj, changedStop);
        } else {
            Method setter = class_getInstanceMethod(object_getClass(obj), changedSetter);
            if (FMReturns(setter, 3, 'v') && FMArgument(setter, 2, "Bc"))
                ((void (*)(id, SEL, BOOL))objc_msgSend)(obj, changedSetter, NO);
        }
    } @catch (__unused NSException *error) { /* System may already have torn down this view. */ }
}

// Only ever touch a reversible analyzer switch. Generic activation and
// running state can belong to transport, routing or system presentation.
static BOOL FMRequestAnalysis(id obj) {
    if (!obj) return NO;
    Class cls=object_getClass(obj);
    BOOL enabled=NO;
    SEL getter=FMReadProperty(obj,@"Analyzing",&enabled);
    SEL setter=NSSelectorFromString(@"setAnalyzing:");
    if (!getter) {
        getter=FMReadProperty(obj,@"AnalyzingAudio",&enabled);
        setter=NSSelectorFromString(@"setAnalyzingAudio:");
        if (getter && ![obj respondsToSelector:setter])setter=NSSelectorFromString(@"setIsAnalyzingAudio:");
    }
    if (!getter) return NO;
    if (enabled) return YES;
    Method method=class_getInstanceMethod(cls,setter);
    if (FMReturns(method,3,'v') && FMArgument(method,2,"Bc")) {
        changedGetter=getter;
        changedSetter=setter;
        changedStop=NULL;
        activatedObject=obj;
        ((void (*)(id,SEL,BOOL))objc_msgSend)(obj,setter,YES);
        return YES;
    }
    for (NSArray<NSString *> *pair in @[@[@"startAnalyzing", @"stopAnalyzing"],
                                         @[@"beginAnalyzing", @"endAnalyzing"],
                                         @[@"startAnalysis", @"stopAnalysis"],
                                         @[@"beginAnalysis", @"endAnalysis"]]) {
        SEL start=NSSelectorFromString(pair[0]),stop=NSSelectorFromString(pair[1]);
        if (!FMReturns(class_getInstanceMethod(cls,start),2,'v') ||
            !FMReturns(class_getInstanceMethod(cls,stop),2,'v')) continue;
        changedGetter=getter;
        changedSetter=NULL;
        changedStop=stop;
        activatedObject=obj;
        ((void (*)(id,SEL))objc_msgSend)(obj,start);
        return YES;
    }
    return NO;
}

// A Control Center module can be the only visible Now Playing client.
// If the native process has no existing analyzer to use, attach one owned
// waveform controller. Toggle only this instance's display visibility.
// Its real callbacks pass through the same measurement and silence checks.
static id privateWave;
static uint64_t privateStarted,nextPrivate;
static bool checkedOwnAnalysis;
static unsigned privateFailures;
static void FMClosePrivateWave(void) {
    id owner=privateWave;privateWave=nil;privateStarted=0;checkedOwnAnalysis=false;
    if (owner && activatedObject==owner) FMRestoreSwitch();
    if (!owner) return;
    @try {
        SEL sel=NSSelectorFromString(@"setVisible:");
        ((void(*)(id,SEL,BOOL))objc_msgSend)(owner,sel,NO);
    } @catch (__unused NSException *e) {}
}
static void FMOpenPrivateWave(Class cls,uint64_t now) {
    if (!cls || privateWave || now<nextPrivate || ![cls isSubclassOfClass:NSObject.class]) return;
    SEL sel=NSSelectorFromString(@"setVisible:");
    Method m=class_getInstanceMethod(cls,sel);
    if (!FMReturns(m,3,'v') || !FMArgument(m,2,"Bc")) return;
    nextPrivate=now+(3000ull<<MIN(privateFailures,3u));
    if(privateFailures<3)++privateFailures;
    @try {
        id instance=[[cls alloc] init];
        if (!instance || ![instance isKindOfClass:cls]) return;
        privateWave=instance;privateStarted=now;
        ((void(*)(id,SEL,BOOL))objc_msgSend)(instance,sel,YES);
    } @catch (__unused NSException *e) { FMClosePrivateWave(); }
}
static void FMRefreshAnalyzer(void) {
    static CCPMDiscovery watch;
    static uint64_t nextInstall,startedAnalysis;
    static __weak id triedAnalysis;
    static uint64_t appearedRunning;
    static bool sawCapture;
    if (!bus.valid && !FMOpenBus(&bus, false)) {
        atomic_store_explicit(&wantsData,false,memory_order_relaxed);
        FMClosePrivateWave();FMRestoreSwitch();return;
    }
    uint64_t ms = FMNowMS();
    bool requested = CCPMProducerRequest(&bus,false,ms,NULL,NULL);
    static bool wasCaptured;
    // Some secondary UI scenes do not report the capture transition.
    // Use the visible panel's expiring hint without changing the wire
    // format, starting a session, or adding another wakeup.
    static int hintToken=-1;
    uint64_t hint=0;
    if (requested && FMEnsureStatus(&hintToken,FMCaptureHint78) &&
        notify_get_state(hintToken,&hint)!=NOTIFY_STATUS_OK) {
        notify_cancel(hintToken);hintToken=-1;hint=0;
    }
    bool captured=requested && (FMWithin(ms,hint,1600) || UIScreen.mainScreen.isCaptured);
    bool limited = requested && (captured || FMCheckAudioPower(ms, !wasCaptured && atomic_load_explicit(&wantsData, memory_order_relaxed),
                                                  atomic_load_explicit(&savePower, memory_order_relaxed)));
    wasCaptured=captured;
    atomic_store_explicit(&savePower, limited, memory_order_relaxed);
    bool before = atomic_exchange_explicit(&wantsData, requested, memory_order_relaxed);
    if (before != requested && demandEvents) {
        if (requested) {
            dispatch_source_set_timer(refreshTimer, dispatch_time(DISPATCH_TIME_NOW, 400 * NSEC_PER_MSEC),
                                      350 * NSEC_PER_MSEC, 30 * NSEC_PER_MSEC);
        } else {
            dispatch_source_set_timer(refreshTimer, DISPATCH_TIME_FOREVER, DISPATCH_TIME_FOREVER, 0);
        }
    }
    if (!requested) {
        if (before) {
            os_unfair_lock_lock(&lock);
            pending.metadata = 0;
            memset(&meter, 0, sizeof(meter));
            offerClock=(CCPMPace80){0};
            memset(&dataRow,0,sizeof(dataRow));memset(&viewRow,0,sizeof(viewRow));
            os_unfair_lock_unlock(&lock);
        }
        watch = (CCPMDiscovery){0};
        nextInstall=startedAnalysis=appearedRunning=0;triedAnalysis=nil;sawCapture=false;
        FMClosePrivateWave();nextPrivate=privateFailures=0;
        FMRestoreSwitch();
        return;
    }
    FMAcknowledge(false, ms);
    if (ms>=nextInstall) { FMInstallHooks(); nextInstall=ms+1500; }
    if (!originalAmplitudes && !originalViewAmplitudes && !originalInit && !originalInitDouble) return;
    BOOL legacy=NSProcessInfo.processInfo.operatingSystemVersion.majorVersion==16;
    os_unfair_lock_lock(&lock);
    double accepted = meter.live;
    os_unfair_lock_unlock(&lock);
    uint64_t stamp = (uint64_t)(accepted * 1000. + .5);
    // iOS can replace the waveform owner during recording or a route
    // switch. Stop only our own request. A retired owner must not block
    // discovery of a different analyzer for the entire visible session.
    BOOL transition=captured!=sawCapture;sawCapture=captured;
    if (transition && !privateWave && !FMWithin(ms,stamp,800)) {
        nextPrivate=ms;privateFailures=0;appearedRunning=0;
    }
    if (FMWithin(ms,stamp,800)) appearedRunning=0;
    if (privateWave) {
        if (stamp>=privateStarted && ms>=stamp && ms-stamp<=800) privateFailures=0;
        if (!CCPMAnalyzerExpired(privateStarted,stamp,ms)) {
            if (!checkedOwnAnalysis && !activatedObject && ms>=privateStarted+380 &&
                !FMWithin(ms,stamp,380)) {
                checkedOwnAnalysis=true;
                @try {
                    if (!FMSuspended(privateWave)) FMRequestAnalysis(privateWave);
                } @catch (__unused NSException *error) { FMRestoreSwitch(); }
            }
            return;
        }
        FMClosePrivateWave();
        nextPrivate=MAX(nextPrivate,ms+1000);
    }
    if (startedAnalysis) {
        if (activatedObject && !CCPMAnalyzerExpired(startedAnalysis,stamp,ms)) return;
        if (activatedObject) FMRestoreSwitch();
        startedAnalysis=0;
        watch=(CCPMDiscovery){0};
    }
    if (activatedObject) return;
    if (!CCPMDiscoveryDue78(&watch,ms,stamp,transition,captured)) return;
    @try {
        Class controller = NSClassFromString(@"MRUWaveformController");
        Class analyzer = NSClassFromString(@"MRUAudioAnalyzer");
        if (!controller && !analyzer) return;
        FMViewSearch search = {
            .waveform = NSClassFromString(@"MRUWaveformView"),
            .equalizer = NSClassFromString(@"MRUEqualizerView"),
            .controller = controller, .analyzer = analyzer, .remaining = legacy?192:640,
        };
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class]) continue;
            for (UIWindow *window in ((UIWindowScene *)scene).windows) {
                if (!window.hidden && window.alpha > .001) FMFindInView(window, 0, &search);
                if (FMSearchComplete(&search)) break;
            }
            if (FMSearchComplete(&search)) break;
        }
        id ctrl = search.foundController ?: FMSharedObject(controller);
        id worker = FMFindObject(ctrl, @"audioAnalyzer", analyzer) ?: FMFindObject(ctrl, @"analyzer", analyzer)
            ?: search.foundAnalyzer ?: FMSharedObject(analyzer);
        // View discovery may have triggered a synchronous waveform callback.
        os_unfair_lock_lock(&lock);
        bool fresh = meter.live != accepted;
        os_unfair_lock_unlock(&lock);
        if (fresh || FMSuspended(worker) || FMSuspended(ctrl) || activatedObject) return;
        BOOL tried=(worker && worker==triedAnalysis) || (ctrl && ctrl==triedAnalysis);
        // A previously tried object may survive a route change forever.
        // Never switch it on a second time. Give an already-running owner
        // time to deliver real samples before testing our own controller.
        BOOL running=!tried && FMRequestAnalysis(worker);
        if (!tried && !running && ctrl) running=FMRequestAnalysis(ctrl);
        if (activatedObject) {
            triedAnalysis=activatedObject;startedAnalysis=ms;appearedRunning=0;
            return;
        }
        if (CCPMAllowOwnWave(&appearedRunning,ms,stamp,running))
            FMOpenPrivateWave(controller,ms);
    } @catch (__unused NSException *error) {
        if (activatedObject) { triedAnalysis=activatedObject;startedAnalysis=ms; FMRestoreSwitch(); }
    }
}

__attribute__((constructor)) static void FMRuntimeStart(void) {
    @autoreleasepool {
        if (NSProcessInfo.processInfo.operatingSystemVersion.majorVersion < 16) return;
        if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.MediaRemoteUI"]) return;
        FMOpenBus(&bus, false); // Retry transient registration failures on demand.
        dispatch_async(dispatch_get_main_queue(), ^{
            dispatch_queue_t main = dispatch_get_main_queue();
            dispatch_queue_t queue = dispatch_queue_create("com.saoqiang.controllcenter.album.profile", DISPATCH_QUEUE_SERIAL);
            publishSource = dispatch_source_create(DISPATCH_SOURCE_TYPE_DATA_OR, 0, 0, queue);
            if (!publishSource) { FMCloseBus(&bus); return; }
            dispatch_source_set_event_handler(publishSource, ^{ FMSendLatest(); });
            dispatch_resume(publishSource);
            refreshTimer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, main);
            if (!refreshTimer) { dispatch_source_cancel(publishSource); FMCloseBus(&bus); return; }
            static int wakeToken;
            notify_register_dispatch(CCPMWakeName(false), &wakeToken, main, ^(__unused int t) {
                // The authoritative demand state is still checked. A stale
                // wakeup after closing must never enable measurement.
                FMRefreshAnalyzer();
            });
            static int token;
            static CCPMDemandRetry119 retry;
            bool (^observe)(void)=^bool{
                if (!CCPMDemandAttempt119(&retry,FMNowMS(),
                        atomic_load_explicit(&wantsData,memory_order_relaxed))) return false;
                return notify_register_dispatch(FMDemandName(false), &token, main,
                           ^(__unused int t){ FMRefreshAnalyzer(); })==NOTIFY_STATUS_OK;
            };
            demandEvents=observe();
            // A watchdog is required only while active, unless events are unavailable.
            if (!demandEvents)
                dispatch_source_set_timer(refreshTimer, DISPATCH_TIME_NOW, 350 * NSEC_PER_MSEC, 30 * NSEC_PER_MSEC);
            dispatch_source_set_event_handler(refreshTimer, ^{
                if (!demandEvents && bus.valid && observe()) {
                    demandEvents=true;
                    dispatch_source_set_timer(refreshTimer,DISPATCH_TIME_FOREVER,DISPATCH_TIME_FOREVER,0);
                }
                // Re-read after subscribing. A concurrent opening re-arms
                // the active watchdog through the normal transition.
                FMRefreshAnalyzer();
            });
            dispatch_resume(refreshTimer);
            FMRefreshAnalyzer();
        });
    }
}
