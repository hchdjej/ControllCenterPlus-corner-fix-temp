#import "Runtime.h"
#import "CCPMLiveSpectrum78.h"
#import <os/lock.h>
#import <stdatomic.h>

// SpringBoard only. An existing local waveform controller can receive
// FFT callbacks even when its public-facing waveform object is frozen.
// The producer never waits for a reader or calls UIKit, notifyd or DSP.
typedef id CCPMWaveInitF(id __attribute__((ns_consumed)),SEL,const float *,NSInteger,float,id)
    __attribute__((ns_returns_retained));
typedef id CCPMWaveInitD(id __attribute__((ns_consumed)),SEL,const float *,NSInteger,double,id)
    __attribute__((ns_returns_retained));
static CCPMWaveInitF *priorF;
static CCPMWaveInitD *priorD;
static atomic_uint generation;
static os_unfair_lock guard=OS_UNFAIR_LOCK_INIT;
static CCPMNativeSlot slot;
static BOOL pacedOutput;
static CCPMPace80 offerClock;
static void acceptBands(const float *x,NSInteger n,double rate) {
    unsigned token=atomic_load_explicit(&generation,memory_order_acquire);
    if (!(token&1) || !x || n<2 || !os_unfair_lock_trylock(&guard)) return;
    if (token==atomic_load_explicit(&generation,memory_order_relaxed)) {
        uint64_t stamp=(clock_gettime_nsec_np(CLOCK_UPTIME_RAW)+500000)/1000000;
        if (CCPMDue80(&offerClock,stamp,pacedOutput) &&
            CCPMNativePush(&slot,x,(size_t)n,rate,stamp,false))
            CCPMCommit80(&offerClock,stamp,pacedOutput);
    }
    os_unfair_lock_unlock(&guard);
}
static id __attribute__((ns_returns_retained))
waveF(id __attribute__((ns_consumed)) obj,SEL sel,const float *x,NSInteger n,float rate,id settings) {
    acceptBands(x,n,rate);
    return priorF(obj,sel,x,n,rate,settings);
}
static id __attribute__((ns_returns_retained))
waveD(id __attribute__((ns_consumed)) obj,SEL sel,const float *x,NSInteger n,double rate,id settings) {
    acceptBands(x,n,rate);
    return priorD(obj,sel,x,n,rate,settings);
}
static char argument(Method m,unsigned i) {
    char t[64]={0};
    method_getArgumentType(m,i,t,sizeof t);
    const char *p=t+strspn(t,"rnNoORV");
    if (i==2) return (!strcmp(p,"^f") || !strcmp(p,"^rf"))?'^':0;
    return *p;
}
static BOOL installWave(void) {
    if (priorF || priorD) return YES;
    if (![NSProcessInfo.processInfo.processName isEqualToString:@"SpringBoard"]) return NO;
    const char *name="initWithFFTSamples:count:sampleRate:settings:";
    Class cls=objc_lookUpClass("MRUWaveformData");
    Method m=cls?class_getInstanceMethod(cls,sel_registerName(name)):NULL;
    if (!m || method_getNumberOfArguments(m)!=6 || argument(m,2)!='^' ||
        (argument(m,3)!='q' && argument(m,3)!='Q') || argument(m,5)!='@') return NO;
    if (argument(m,4)=='f') return CCHook("MRUWaveformData",NO,name,'@',(IMP)waveF,(IMP *)&priorF);
    if (argument(m,4)=='d') return CCHook("MRUWaveformData",NO,name,'@',(IMP)waveD,(IMP *)&priorD);
    return NO;
}
@interface CCPMLiveSpectrum78 : NSObject <CCPMLiveBands78>
@end
@implementation CCPMLiveSpectrum78
+ (BOOL)openSpectrum78:(BOOL)paced {
    if (!NSThread.isMainThread || !installWave()) return NO;
    os_unfair_lock_lock(&guard);
    memset(&slot,0,sizeof(slot));
    offerClock=(CCPMPace80){0};
    pacedOutput=paced;
    unsigned token=atomic_load_explicit(&generation,memory_order_relaxed);
    atomic_store_explicit(&generation,(token+2u)|1u,memory_order_release);
    os_unfair_lock_unlock(&guard);
    return YES;
}
+ (BOOL)latestSpectrum78:(CCPMNativeSlot *)out after:(uint64_t)stamp now:(uint64_t)now paced:(BOOL)paced {
    if (!out || !os_unfair_lock_trylock(&guard)) return NO;
    pacedOutput=paced;
    BOOL valid=slot.acquired>stamp && now>=slot.acquired && now-slot.acquired<=120;
    if (valid) *out=slot;
    os_unfair_lock_unlock(&guard);
    return valid;
}
+ (void)closeSpectrum78 {
    os_unfair_lock_lock(&guard);
    atomic_fetch_and_explicit(&generation,~1u,memory_order_release);
    memset(&slot,0,sizeof(slot));
    offerClock=(CCPMPace80){0};
    os_unfair_lock_unlock(&guard);
}
@end
