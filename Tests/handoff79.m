// The window, display clock, UIKit, meter and effect surface are stand-ins.
// A marker models the particle/history clear performed by setHidden:YES.
#include <objc/runtime.h>
#include <assert.h>
#include "../Common/Display93.h"
#define MIN(x,y) ((x)<(y)?(x):(y))
typedef struct {unsigned min,max,pref;} CAFrameRateRange;
#define CAFrameRateRangeMake(a,b,c) ((CAFrameRateRange){a,b,c})
#define CAFrameRateRangeIsEqualToRange(a,b) ((a).pref==(b).pref)
#include <stdio.h>
#include "../Common/CCPMMotion.h"
#include "../Common/CCPMContinuity75.h"
#include "../Common/CCPMRecovery74.h"
#include "../Common/CCPMHandoff77.h"
typedef unsigned long NSUInteger;
typedef double CGFloat;
static unsigned listeners,opened,closed,links,invalidated,graceMs,thermal;
static NSUInteger queued;
static double now=100;
static BOOL captured=YES,reduce,low;
enum {NSProcessInfoThermalStateFair=1,NSProcessInfoThermalStateSerious=2};
#define CACurrentMediaTime() now
#define UIAccessibilityIsReduceMotionEnabled() reduce
#define FMNoActions() ((void)0)
#define NSRunLoopCommonModes nil
__attribute__((objc_root_class))
@interface View { Class isa; @public BOOL hidden,attached,history; unsigned hz; double resolution; }
+(id)new;
-(BOOL)hidden;
-(void)setHidden:(BOOL)h;
-(void)didMoveToWindow;
-(View *)window;
-(View *)screen;
-(View *)track;
-(BOOL)isCaptured;
-(BOOL)spectrumEnabled;
-(BOOL)particlesEnabled;
-(void)setPresented:(BOOL)a playing:(BOOL)b motion:(BOOL)c;
-(void)setPaced:(BOOL)p;
-(void)setCaptured:(BOOL)c;
-(void)setActive:(BOOL)a;
-(void)setPlaybackActive:(BOOL)a settle:(BOOL)b artwork:(id)c;
-(void)recheckSource:(BOOL)a;
-(void)checkActiveLayers;
-(void)checkVisibleFlows;
+(View *)shared;
+(View *)processInfo;
+(View *)mainRunLoop;
+(void)commit;
-(unsigned)thermalState;
-(BOOL)lowPowerModeEnabled;
-(double)scale;
-(void)setOwner:(id)x;
+(View *)displayLinkWithTarget:(id)obj selector:(SEL)s;
-(void)addToRunLoop:(id)loop forMode:(id)mode;
-(void)invalidate;
@property(nonatomic) double contentScaleFactor;
@property(nonatomic) unsigned preferredFramesPerSecond;
@property(nonatomic) CAFrameRateRange preferredFrameRateRange;
-(unsigned)maximumFramesPerSecond;
@end
static View *systemView,*linkView;
@implementation View
-(unsigned)maximumFramesPerSecond{return 120;}
-(void)setPreferredFrameRateRange:(CAFrameRateRange)range{hz=range.pref;}
-(CAFrameRateRange)preferredFrameRateRange{return (CAFrameRateRange){0,hz,hz};}
@synthesize contentScaleFactor=resolution,preferredFramesPerSecond=hz;
+(id)new{return class_createInstance(self,0);}
-(BOOL)hidden{return hidden;}
-(void)setHidden:(BOOL)h{hidden=h;if(h)history=NO;}
-(void)didMoveToWindow{}
-(View *)window{return attached?self:nil;}
-(View *)screen{return self;}
-(View *)track{return self;}
-(BOOL)isCaptured{return captured;}
-(BOOL)spectrumEnabled{return YES;}
-(BOOL)particlesEnabled{return YES;}
-(void)setPresented:(BOOL)a playing:(BOOL)b motion:(BOOL)c{}
-(void)setPaced:(BOOL)p{}
-(void)setCaptured:(BOOL)c{assert(c==captured);}
-(void)setActive:(BOOL)a{if(a)opened++;else closed++;assert(closed<=opened);}
-(void)setPlaybackActive:(BOOL)a settle:(BOOL)b artwork:(id)c{if(!a)history=NO;self.hidden=!a&&!b;}
-(void)recheckSource:(BOOL)a{}
-(void)checkActiveLayers{}
-(void)checkVisibleFlows{}
+(View *)shared{return systemView;}
+(View *)processInfo{return systemView;}
+(View *)mainRunLoop{return systemView;}
+(void)commit{}
-(unsigned)thermalState{return thermal;}
-(BOOL)lowPowerModeEnabled{return low;}
-(double)scale{return 3.;}
-(void)setOwner:(id)x{}
+(View *)displayLinkWithTarget:(id)obj selector:(SEL)s{assert(links==invalidated);links++;object_dispose(obj);return linkView;}
-(void)addToRunLoop:(id)loop forMode:(id)mode{}
-(void)invalidate{invalidated++;assert(invalidated==links);}
@end
typedef View NSProcessInfo,NSRunLoop,CATransaction,CADisplayLink,CCPMTrack,CCPMMeter,CCPMAlbumClock;
#define NSProcessInfo View
#define NSRunLoop View
@interface CCPMAlbum:View {
@public
    BOOL _visible,_playing,_movingWindow,_recording,_resizingPanel,_large,_listening,_warmSheet;
    BOOL _ring,_particles,_zoom,_pacedDrawing,_spin,_barStyle;
    double scaleApplied;
    double _detachedAt,_lastTick,_angle,_linkStart,_lastPaint,_lastRear;
    NSUInteger _windowRevision;
    unsigned _targetRate;
    View *_barRear,*_barFront,*_effects,*_imageView,*_link;
    CCPMRenderBudget _budget;
}
@end
@implementation CCPMAlbum
-(void)applyScale:(double)scale{scaleApplied=scale;}
-(void)syncSpin:(BOOL)run rate:(unsigned)rate{}
-(void)clearBars{_barFront.hidden=YES;}
#include "handoff.inc"
@end
typedef View UIView;
@interface Pulse:View {
@public BOOL _paused,_showRing,_ringPathDirty;
    double _lastFrame;
    unsigned resetCount;
}
@end
@implementation Pulse
-(void)layoutEffects{}
-(void)renderRing:(const double *)ring energy:(double)e {
    assert(!e && !ring[0]);resetCount++;_ringPathDirty=NO;
}
#include "pulse.inc"
@end
static void checkResize(void) {
    Pulse *p=[Pulse new];p->_showRing=p->attached=p->_ringPathDirty=YES;
    [p setPlaybackActive:YES settle:NO artwork:nil];assert(p->resetCount==1);
    for(unsigned i=0;i<24000;i++){
        p->_lastFrame=now;now+=i%2?.034:.05;
        p->_ringPathDirty=YES;
        [p setPlaybackActive:YES settle:NO artwork:nil];
        assert(p->_ringPathDirty==RELEASE79);
        p->_ringPathDirty=NO; // model next successful display tick
    }
    unsigned n=p->resetCount-1;
    now+=.121;p->_ringPathDirty=YES;
    [p setPlaybackActive:YES settle:NO artwork:nil];
    assert(!p->_ringPathDirty && p->resetCount==n+2 && n==(RELEASE79?0:24000));
    printf("v%d zero paths inserted during active resize %u/24000, initial and expired states correctly initialized.\n",RELEASE80?80:RELEASE79?79:78,n);
}
int main(void){
    checkResize();
    systemView=[View new];linkView=[View new];
    CCPMAlbum *a=[CCPMAlbum new];
    a->_visible=a->_playing=a->attached=a->_ring=a->_particles=a->_zoom=YES;
    a->_barFront=[View new];a->_barRear=[View new];a->_effects=[View new];
    [a synchronize];
#if RELEASE103
    for(int i=0;i<1024;i++){
        a->_zoom=YES;
        a->scaleApplied=1.16;
        [a synchronize];
        assert(a->scaleApplied==1.16);
        a->_zoom=NO;
        a->_barStyle=YES;
        [a synchronize];
        assert(a->scaleApplied==1 && a->_listening);
    }
    a->_zoom=YES;
    puts("PASS 1024 scale toggles while the measured effects remain active");
#endif
    unsigned kept=0,expired=0;
    for (unsigned i=0;i<12000;i++){
        thermal=i%3;low=i%5==1;captured=i%4!=0;
        a->_large=i%2;a->_resizingPanel=YES;
        [a synchronize];
        assert(a->_link && a->_link->hz==(thermal>=2?30:low?60:120));
        if(RELEASE79)assert(a->_warmSheet==(captured&&a->_large&&thermal>=1));
        assert(a->_barFront->resolution==(!captured && !low && thermal<2?3:2));
        a->_effects->history=YES;a->_barFront.hidden=NO;
        now+=.1;
        a->attached=NO;[a didMoveToWindow];
        assert(!a->_link && a->_listening && listeners==1 && graceMs==450);
        BOOL fast=i%3!=2;
        now+=fast?.085:.170;
        a->attached=YES;[a didMoveToWindow];
        [a fire:queued]; // stale cleanup must not end the new presentation
        assert(a->_link && a->_listening && listeners==1 && opened==1 && !closed);
        if(fast)kept+=a->_effects->history;
        else expired+=!a->_effects->history;
    }
    assert(kept==(RELEASE79?8000:0) && expired==4000);
    a->_resizingPanel=NO;captured=NO;[a synchronize];
    a->attached=NO;[a didMoveToWindow];assert(graceMs==100);
    now+=.101;[a fire:queued];assert(!listeners && closed==1 && !a->_link);
    a->attached=YES;[a didMoveToWindow];assert(a->_link && opened==2);
    reduce=YES;[a synchronize];assert(!a->_link && !listeners);
    reduce=NO;[a synchronize];assert(a->_link && listeners);
#if RELEASE79
    a->_effects->history=YES;a->_angle=2;a->_barFront.hidden=NO;
    [a resetSong];assert(!a->_effects->history && !a->_angle && a->_barFront.hidden);
#endif
    a->attached=NO;[a didMoveToWindow];[a stop];[a fire:queued];
    assert(!listeners && opened==closed && links==invalidated && !a->_link);
    printf("v%d 85 ms moves retaining effect state %u/8000, 170 ms moves clearing state %u/4000. PASS %u clocks created, %u invalidated, %u reader starts, %u stops, power and close.\n",RELEASE80?80:RELEASE79?79:78,kept,expired,links,invalidated,opened,closed);
}
