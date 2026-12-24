#include "../Common/MusicCorner99.h"
#include <objc/runtime.h>
#include <assert.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

typedef unsigned long NSUInteger;
typedef double CGFloat;
typedef struct { double width,height; } CGSize;
typedef struct { struct { double x,y; } origin; CGSize size; } CGRect;
#define CGRectIsEmpty(r) ((r).size.width<=0 || (r).size.height<=0)
#define CGRectGetMaxX(r) ((r).origin.x+(r).size.width)
#define CGRectGetMinY(r) ((r).origin.y)
#define CGRectMake(a,b,c,d) ((CGRect){a,b,c,d})
#define CGRectEqualToRect(a,b) (memcmp(&(CGRect){a.origin,a.size},&b,sizeof(b))==0)
static BOOL connected,recording,low,reduce;
static int heat,rate;
static unsigned loads,starts;
__attribute__((objc_root_class))
@interface Stub { Class isa; }
+(instancetype)new;
+(BOOL)isMainThread;
+(Stub *)processInfo;
-(BOOL)isEqual:(id)other;
-(id)copy;
-(void)setNeedsLayout;
-(Stub *)name;
-(Stub *)screen;
-(BOOL)isCaptured;
-(BOOL)boolValue;
+(void)performWithoutAnimation:(void (^)(void))block;
-(BOOL)lowPowerModeEnabled;
-(int)thermalState;
@end
@implementation Stub
+(instancetype)new{return class_createInstance(self,0);}
+(BOOL)isMainThread{return YES;}
+(Stub *)processInfo{static Stub *p;if (!p) p=[Stub new];return p;}
-(BOOL)isEqual:(id)other{return self==other;}
-(id)copy{return self;}
-(void)setNeedsLayout{}
-(Stub *)name{return self;}
-(Stub *)screen{return self;}
-(BOOL)isCaptured{return recording;}
-(BOOL)boolValue{return YES;}
+(void)performWithoutAnimation:(void (^)(void))block{block();}
-(BOOL)lowPowerModeEnabled{return low;}
-(int)thermalState{return heat;}
@end
#define NSProcessInfo Stub
#define NSThread Stub
#define NSProcessInfoThermalStateSerious 2
#define UIAccessibilityIsReduceMotionEnabled() reduce
typedef Stub NSString;
typedef Stub UIImage;
static id UIApplicationDidReceiveMemoryWarningNotification;
enum { CCPMCornerAsset,CCPMCornerSize,CCPMCornerX,CCPMCornerY };
#define CCPMArtToken(x) (x)
static BOOL custom,manual98;
static unsigned testSide=50;
#define UIView Stub
#define CCMaster 0
#define CCPMCornerEnabled 0
#define CCNumber(v,d,a,b) ((b)==300 ? testSide : (b)==1 ? manual98 : custom && (b)==150 ? 139 : custom && (b)==100 ? 40 : (d))
@interface UIImageView : Stub { BOOL h; id img; CGRect rectValue; double a; }
@property BOOL hidden;
@property(assign) id image;
@property CGRect frame;
@property double alpha;
-(Stub *)window;
-(UIImageView *)superview;
-(void)didMoveToWindow;
-(void)removeFromSuperview;
@end
@implementation UIImageView
@synthesize hidden=h,image=img,frame=rectValue,alpha=a;
-(Stub *)window{return connected?self:nil;}
-(UIImageView *)superview{return nil;}
-(void)didMoveToWindow{}
-(void)removeFromSuperview{}
@end
// Clang's stack blocks only capture primitive tickets and an unretained
// test double here. Their lifetime is shorter than the owning test case.
void *_NSConcreteStackBlock[32];
struct block { void *isa; int flags,reserved; void *invoke; struct { unsigned long reserved,size; } *desc; };
static void *hold(void *block){
    struct block *b=block;
    assert(!(b->flags&(1<<25)));
    void *p=malloc(b->desc->size);
    return memcpy(p,b,b->desc->size);
}
typedef void (^Timer)(void);
static Timer timers[8];
static unsigned nt;
#define dispatch_time(x,t) (t)
#define NSEC_PER_SEC 1000000000ULL
#define dispatch_get_main_queue() 0
#define dispatch_async(q,work) ((work)())
#define dispatch_after(t,q,work) do {assert((t)==6000000000ULL && nt<8);timers[nt++]=hold(work);}while(0)
static void expire(void) {
    for(unsigned i=0;i<nt;i++){timers[i]();free(timers[i]);}
    nt=0;
}
@class CCPMButtonArt;
typedef void (^Load)(CCPMButtonArt *);
static Load callbacks[4];
static unsigned np;
@interface CCPMButtonArt:Stub
-(UIImage *)openingImage97;
+(void)loadCorner:(id)token compact:(BOOL)compact completion:(Load)completion;
+(void)stopOn:(UIImageView *)v;
-(void)showCorner:(UIImageView *)v rate:(unsigned)fps;
@end
static UIImage *detached;
@implementation CCPMButtonArt
-(UIImage *)openingImage97{return detached;}
+(void)loadCorner:(id)token compact:(BOOL)compact completion:(Load)completion{assert(token&&np<4&&compact==CCPMPreferSmall(testSide));callbacks[np++]=hold(completion);loads++;}
+(void)stopOn:(UIImageView *)v{rate=-1;}
-(void)showCorner:(UIImageView *)v rate:(unsigned)fps{rate=fps;starts++;v.image=self;}
@end
static void complete(CCPMButtonArt *art){
    assert(np);Load cb=callbacks[--np];cb(art);free(cb);
}
typedef struct {Load work[8];unsigned count;} Jobs;
static void addJob(Jobs *jobs,Load done) {
    assert(jobs->count<8);
    jobs->work[jobs->count++]=hold(done);
}
static void deliver(Jobs *jobs,CCPMButtonArt *art) {
    for(unsigned i=0;i<jobs->count;i++){jobs->work[i](art);free(jobs->work[i]);}
    free(jobs);
}
@interface CCPMCornerCache98:Stub
+(void)loadCorner:(id)token compact:(BOOL)compact completion:(Load)done;
@end
// No block that retains an Objective-C object escapes a synchronous test call.
void _Block_object_assign(void *p,const void *v,int flags){abort();}
void _Block_object_dispose(const void *v,int flags){abort();}
#include "cache.inc"
#include "view.inc"
#define show() [v placeIn:CGRectMake(0,0,350,168) modules:CGRectMake(8,8,334,152) presented:YES empty:NO]
int main(void) {
    UIApplicationDidReceiveMemoryWarningNotification=[Stub new];
    detached=[Stub new];
    id a[]={[Stub new]}, b[]={[Stub new]};
    CCPMButtonArt *old=[CCPMButtonArt new],*fresh=[CCPMButtonArt new];
    for(int cycle=0;cycle<5000;cycle++){
        CCPMCornerView *v=[CCPMCornerView new];v.hidden=YES;
        connected=NO;recording=low=reduce=NO;heat=0;
        [CCPMCornerCache98 prime:a];assert(np==1);
        [v configure:a];show();assert(np==1);
        [v prepareFrames];assert(np==1 && v.hidden);connected=YES;[v didMoveToWindow];show();assert(np==1);
        [v configure:b];show();assert(np==2);
        complete(fresh);complete(old);
        assert(v.image==fresh && !v.hidden && rate==25 && v.frame.origin.x==292 && v.frame.origin.y==8);
        [v placeIn:CGRectMake(0,0,166,166) modules:CGRectMake(125,7,34,34) presented:YES empty:NO];
        assert(v.frame.origin.x==117 && v.frame.origin.y==-1 && v.frame.size.width==50);
        custom=YES;[v configure:b];show();
        assert(v.frame.origin.x==292 && v.frame.origin.y==8 && !np);
        manual98=YES;[v configure:b];show();
        assert(v.frame.origin.x==278 && fabs(v.frame.origin.y-47.2)<1e-6 && v.frame.size.width==50);
        manual98=NO;
        custom=NO;[v configure:b];show();
        assert(v.frame.origin.x==292 && v.frame.origin.y==8 && !np);
        unsigned before=starts;
        for(int i=0;i<20;i++) show();
        assert(starts==before);
        recording=YES;[v checkAnimation];assert(rate==12);
        recording=NO;low=YES;[v checkAnimation];assert(rate==12);
        heat=2;[v checkAnimation];assert(rate==8);
        reduce=YES;[v checkAnimation];assert(rate==0);
        reduce=low=NO;heat=0;
        connected=NO;[v didMoveToWindow];assert(v.hidden && rate==-1);
        connected=YES;[v didMoveToWindow];assert(!v.hidden && rate==25);
        [v endPresentation];[v checkAnimation];assert(v.hidden && rate==-1);
        show();expire();assert(!v.hidden && !np && v.image==fresh);
        [v placeIn:CGRectMake(0,0,168,168) modules:CGRectMake(0,0,168,168) presented:YES empty:YES];
        assert(v.hidden);expire();assert(!v.image);
        // On expiry the full animation is gone, yet the first frame must
        // appear synchronously before the mocked load can complete.
        show();assert(np==1 && !v.hidden && v.image==detached);
        [v endPresentation];complete(fresh);assert(v.hidden);
        show();assert(!np && !v.hidden && v.image==fresh);
        [v endPresentation];expire();
        [CCPMCornerCache98 forget];
        [v environmentChanged:UIApplicationDidReceiveMemoryWarningNotification];
        assert(!v.image && v.hidden);
        show();complete(nil);show();assert(!np && v.hidden);
        [v endPresentation];show();complete(fresh);[v endPresentation];
        [CCPMCornerCache98 forget];
        [v environmentChanged:UIApplicationDidReceiveMemoryWarningNotification];assert(!v.image);
        expire();object_dispose(v);
        // A module replacement or a slow rebuild must not need another
        // settings transaction or another animation load for its first paint.
        [CCPMCornerCache98 prime:b];complete(fresh);
        v=[CCPMCornerView new];v.hidden=YES;[v configure:b];show();
        assert(!np && !v.hidden && v.image==fresh);
        [v endPresentation];expire();object_dispose(v);
        v=[CCPMCornerView new];v.hidden=YES;[v configure:b];show();
        assert(np==1 && !v.hidden && v.image==detached);
        [v endPresentation];complete(fresh);expire();object_dispose(v);
        [CCPMCornerCache98 forget];
    }
    // A saved 100 pt / X 139 / Y 40% configuration must start in the
    // tile even when the system rebuilds it while a previous read is pending.
    connected=custom=recording=YES;
    testSide=100;
    [CCPMCornerCache98 prime:a];assert(np==1);
    CCPMCornerView *v=[CCPMCornerView new], *replacement=[CCPMCornerView new];
    [v configure:a];[replacement configure:a];assert(np==1);
    [v endPresentation];
    [replacement placeIn:CGRectMake(0,0,344,166) modules:CGRectMake(253,9,72,72) presented:YES empty:NO];
    complete(fresh);
    assert(!np && v.hidden && !replacement.hidden && replacement.image==fresh);
    assert(replacement.frame.origin.x==239 && replacement.frame.origin.y==-5 && replacement.frame.size.width==100);
    manual98=YES;
    [replacement configure:a];
    [replacement placeIn:CGRectMake(0,0,400,850) modules:CGRectMake(0,0,0,0) presented:YES empty:NO];
    assert(fabs(replacement.frame.origin.x-278)<1e-6 && fabs(replacement.frame.origin.y-300)<1e-6);
    assert(replacement.frame.size.width==100 && !np);
    manual98=NO;
    [replacement configure:a];
    [replacement placeIn:CGRectMake(0,0,166,166) modules:CGRectMake(112,21,35,35) presented:YES empty:NO];
    assert(replacement.frame.origin.x==79.5 && replacement.frame.origin.y==-11.5 && replacement.frame.size.width==100 && !np);
    [replacement endPresentation];expire();[CCPMCornerCache98 forget];
    object_dispose(v);object_dispose(replacement);
    puts("PASS 100 pt X139 Y40%, two concurrent panels, automatic - manual - automatic, one shared full-size read");
    // Sweep the actual view in both directions across the 50/51 pt cache
    // boundary. A size change in the same image tier must not restart the GIF.
    v=[CCPMCornerView new];
    unsigned startLoads=loads,startRuns=starts;
    for (int pass=0;pass<2;pass++) for (int i=1;i<=300;i++) {
        testSide=pass?301-i:i;
        [v configure:a];
        if (np) complete(fresh);
        double guide=fmin(35,testSide);
        CGRect box=CGRectMake(2.25,-4.5,166,166);
        CGRect pin=CGRectMake(2.25+129-guide*.5,-4.5+39-guide*.5,guide,guide);
        [v placeIn:box modules:pin presented:YES empty:NO];
        assert(!v.hidden && v.image==fresh && v.frame.size.width==testSide && v.frame.size.height==testSide);
        assert(v.frame.origin.x+testSide*.5==131.25 && v.frame.origin.y+testSide*.5==34.5);
        assert([v usesModuleCorner96] && np==0);
    }
    assert(loads-startLoads==3 && starts-startRuns==3);
    [v endPresentation];expire();object_dispose(v);
    [CCPMCornerCache98 forget];
    puts("PASS 600 frame sizes, fixed anchor and only 3 loads across two 50/51 pt crossings");
    printf("PASS 5000 mocked corner lifecycles, %u loads. Stale delivery, reparent, capture, low power, heat, reduced motion, idle, reopen, cache expiry, failed load, memory warning.\n",loads);
}
