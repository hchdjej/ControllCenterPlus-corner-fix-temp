#import "src/Tests/Tint35/mocks.h"
#import "src/Common/ConnectionLifecycle.h"
#import "src/Common/Surface55.h"
static int landings;
static void CCPGlowLanding(void){landings++;}
#define NSDictionary NSObject
#define UIWindow UIView
#define UIGestureRecognizer NSObject
#define UITouch NSObject
#define CFTimeInterval double
#define OBJC_ASSOCIATION_RETAIN_NONATOMIC 0
#define dispatch_get_main_queue() 0
#define dispatch_time(a,b) (b)
#define NSEC_PER_MSEC 1
static int now,scheduled,depth,layouts,redraws,compactWrites,systemLayouts;
static int starts,stops,observations,measures;
static BOOL splitMode,groupMode,moving,reduce,overlayDismissed;
static double sheetBegan;
static UIViewController *sheetOwner,*sheetContainer,*vc,*container;
static UIView *host,*window;
static NSArray *owners;
static char expandedKey,sessionKey,pressKey;
static id active,session,tracker,savedStates;
#undef UIAccessibilityIsReduceMotionEnabled
#define UIAccessibilityIsReduceMotionEnabled() reduce
#define CACurrentMediaTime() (now/1000.)
typedef void (^Job)(void);
extern void *_Block_copy(const void *);
extern void _Block_release(const void *);
typedef struct {int at;Job fn;} Queued;
static Queued jobs[512];
static void dispatch_after(int delay,int q,Job fn) {
    assert(scheduled<512);
    jobs[scheduled++]=(Queued){now+delay,(Job)_Block_copy(fn)};
}
static void dispatch_async(int q,Job fn){dispatch_after(0,q,fn);}
static void advance(int ms) {
    int until=now+ms,limit=1024;
    for (;;) {
        int k=-1;
        for(int j=0;j<scheduled;++j)
            if(jobs[j].at<=until && (k<0 || jobs[k].at>jobs[j].at)) k=j;
        if (k<0) break;
        assert(--limit>0);
        Queued task=jobs[k];
        memmove(jobs+k,jobs+k+1,(--scheduled-k)*sizeof(*jobs));
        now=task.at;task.fn();_Block_release(task.fn);
    }
    now=until;
}
@interface CATransaction:NSObject
+ (void)begin;+(void)setDisableActions:(BOOL)flag;+(void)commit;
@end
@implementation CATransaction
+(void)begin{depth++;}
+(void)setDisableActions:(BOOL)flag{assert(flag && depth);}
+(void)commit{assert(depth>0);depth--;}
@end
@interface NSThread:NSObject
+(BOOL)isMainThread;
@end
@implementation NSThread
+(BOOL)isMainThread{return YES;}
@end
@interface UIView(Zoom)
- (UIView *)viewIfLoaded;
- (BOOL)isViewLoaded;
- (UIViewController *)parentViewController;
- (void)setNeedsLayout;
- (void)layoutIfNeeded;
+ (void)performWithoutAnimation:(Job)fn;
@end
@implementation UIView(Zoom)
- (UIView *)viewIfLoaded{return self;}
- (BOOL)isViewLoaded{return YES;}
- (UIViewController *)parentViewController{return (id)self.owner;}
- (void)setNeedsLayout{layouts++;}
- (void)layoutIfNeeded{redraws++;}
+ (void)performWithoutAnimation:(Job)fn{fn();}
@end
CLASS(CCUIContentModuleContentContainerView,UIView)
CLASS(CCUIContentModuleContainerViewController,UIViewController)
CLASS(CCUIConnectivityModuleViewController,UIViewController)
static int expansions,airTaps;
static BOOL validSignature;
static void tapOriginal(UIViewController *controller,SEL selector,id sender) {airTaps++;}
#define UIUserInterfaceIdiomPhone 0
@interface UIDevice:NSObject
+(UIDevice*)currentDevice;
-(int)userInterfaceIdiom;
@end
@implementation UIDevice
+(UIDevice*)currentDevice{return [self new];}
-(int)userInterfaceIdiom{return 0;}
@end
@interface NSMethodSignature:NSObject
-(int)numberOfArguments;
-(const char*)methodReturnType;
@end
@implementation NSMethodSignature
-(int)numberOfArguments{return validSignature?2:3;}
-(const char*)methodReturnType{return "v";}
@end
@interface UIViewController(Air)
-(NSMethodSignature*)methodSignatureForSelector:(SEL)sel;
-(void)expandModule;
@end
@implementation UIViewController(Air)
-(NSMethodSignature*)methodSignatureForSelector:(SEL)sel{return [NSMethodSignature new];}
-(void)expandModule{expansions++;}
@end
@interface NSMutableArray(Zoom)
-(NSArray*)allObjects;
@end
@implementation NSMutableArray(Zoom)
-(NSArray*)allObjects{return self;}
@end
@interface NSNumber(Zoom)
-(double)doubleValue;
@end
@implementation NSNumber(Zoom)
-(double)doubleValue{return f;}
@end
@interface NSMapTable:NSObject { NSArray *keys,*values; }
-(NSArray*)keyEnumerator;-(NSArray*)objectForKey:(id)x;-(void)removeAllObjects;
-(void)remember:(UIView*)v;
@end
@implementation NSMapTable
-(NSArray*)keyEnumerator{return keys;}
-(NSArray*)objectForKey:(id)x{
    for(NSUInteger i=0;i<keys.count;i++)if([keys at:i]==x)return [values at:i];
    return nil;
}
-(void)removeAllObjects{[keys removeAllObjects];[values removeAllObjects];}
-(void)remember:(UIView*)v{
    if(!keys){keys=[NSArray array];values=[NSArray array];}
    NSArray *pair=[NSArray array];
    [pair addObject:[NSNumber numberWithFloat:v.hidden]];
    [pair addObject:[NSNumber numberWithFloat:v.alpha]];
    [keys addObject:v];[values addObject:pair];
}
@end
static id objc_getAssociatedObject(id item,void *key) {
    if (!item || item!=vc) return nil;
    return key==&expandedKey?active:key==&pressKey?tracker:key==&sessionKey?session:savedStates;
}
static void objc_setAssociatedObject(id item,void *key,id value,int mode) {
    assert(item==vc);
    if (key==&expandedKey) active=value;
    else if (key==&sessionKey)session=value;
    else savedStates=value;
}
static BOOL CCExpanded(UIView *v){return v.selected;}
static BOOL boolProperty(id v,id key,BOOL fallback){return v==host && moving;}
static UIView *ancestor(UIView *v,Class cls){
    for (UIView *a=v.superview;a;a=a.superview)if([a isKindOfClass:cls])return a;
    return nil;
}
static id CCActive(void){return host;}
static BOOL CCFlag(id p,id key){return groupMode;}
static BOOL CCPUseSplit(id p){return splitMode;}
static void CCPSplitBeforeLayout(id v){}
static void CCPSplitRefresh(void){}
static void discardCopies(id owner){}
static void discardAllCopies(void){}
static void updateOwner(id owner){}
typedef struct {int kind;} CCPFlightOrigin;
void CCPExpandedTouch(UIView *);
@interface CCPPressTracker:NSObject {
    BOOL _observingCompact;
}
@property BOOL observingCompact;
-(UIView *)view;-(void)cancelObservation;-(double)pressedAt;-(double)endedAt;
-(CCPFlightOrigin)origin;-(CCPFlightOrigin)consumeOrigin;
@end
@implementation CCPPressTracker
@synthesize observingCompact=_observingCompact;
-(UIView *)view{return vc;}
-(void)cancelObservation{observations++;}
-(double)pressedAt{return (now-200)/1000.;}
-(double)endedAt{return 0;}
-(CCPFlightOrigin)origin{return (CCPFlightOrigin){2};}
-(CCPFlightOrigin)consumeOrigin{return self.origin;}
#include "gesture.inc"
@end
@interface CCPSplitSession:NSObject {
    BOOL applying,detached,detachPending;
}
@property BOOL applying,detached,detachPending;
-(void)detach;
@end
@implementation CCPSplitSession
@synthesize applying,detached,detachPending;
-(void)detach{detached=YES;}
@end
@interface CCPSplitMotion:NSObject {
    BOOL running,returning;Job didLand;
}
@property BOOL running,returning;
@property(copy)Job didLand;
+(instancetype)alloc;
-(instancetype)initWithOrigin:(CCPFlightOrigin)o window:(UIWindow*)w;
-(void)stop;-(void)freezeExpandedLayout;-(void)commitMotion;
@end
@implementation CCPSplitMotion
@synthesize running,returning;
-(Job)didLand{return didLand;}
-(void)setDidLand:(Job)job{
    Job next=job?(Job)_Block_copy(job):NULL;
    if(didLand)_Block_release(didLand);
    didLand=next;
}
+(instancetype)alloc{return [self new];}
-(instancetype)initWithOrigin:(CCPFlightOrigin)o window:(UIWindow*)w{return self;}
-(void)stop{if(running)stops++;running=returning=NO;self.didLand=NULL;}
-(void)freezeExpandedLayout{}
-(void)commitMotion{}
@end
@interface CCPSplitGate:NSObject {
    BOOL expanding,settling,completed; double began; UIView *hostView; CCPSplitMotion *motion;
}
@property BOOL expanding,settling,completed;
@property double began;
@property(assign) UIView *host;
@property(assign) CCPSplitMotion *motion;
@end
@implementation CCPSplitGate
@synthesize expanding,settling,completed,began,host=hostView,motion;
@end
static void measureDestination(id v,CCPSplitGate *g){measures++;}
static void clearSession(UIViewController *v);
static void startMotion(UIViewController *owner,CCPSplitGate *g) {
    clearSession(owner);
    if(g.motion){starts++;g.motion.running=YES;g.motion.returning=!g.expanding;}
}
static void nativeLayout(UIViewController *owner,SEL s){systemLayouts++;}
#include "logic.inc"
static void setup(BOOL split,BOOL low) {
    advance(2000);assert(!scheduled && !depth);
    now=1000;starts=stops=layouts=redraws=compactWrites=measures=systemLayouts=0;
    session=active=sheetOwner=sheetContainer=nil;overlayDismissed=moving=NO;
    groupMode=!split;splitMode=split;reduce=low;
    window=[UIView new];host=[CCUIContentModuleContentContainerView new];host.window=window;
    vc=[CCUIConnectivityModuleViewController new];vc.window=window;
    container=[CCUIContentModuleContainerViewController new];vc.owner=container;
    [container add:host];[host add:vc];
    tracker=[CCPPressTracker new];owners=[NSArray array];[owners addObject:vc];
    buttonsOriginal=nativeLayout;airDropOriginal=tapOriginal;
    expansions=airTaps=0;validSignature=YES;savedStates=nil;
}
static int checks,failures;
#define EXPECT(x) do{++checks;if(!(x)){failures++;if(!LEGACY)fprintf(stderr,"FAILED line %d: %s\n",__LINE__,#x);}}while(0)
int main(void) {
    setup(YES,NO);
    for (int i=0;i<1000;i++) CCPSplitTransition(host,NO,YES);
    int orphan=layouts;
    EXPECT(!orphan);
    setup(NO,NO);
    buttons(vc,0);EXPECT(compactWrites==1);compactWrites=0;
    moving=YES;CCPSplitTransition(host,YES,NO);
    for(int i=0;i<32;i++)buttons(vc,0);
    host.selected=YES;moving=NO;CCPSplitTransition(host,YES,YES);
    for(int i=0;i<32;i++)buttons(vc,0);
    int leaked=compactWrites;
    EXPECT(!leaked && systemLayouts==65);
    setup(YES,YES);
    for(int i=0;i<100;i++)CCPSplitTransition(host,YES,NO);
    int repeated=scheduled;
    EXPECT(repeated==1);
    setup(YES,NO);
    CCPSplitTransition(host,YES,NO);
    CCPSplitMotion *fly=[active motion];
    EXPECT(fly.running);
    CCPSplitSetPresented(NO);
    int leftover=fly.running;
    EXPECT(!leftover && !active);
    setup(YES,NO);
    CCPSplitTransition(host,YES,NO);
    moving=YES;host.selected=YES;
    CCPSplitTransition(host,YES,YES);
    fly=[active motion];
    CCPExpandedTouch(vc);
    int atTouch=fly.running;
    EXPECT(!atTouch);
    printf("v%d (synthetic) orphan layout requests=%d/1000, entries into compact placement during grouped zoom=%d/64, pending deadlines for 100 begins=%d, active after hide=%d, active on confirmed touch=%d\n",LEGACY?53:TEST_REVISION,orphan,leaked,repeated,leftover,atTouch);
    for(int split=0;split<2;split++) {
        setup(split,NO);
        UIViewController *drop=[UIViewController new];drop.owner=vc;
        airDrop(drop,0,nil);
        EXPECT(airTaps==1 && expansions==1);
        moving=YES;
        airDrop(drop,0,nil);
        moving=NO;host.selected=YES;
        airDrop(drop,0,nil);
        host.selected=NO;validSignature=NO;
        airDrop(drop,0,nil);
        EXPECT(airTaps==4 && expansions==1);
        printf("v%d AirDrop (%s): original taps=%d, supplementary expansion calls=%d.\n",LEGACY?53:TEST_REVISION,split?"split":"grouped",airTaps,expansions);
    }
#if !LEGACY
    for (int pose=0;pose<6;pose++) {
        setup(NO,NO);
        compactOwner=vc;
        compactSize=(CGSize){pose%2 ? 80:264,pose%2?264:80};
        vc.layer.bounds=CGRectMake(0,0,compactSize.width,compactSize.height);
        CCPSplitTransition(host,YES,NO);
        buttons(vc,0);EXPECT(!compactWrites);
        host.selected=YES;CCPSplitTransition(host,YES,YES);
        CCPSplitTransition(host,NO,NO);buttons(vc,0);EXPECT(!compactWrites);
        host.selected=NO;moving=YES;
        compactOwner=container;buttons(vc,0);EXPECT(!compactWrites);
        compactOwner=vc;
        vc.layer.bounds=CGRectMake(0,0,compactSize.width+1,compactSize.height);
        buttons(vc,0);EXPECT(!compactWrites);
        vc.layer.bounds=CGRectMake(0,0,compactSize.width,compactSize.height);
        buttons(vc,0);EXPECT(compactWrites==1);
        moving=NO;CCPSplitTransition(host,NO,YES);
        EXPECT(!active && layouts==1 && redraws==1);
    }
    for (int mask=0;mask<64;mask++) {
        setup(NO,NO);
        UIView *button[6];
        savedStates=[NSMapTable new];
        for(int j=0;j<6;j++) {
            button[j]=[UIView new];button[j].hidden=(mask>>j)&1;
            button[j].alpha=j*.125;
            [savedStates remember:button[j]];
            button[j].hidden=!button[j].hidden;button[j].alpha=1;
        }
        if(mask&1)CCPConnectivitySheet(container,YES);
        else CCPSplitTransition(host,YES,NO);
        EXPECT(!savedStates);
        for(int j=0;j<6;j++){
            EXPECT(button[j].hidden==((mask>>j)&1) && button[j].alpha==j*.125);
            button[j].hidden=NO;button[j].alpha=1;
        }
        CCPRestoreConnectionButtons(vc);
        for(int j=0;j<6;j++)EXPECT(!button[j].hidden && button[j].alpha==1);
    }
    setup(YES,NO);
    CCPSplitSession *s=[CCPSplitSession new];session=s;s.applying=YES;
    clearSession(vc);EXPECT(s.detachPending && session==s && !s.detached);
    s.applying=NO;if (s.detachPending)clearSession(vc);EXPECT(!session && s.detached);
    for (int split=0;split<2;split++) {
        setup(split,NO);
        // Active native flag still asserted after a stale close. A fresh
        // layout here can trigger the exact same pair of callbacks.
        host.selected=YES;
        CCPSplitTransition(host,NO,NO);
        CCPSplitTransition(host,NO,YES);
        advance(725);
        EXPECT(!active && !layouts && !scheduled);
        setup(split,NO);
        // Both collection and host confirmed the menu. Some OS objects
        // have no usable isExpanded property. Do not time out the menu.
        CCPConnectivitySheet(container,YES);
        advance(95);
        CCPSplitTransition(host,YES,NO);
        CCPSplitTransition(host,YES,YES);
        advance(1100);
        EXPECT(!CCPConnectivityCompact(vc) && !layouts && !scheduled);
        CCPSplitTransition(host,NO,YES);
        advance(170);
        EXPECT(!active && CCPConnectivityCompact(vc) && layouts==1);
        setup(split,NO);
        // A complete close must not wait for a queued layout or a later
        // frame. If the same host reopens, no stale job may consume it.
        CCPConnectivitySheet(container,YES);
        CCPSplitTransition(host,YES,NO);
        host.selected=YES;CCPSplitTransition(host,YES,YES);
        CCPSplitTransition(host,NO,NO);
        host.selected=NO;
        [((CCPSplitGate *)active).motion stop];
        int shown=landings;
        CCPSplitTransition(host,NO,YES);
        EXPECT(!active && layouts==1 && redraws==1 && landings==shown+1);
        CCPSplitTransition(host,NO,YES);
        EXPECT(layouts==1 && landings==shown+1);
        setup(split,NO);
        // A missing host completion still has the collection's didClose.
        CCPConnectivitySheet(container,YES);
        CCPSplitTransition(host,YES,NO);
        CCPSplitTransition(host,YES,YES);
        advance(1000);
        CCPConnectivitySheet(container,NO);
        advance(100);
        EXPECT(!active && CCPConnectivityCompact(vc) && layouts==1);
        setup(split,NO);
        CCPConnectivitySheet(container,YES);
        CCPConnectivitySheet(container,NO);
        CCPConnectivitySheet(container,NO);
        advance(10);
        EXPECT(layouts==1 && CCPConnectivityCompact(vc));
        setup(split,NO);
        CCPConnectivitySheet(container,YES);
        CCPSplitTransition(host,YES,NO);
        host.selected=YES;
        CCPSplitTransition(host,YES,YES);
        CCPSplitTransition(host,NO,NO);
        host.selected=NO;
        CCPSplitTransition(host,NO,YES);
        CCPSplitGate *closing=active;
        [closing.motion stop];
        advance(125);
        EXPECT(!active && CCPConnectivityCompact(vc) && layouts==1);
        advance(1000);
        EXPECT(layouts==1 && !scheduled);
    }
    for (int split=0;split<2;split++) for (int low=0;low<2;low++) for(int test=0;test<256;test++) {
        setup(split,low);
        CCPPressTracker *press=tracker;press.observingCompact=YES;
        EXPECT([press gestureRecognizer:nil shouldReceiveTouch:nil]);press.observingCompact=NO;
        if(test&1)CCPConnectivitySheet(container,YES);
        if(test&1)EXPECT(!CCPConnectivityCompact(vc));
        CCPSplitTransition(host,YES,NO);
        CCPSplitGate *first=active;EXPECT(first && first.expanding);
        for(int k=0;k<4;k++)CCPSplitTransition(host,YES,NO);
        EXPECT(first==active && scheduled==1 && starts==(split&&!low));
        host.selected=YES;moving=test&2;
        if(test&4)CCPSplitTransition(host,YES,YES);
        if(test&8)for(int k=0;k<32;k++)CCPSplitTransition(host,NO,YES);
        EXPECT(!CCPConnectivityCompact(vc) && scheduled<=2);
        if(test&16)EXPECT(![press gestureRecognizer:nil shouldReceiveTouch:nil]);
        advance(120);moving=NO;
        if(test&32){
            cancelPresentation([UIView new]);EXPECT(active==first);
            window.hidden=YES;cancelPresentation(window);
            EXPECT(!active && !first.motion.running);
            window.hidden=NO;host.selected=NO;advance(700);
            EXPECT(!active && !scheduled);continue;
        }
        if(test&64){advance(600);EXPECT(active==first && !first.motion.running);}
        CCPSplitTransition(host,NO,NO);
        CCPSplitGate *closing=active;
        EXPECT(closing!=first && !closing.expanding);
        if(test&128) {
            advance(20);CCPSplitTransition(host,YES,NO);
            CCPSplitGate *newer=active;EXPECT(newer!=closing && newer.expanding);
            advance(635);EXPECT(active==newer && newer.motion.running==(split&&!low));
            CCPSplitTransition(host,NO,NO);
        }
        host.selected=NO;
        if(test&1)CCPConnectivitySheet(container,NO);
        if(test&2)CCPSplitTransition(host,NO,YES);
        if(test&4){
            CCPSplitMotion *m=[active motion];
            if(m.returning && m.didLand) {
                Job handler=(Job)_Block_copy(m.didLand);
                m.returning=NO;m.didLand=NULL;
                handler();_Block_release(handler);
            }
        }
        advance(900);
        EXPECT(!active && !scheduled && !depth && CCPConnectivityCompact(vc));
        int before=layouts;CCPSplitTransition(host,NO,YES);advance(900);
        EXPECT(layouts==before);
    }
#endif
    printf("v%d: %d checks, %d failures\n",LEGACY?53:TEST_REVISION,checks,failures);
    return LEGACY?0:failures!=0;
}
