#import "CCPMContinuity79.h"
#import "CCPMContinuity80.h"
#import "CCPMLocalWave.h"
#import "CCPMLiveSpectrum78.h"
#import <UIKit/UIKit.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <dlfcn.h>

// Read only the native waveform object's numeric measurements. Never use
// equalizer animation geometry, an AV session, a microphone or another PID.
static Method CCWaveMethod(id obj,SEL sel,unsigned argc,const char *result) {
    Method m=obj?class_getInstanceMethod(object_getClass(obj),sel):NULL;
    if (!m || method_getNumberOfArguments(m)!=argc) return NULL;
    char type[32]={0};
    method_getReturnType(m,type,sizeof(type));
    return *type && strchr(result,*type)?m:NULL;
}
static id CCWaveGet(id obj,NSString *key) {
    SEL sel=NSSelectorFromString(key);
    if (!CCWaveMethod(obj,sel,2,"@")) return nil;
    return ((id(*)(id,SEL))objc_msgSend)(obj,sel);
}
static BOOL CCWaveSet(id obj,SEL sel,BOOL value) {
    Method m=sel?CCWaveMethod(obj,sel,3,"v"):NULL;
    if (!m) return NO;
    char arg[16]={0};method_getArgumentType(m,2,arg,sizeof(arg));
    if (arg[0]!='B' && arg[0]!='c')return NO;
    ((void(*)(id,SEL,BOOL))objc_msgSend)(obj,sel,value);
    return YES;
}
static BOOL CCWaveKnownFalse(id obj,NSString *key) {
    SEL sel=NSSelectorFromString(key);
    return CCWaveMethod(obj,sel,2,"Bc") && !((BOOL(*)(id,SEL))objc_msgSend)(obj,sel);
}
static id CCWaveData(id obj,Class data) {
    if (!obj || !data) return nil;
    id x=CCWaveGet(obj,@"waveformData");
    if (![x isKindOfClass:data] && ![x isKindOfClass:NSArray.class]) x=CCWaveGet(obj,@"waveform");
    if ([x isKindOfClass:data] || [x isKindOfClass:NSArray.class]) return x;
    // Some versions expose the array on the owner rather than a data object.
    return CCWaveGet(obj,@"amplitudes");
}
static id CCWaveFind(UIView *view,Class target,unsigned depth,unsigned *budget) {
    if (!*budget || !view || depth>14) return nil;
    --*budget;
    if (view.hidden || view.alpha<=.01) return nil;
    if ([view isKindOfClass:target]) return view;
    for (UIView *v in view.subviews) {
        if (!*budget) break;
        id match=CCWaveFind(v,target,depth+1,budget);
        if (match) return match;
    }
    return nil;
}

@implementation CCPMLocalWave {
    CCPMLocalProfile _profile,_analysis,_callback;
    CCPMFFTWatch79 _fftWatch;
    CCPMDelivery80 _feedRate;
    CCPMPace80 _poll80;
    Class<CCPMLiveBands78> _feed;
    uint64_t _lastCallback,_nextFeed;
    SEL _undoAnalysis;
    BOOL _triedAnalysis;
    __weak id _analysisOwner;
    uint64_t _lastProbeEvent;
    Class _dataClass;
    __weak UIView *_borrowed;
    id _owned;
    SEL _switch;
    uint64_t _nextLookup,_opened,_nextStart,_probeSince;
    unsigned _failures;
}
- (void)closeController {
    id own=_owned;
    SEL sel=_switch;
    SEL undo=_undoAnalysis;_undoAnalysis=NULL;_triedAnalysis=NO;
    _owned=nil;_switch=NULL;
    if (own) {
        _analysisOwner=nil;
        memset(&_profile,0,sizeof(_profile));
        memset(&_analysis,0,sizeof(_analysis));
    }
    @try { if (own && undo) CCWaveSet(own,undo,NO); }
    @catch (__unused NSException *error) {}
    @try { if (own && sel) CCWaveSet(own,sel,NO); }
    @catch (__unused NSException *error) {}
}
- (void)stop {
    [self closeController];
    [_feed closeSpectrum78];_feed=Nil;_lastCallback=_nextFeed=0;
    memset(&_callback,0,sizeof(_callback));
    _fftWatch=(CCPMFFTWatch79){0};_feedRate=(CCPMDelivery80){0};
    _poll80=(CCPMPace80){0};
    _borrowed=nil;
    _lastProbeEvent=_opened=_nextStart=_nextLookup=_probeSince=0;_failures=0;
    memset(&_profile,0,sizeof(_profile));
}
- (void)dealloc { [self stop]; }
- (BOOL)isNativeFrame:(const CCPMLocalProfile *)p { return p==&_callback; }
- (BOOL)available {return _dataClass && (_owned || _borrowed);}
- (void)discover:(uint64_t)now {
    if (_nextLookup && now<_nextLookup) return;
    _nextLookup=now+2500;
    static dispatch_once_t once;
    dispatch_once(&once,^{
        if (!NSClassFromString(@"MRUWaveformData"))
            dlopen("/System/Library/PrivateFrameworks/MediaControls.framework/MediaControls",RTLD_LAZY|RTLD_LOCAL);
    });
    _dataClass=NSClassFromString(@"MRUWaveformData");
    if (!_dataClass)return;
    Class view=NSClassFromString(@"MRUWaveformView");
    if (!view) return;
    unsigned remaining=192;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            UIView *match=CCWaveFind(window,view,0,&remaining);
            if (match) {
                if (_borrowed!=match) {
                    _borrowed=match;_probeSince=0;
                    memset(&_profile,0,sizeof(_profile));
                }
                return;
            }
            if (!remaining) return;
        }
    }
}
- (void)startController:(uint64_t)now {
    // This private controller follows Now Playing. Change visibility only
    // on the new instance we own, never on system UI or a shared analyzer.
    _nextStart=now+(1000ULL<<MIN(4u,_failures));
    if (_failures<4) _failures++;
    Class cls=NSClassFromString(@"MRUWaveformController");
    if (!cls || ![cls isSubclassOfClass:NSObject.class] || !class_getInstanceMethod(cls,@selector(init)))return;
    SEL visible=NSSelectorFromString(@"setVisible:");
    if (!class_getInstanceMethod(cls,visible)) visible=NSSelectorFromString(@"setIsVisible:");
    if (!class_getInstanceMethod(cls,visible))return;
    id own=[[cls alloc] init];
    if (!own || ![own isKindOfClass:cls])return;
    _borrowed=nil;_probeSince=0;
    memset(&_profile,0,sizeof(_profile));
    _owned=own;_switch=visible;_opened=now;
    if (!CCWaveSet(own,visible,YES)) [self closeController];
}
// An attachment or route change is a reason to look again immediately,
// even during exponential backoff. Keep an existing live owner intact.
- (void)resumeProbeAt:(uint64_t)now {
    if (CCPMLocalCurrent(&_callback,now) || CCPMLocalCurrent(&_profile,now) || CCPMLocalCurrent(&_analysis,now) ||
        (_lastProbeEvent && now<_lastProbeEvent+400)) return;
    _lastProbeEvent=now;
    _nextLookup=_nextStart=0;
    if (_owned && now>=MAX(_opened,MAX(_profile.acquired,_analysis.acquired))+450)
        [self closeController];
}
- (BOOL)consume:(id)data at:(uint64_t)now into:(CCPMLocalProfile *)profile {
    if (!data)return NO;
    id x=[data isKindOfClass:NSArray.class]?data:CCWaveGet(data,@"amplitudes");
    if (![x isKindOfClass:NSArray.class])return NO;
    NSArray *a=x;
    NSUInteger n=a.count;
    if (n<2 || n>FMFFTSize)return NO;
    float measured[FMFFTSize];
    for(NSUInteger i=0;i<n;i++){
        id v=a[i];
        if (![v isKindOfClass:NSNumber.class])return NO;
        float f=[v floatValue];
        if (!isfinite(f))return NO;
        measured[i]=fabsf(f);
    }
    // A nonzero array can be left over from an older song or session.
    // Require an in-source change before accepting a polling source.
    if (!profile->count) {
        memcpy(profile->cache,measured,n*sizeof(float));
        profile->count=n;
        if (profile==&_profile) _probeSince=now;
        return NO;
    }
    // The polling deadline was already applied. A second 31 ms gate here
    // would drop every other changed row on alternating 28/38 ms ticks.
    return CCPMLocalAccept(profile,measured,n,now,false);
}
- (CCPMLocalProfile *)readAt:(uint64_t)now paced:(BOOL)paced {
    if (CCPMDue80(&_poll80,now,paced)) {
        CCPMCommit80(&_poll80,now,paced);
        @try {
            if (!_owned && !CCPMLocalCurrent(&_profile,now) && !CCPMLocalCurrent(&_callback,now)) [self discover:now];
            if (!_feed && _dataClass && now>=_nextFeed) {
                _nextFeed=now+5000;
                Class<CCPMLiveBands78> candidate=(Class)objc_getClass("CCPMLiveSpectrum78");
                if ([candidate openSpectrum78:paced]) _feed=candidate;
            }
            if (_feed) {
                CCPMNativeSlot next;
                if ([_feed latestSpectrum78:&next after:_lastCallback now:now paced:paced]) {
                    _lastCallback=next.acquired;
                    if (CCPMNativeRead(&_callback,&next,now)) {
                        CCPMArrival80(&_feedRate,_callback.acquired);
                        CCPMFFTUpdate79(&_fftWatch,_callback.raw,_callback.acquired);
                        _failures=0;
                    }
                }
                if (CCPMGrade80(now,1,_callback.acquired,1,CCPMFFTFlat79(&_fftWatch,paced),paced,&_feedRate)==CCPMReady80)
                    return &_callback;
            }
            UIView *view=_borrowed;
            // Never alternate two frozen arrays through one change detector.
            BOOL borrowing=!_owned && view.window && !view.hidden;
            BOOL received=borrowing && [self consume:CCWaveData(view,_dataClass) at:now into:&_profile];
            BOOL probing=borrowing && _probeSince && now<_probeSince+120;
            if (!received && !probing && _dataClass && !CCPMLocalCurrent(&_profile,now) && !_owned && now>=_nextStart)
                [self startController:now];
            if (_owned) {
                // Controller snapshots may remain non-nil and frozen while the
                // worker still publishes new amplitudes. Never share a cache
                // between those objects. Two static arrays cannot make a beat.
                BOOL stopped=CCWaveKnownFalse(_owned,@"isPlaying");
                id ui=stopped?nil:CCWaveData(_owned,_dataClass);
                if (!CCPMLocalCurrent(&_analysis,now) || CCPMProbing80(_analysis.acquired,now,paced))
                    received=[self consume:ui at:now into:&_profile];
                if (!CCPMLocalCurrent(&_profile,now) || CCPMProbing80(_profile.acquired,now,paced)) {
                    id worker=CCWaveGet(_owned,@"audioAnalyzer");
                    if (!worker) worker=CCWaveGet(_owned,@"analyzer");
                    if (worker!=_analysisOwner) {
                        _analysisOwner=worker;
                        memset(&_analysis,0,sizeof(_analysis));
                    }
                    id measured=CCWaveData(worker,_dataClass);
                    if (measured && (measured!=ui || _analysis.count))
                        received=[self consume:measured at:now into:&_analysis];
                }
                // Visibility alone need not enable the private analyzer. Only
                // adjust a verified OFF switch on the instance we own, once.
                if (!_triedAnalysis && !stopped && !received && now>=_opened+380 &&
                    !CCPMLocalCurrent(&_profile,now) && !CCPMLocalCurrent(&_analysis,now) &&
                    CCWaveKnownFalse(_owned,@"isAnalyzingAudio")) {
                    _triedAnalysis=YES;
                    SEL enable=NSSelectorFromString(@"setAnalyzingAudio:");
                    if (!CCWaveMethod(_owned,enable,3,"v")) enable=NSSelectorFromString(@"setIsAnalyzingAudio:");
                    if (CCWaveSet(_owned,enable,YES)) _undoAnalysis=enable;
                }
            }
            if (received) _failures=0;
            uint64_t latest=MAX(_callback.acquired,MAX(_profile.acquired,_analysis.acquired));
            if (_owned && now>=MAX(_opened,latest)+2200) {
                [self closeController];_nextStart=MAX(_nextStart,now+450);
            }
        } @catch (__unused NSException *error) {
            _borrowed=nil;[self closeController];_nextStart=now+2500;
        }
    }
    unsigned native=CCPMGrade80(now,1,_callback.acquired,1,CCPMFFTFlat79(&_fftWatch,paced),paced,&_feedRate);
    if (native==CCPMReady80) return &_callback;
    CCPMLocalProfile *other=_profile.acquired>=_analysis.acquired?&_profile:&_analysis;
    if (CCPMLocalCurrent(other,now) && (native<CCPMDelayed80 || other->acquired>=_callback.acquired))
        return other;
    return native?&_callback:NULL;
}
@end
