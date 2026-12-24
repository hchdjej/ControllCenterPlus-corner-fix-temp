#include "src/Common/GlowEntry58.h"
typedef struct {double x,y;} CGPoint;
extern void *_Block_copy(const void *);
extern void _Block_release(const void *);
// Multiple outstanding callbacks can coexist across reversals. Keep all,
// in deadline order, retaining the registration order for equal deadlines.
static void (^queued[64])(void);
static long due[64];
static int later;
#define DISPATCH_TIME_NOW 0
#define NSEC_PER_MSEC 1000000
#define dispatch_time(x,y) (y)
static void dispatch_after(long t,int queue,void (^block)(void)) {
    assert(later<64);
    int k=later++;
    while(k && due[k-1]>t) {due[k]=due[k-1];queued[k]=queued[k-1];k--;}
    queued[k]=_Block_copy(block);due[k]=t;
}
static void expire(void) {
    while (later) {
        void (^b)(void)=queued[0];
        later--;
        for(int i=0;i<later;i++){queued[i]=queued[i+1];due[i]=due[i+1];}
        queued[later]=NULL;b();_Block_release(b);
    }
}
static BOOL alive;
static id identifier,passed;
static int calls,received;
@interface UIViewController (Checks)
- (id)transitionCoordinator;
@end
@implementation UIViewController (Checks)
- (id)transitionCoordinator {return nil;}
@end
@interface CCUIModularControlCenterOverlayViewController:UIViewController
- (id)currentTransitionUUID;
- (bool)isActive;
@end
@implementation CCUIModularControlCenterOverlayViewController
- (id)currentTransitionUUID {return identifier;}
- (bool)isActive {return alive;}
@end
@interface CCUIOverlayTransitionState:NSObject { @public BOOL active;double value; }
- (double)clampedPresentationProgress;
- (bool)isInteractive;
@end
@implementation CCUIOverlayTransitionState
- (double)clampedPresentationProgress {return value;}
- (bool)isInteractive {return active;}
@end
static CCUIOverlayTransitionState *signal57;
static void forwarded(UIViewController *owner,SEL cmd,id a,id b) {
    assert(a==signal57 && b==passed);received++;
}
static id began(UIViewController *owner,SEL cmd,BOOL a,BOOL i) {return identifier;}
static void ended(UIViewController *owner,SEL cmd,id uuid) {if(identifier==uuid)identifier=nil;}
static void endedOK(UIViewController *owner,SEL cmd,id uuid,BOOL success) {ended(owner,cmd,uuid);}
static BOOL gestureOnly;
#define HOOK(name,sel,ret,fn) ((!gestureOnly || !strncmp(#fn,"pull",4)) && (fn##Original=fn##Stub)!=NULL)
#define stateStub forwarded
#define startInStub began
#define startOutStub began
#define finishStub ended
#define finishSuccessStub endedOK
static unsigned int forwardedPull;
static void nativePull(UIViewController *o,SEL c,CGPoint l,CGPoint d,CGPoint v) {
    assert(l.x==11 && l.y==22 && d.x==0 && v.x==0 && v.y==350);
    forwardedPull++;
}
#define pullBeginStub nativePull
#define pullMoveStub nativePull
#define pullCancelStub nativePull
#include "driver.inc"
static UIViewController *o,*other;
static UIView *leaves[7];
static int extraFail,extraCount;
static int leaks[4],attempts[4],missing,checks,offState,stableAlloc,stableWrites,stableBuilds;
static void readState(double p,BOOL drag){
    signal57->value=p;signal57->active=drag;
#if NEW
    calls++;state(o,NULL,signal57,passed);
#endif
}
static void begin57(BOOL entering,BOOL drag){
    identifier=[NSString new];
#if NEW
    assert((entering?startIn:startOut)(o,NULL,YES,drag)==identifier);
#endif
}
static void will57(void){
#if NEW
    CCPGlowPrepareDriver(o);
#endif
    CCPGlowOpening(o,YES,NAN);flush();
}
static void did57(BOOL cancel){
#if NEW
    CCPGlowDriverAppeared(o,cancel);
#endif
    CCPGlowPresent(o);flush();
}
static void finish57(void){
#if NEW
    finish(o,NULL,identifier);
#else
    identifier=nil;
#endif
    expire();
}
static void hide57(void){
    alive=NO;
#if NEW
    CCPGlowForgetDriver(o);
#endif
    CCPGlowDismiss();flush();expire();assert(!count && !depth && !listening);
}
static void expect57(int kind) {
    int lit=0;
    assert(count==7 && !depth);
    for (int j=0;j<7;j++) {
        CCPInnerGlow *x=leaves[j].owner;
        assert(x && x.crop.superlayer==leaves[j].layer && leaves[j].layer->children==1);
        double a=x.crop.hidden?0:x.crop.opacity;
        assert(isfinite(a) && a>=0 && a<=1);
        if (a>0) lit++;
        if (kind==4) {checks++;missing+=a<.999;}
    }
    if(kind==5 || kind==6) {
        extraCount++;
        if(lit!=(kind==5?7:0)) {if(extraFail<7)fprintf(stderr,"Expected %d got %d at extra check %d\n",kind==5?7:0,lit,extraCount);extraFail++;}
    }
    if(kind<4){attempts[kind]++;leaks[kind]+=lit>0;offState+=lit;}
}
static void stable(void) {
    int a=tables,b=frameWrites,c=builds;
    for(int f=0;f<40;f++){
        for(int i=0;i<7;i++) {
            CGFloat h=80.+(f%2?-.0001:.0001);
            leaves[i].layer.bounds=CGRectMake(0,0,80,h);
            leaves[i].superview.layer.bounds=leaves[i].layer.bounds;
            leaves[i].superview.superview.layer.bounds=leaves[i].layer.bounds;
        }
        CCPGlowLayout();CCPGlowLayout();flush();
    }
    stableAlloc+=tables-a;stableWrites+=frameWrites-b;stableBuilds+=builds-c;
}
#include "src/Preview/Overlay57/trace.inc"
#if NEW
#include "src/Tests/Entry58.inc"
#endif
int main(void) {
    o=[CCUIModularControlCenterOverlayViewController new];other=[UIViewController new];
    grid=[UIView new];grid.window=o;[o add:grid];master=on=YES;
    passed=[NSObject new];signal57=[CCUIOverlayTransitionState new];
    for(int j=0;j<7;j++) {
        UIView *tile=make(CCUIContentModuleContainerView.class,grid,1,1);
        UIView *shell=make(CCUIContentModuleContentContainerView.class,tile,1,1);
        leaves[j]=make(j==0?CCUIContinuousSliderView.class:j==1?MRUContinuousSliderView.class:CCUIButtonModuleView.class,shell,1,1);
        leaves[j].layer.cornerRadius=40;
    }
#if NEW
    CCPGlowInstallDriver("CCUIModularControlCenterOverlayViewController");
    assert(progressSEL && interactiveSEL && activeSEL && uuidSEL && stateOriginal && hasEnd && startOutOriginal);
#endif
#if NEW
    if (getenv("TEST_ENTRY58"))return testEntry58();
    if (getenv("TRACE58_PATH"))return traceEntry58(getenv("TRACE58_PATH"));
#endif
    if (getenv("REPLAY57_PTS")) {
#include "src/Tests/Cadence57.inc"
    }
    if (getenv("TRACE57_PATH"))return makeTrace(getenv("TRACE57_PATH"));
    for(style=0;style<7;style++)for(width=1;width<=5;width++)
    for(int recording=0;recording<2;recording++)for(int fps=60;fps<=120;fps+=60) {
        // Simulate an early viewDidAppear and a late viewWillDisappear.
        // No wallpaper stream, no legacy progress and no bottom-edge event.
        alive=YES;begin57(YES,YES);will57();did57(NO);CCPGlowCapture(recording);
        int n=fps/3;
        for(int k=0;k<=n;k++){
            double p=(double)k/n;readState(p,YES);
            if(p<=.26)expect57(0);
        }
        readState(1,NO);finish57();expect57(4);stable();
        begin57(NO,YES);
        for(int k=n;k>=0;k--){
            double p=(double)k/n;readState(p,YES);
            if(p<=.31)expect57(1);
        }
        readState(0,NO);
        for(int k=0;k<fps/2;k++){
            if(k==2){CCPGlowLayout();flush();}
            if(k==4)CCPGlowCapture(!recording);
            if(k==5)CCPGlowProgress(o,1);
            if(k==7){CCPGlowEdge(o,0,NO);CCPGlowRecoverEdge(o);}
            if(k==9)CCPGlowGridVisibility(o,1);
            if(k==11){CCPGlowSheet(o,YES);CCPGlowSheet(o,NO);}
            expect57(1);
        }
        CCPGlowClosing(o);hide57();
#if NEW
        CCPGlowThermal(YES);
#endif
        // A tap and a fast programmatic close with no pan samples.
        alive=YES;will57();begin57(YES,NO);did57(NO);readState(1,NO);
        for(int k=0;k<fps/10;k++)expect57(2);
        finish57();expect57(4);
#if NEW
        int before=builds;
        for(int j=0;j<7;j++){
            CCPInnerGlow *item=leaves[j].owner;
            assert(item.paused && !item.hasFade && item.crop.timeOffset>0 && item.crop.speed==0);
        }
        CCPGlowCapture(!recording);CCPGlowThermal(NO);CCPGlowThermal(NO);
        for(int j=0;j<7;j++){
            CCPInnerGlow *item=leaves[j].owner;
            assert(!item.paused && !item.crop.timeOffset && item.crop.speed==1 && builds==before);
        }
#endif
        begin57(NO,NO);readState(0,NO);expect57(3);
        CCPGlowVisibility(nil,YES);CCPGlowVisibility(nil,NO);flush();expect57(3);
        CCPGlowClosing(o);hide57();
        // Interactive cancel, interruption, stale completion from the same owner.
        alive=YES;begin57(YES,YES);will57();did57(NO);
        id old=identifier;finish57();expect57(4);
        begin57(NO,YES);readState(.21,YES);
#if NEW
        finish(o,NULL,old);finish(other,NULL,old);
#endif
        expect57(3);readState(NAN,YES);readState(1.2,YES);expect57(3);
        readState(.72,YES);readState(.99,YES);readState(1,NO);
        finish57();expect57(4);
        begin57(NO,YES);readState(.05,YES);readState(1,NO);
        begin57(NO,NO);readState(0,NO);expire();expect57(3);
        CCPGlowClosing(o);did57(YES);expect57(4);
        CCPGlowSheet(o,YES);CCPGlowSheet(o,NO);expect57(4);
        hide57();
    }
#if NEW
    style=0;width=2;
    for(int it=0;it<32;it++) {
        alive=YES;begin57(YES,YES);will57();did57(NO);
        // Initial fully-dismissed pose followed by a real interactive opening.
        readState(0,NO);readState(.22,YES);readState(.77,YES);readState(1,NO);
        finish57();expect57(5);
        // A second dismissal can arrive before the preceding one is removed.
        begin57(NO,NO);readState(0,NO);begin57(NO,YES);expect57(6);
        readState(0,NO);readState(1,NO);expire();expect57(6);
        hide57();
        // Missing progress callback on a release that accepts the method.
        alive=YES;begin57(YES,NO);will57();did57(NO);finish57();expect57(5);
        begin57(NO,YES);expire();expect57(6);
        did57(YES);expect57(5);
        begin57(NO,YES);readState(.53,YES);readState(1,NO);
        // A fresh drag must supersede the old recovery even without a fresh begin.
        readState(.18,YES);identifier=nil;expire();expect57(6);
        did57(YES);expect57(5);hide57();
        // A cancelled drag has no matching viewDidAppear on some hosts.
        alive=YES;will57();begin57(YES,NO);did57(NO);finish57();
        begin57(NO,YES);readState(.2,YES);readState(1,NO);
        identifier=nil;expire();expect57(5);
        begin57(NO,YES);readState(.2,YES);readState(1,NO);
        identifier=nil;alive=NO;expire();expect57(6);hide57();
        // The only dismissal sample is the old fully visible pose.
        alive=YES;begin57(YES,NO);will57();did57(NO);finish57();
        begin57(NO,YES);readState(1,YES);expire();expect57(6);
        did57(YES);expect57(5);hide57();
        // An interrupted pull returns to zero before a committed close.
        // An out-of-order partial update cannot revive the hidden panel.
        alive=YES;begin57(YES,YES);will57();did57(NO);readState(.81,YES);
        readState(0,YES);readState(0,NO);readState(.86,YES);expect57(6);
        hide57();
        // Duplicated dismissal start, late partial progress, stale timers.
        alive=YES;begin57(YES,NO);will57();did57(NO);finish57();
        begin57(NO,YES);readState(.3,YES);readState(0,NO);
        begin57(NO,YES);readState(.85,YES);expect57(6);
        begin57(YES,YES);will57();did57(NO);readState(.98,YES);
        finish57();expire();expect57(5);hide57();
        // Overlapping timers, followed by an explicit success flag.
        alive=YES;begin57(YES,YES);will57();did57(NO);
        finishSuccessOriginal=endedOK;
        finishSuccess(o,NULL,identifier,NO);expect57(6);
        begin57(YES,YES);finishSuccess(o,NULL,identifier,YES);expect57(5);
        begin57(NO,YES);readState(.12,YES);readState(1,NO);begin57(NO,YES);
        begin57(YES,NO);did57(NO);finish57();expect57(5);hide57();
        // Simulate an OS with no optional transition methods at all.
        alive=YES;hasEnd=NO;will57();did57(NO);expect57(5);
        CCPGlowClosing(o);expect57(6);hide57();hasEnd=YES;
    }
    fprintf(stderr,"Delayed, interrupted, repeated and missing events %d/%d passed\n",extraCount-extraFail,extraCount);
    assert(!extraFail);
#endif
    const char *label[]={"interactive early open","drag/late close","target-only open","interruption/instant close"};
    for(int k=0;k<4;k++)printf("%s: %d/%d snapshots lit before or after content\n",label[k],leaks[k],attempts[k]);
    printf("Lit tile samples outside content %d, missing at rest %d/%d.\n",offState,missing,checks);
    printf("5600 stable/noisy layouts: weak tables created %d, frame writes %d, rebuilds %d.\n",stableAlloc,stableWrites,stableBuilds);
    assert(!missing && !stableBuilds && !depth && !count && !job && !later);
    assert(received==calls);
#if NEW
    assert(!offState && !stableWrites && stableAlloc<=140);
    printf("PASS %d forwarded state samples, 7 styles x 5 thicknesses x 2 capture states x 60/120 Hz.\n",calls);
#endif
    return 0;
}
