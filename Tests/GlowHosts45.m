#import "src/Tests/Tint35/mocks.h"
#import "src/Common/GlowGeometry.h"
#include <stdint.h>
#define CGSizeZero ((CGSize){0,0})
#define CCMaster @"master"
#define CCGEnabled @"enabled"
#define NSHashTable NSMutableArray
#define NSDictionary NSObject
@interface NSMutableArray (Weak)
+ (instancetype)weakObjectsHashTable;
- (NSArray *)allObjects;
- (BOOL)containsObject:(id)v;
@end
@implementation NSMutableArray (Weak)
+ (instancetype)weakObjectsHashTable {return [self array];}
- (NSArray *)allObjects {return self;}
- (BOOL)containsObject:(id)v {for(id n in self)if(n==v)return YES;return NO;}
@end
@interface NSString (Glow)
- (NSUInteger)hash;
- (BOOL)isEqual:(id)v;
@end
@implementation NSString (Glow)
- (NSUInteger)hash {return 7;}
- (BOOL)isEqual:(id)v {return v==self;}
@end
@interface UIViewController (Owner)
- (UIView *)viewIfLoaded;
@end
@implementation UIViewController (Owner)
- (UIView *)viewIfLoaded {return self;}
@end
@interface CCPConnectionTile (Kind)
- (int)kind;
@end
@implementation CCPConnectionTile (Kind)
- (int)kind {return self.accessibilityTraits;}
@end
CLASS(CCUIContentModuleContainerView,UIView)
CLASS(CCUIContentModuleContentContainerView,UIView)
@interface NSThread:NSObject
+ (BOOL)isMainThread;
@end
@implementation NSThread
+ (BOOL)isMainThread {return YES;}
@end
static void (^job)(void);
#define dispatch_get_main_queue() 0
static void dispatch_async(int unused,void (^work)(void)) {assert(!job);job=work;}
static void flush(void) {if(job){void (^f)(void)=job;job=NULL;f();}}
static BOOL master,on,custom;
static int width,count,adds,style,creations;
static int CCGSelection(id p){return style;}
static CGFloat radius;
static UIView *grid,*rootTile,*splitTile,*held,*group[3];
static NSArray *parts;
static NSDictionary *CCActive(void) {return grid;}
static BOOL CCFlag(id p,NSString *key){
    return !strcmp(key.UTF8String,"master")?master:(!strcmp(key.UTF8String,"enabled")?on:custom);
}
static double CCNumber(id v,int normal,int low,int high) {return radius;}
static int CCGThickness(id p){return width;}
static UIView *CCPVisibleModuleCollection(void){return grid;}
static BOOL CCExpanded(id v){return v==held;}
static NSArray *CCPSplitGlowTiles(UIView *v){return v==splitTile?parts:nil;}
static BOOL CCPGroupedView(UIView *v){return v==group[0]||v==group[1]||v==group[2];}
static UIView *CCPGlowRow(UIView *v,CGSize *size,CGFloat *top,CGFloat *r){
    *size=(CGSize){172,264};*r=19;*top=(v==group[0]?0:v==group[1]?88:176);return v;
}
static UIView *CCPAnimationHost(UIView *tile){return tile==rootTile?tile.subviews.lastObject:nil;}
static CGSize metrics={80,80};
static BOOL listening;
static int unitCalls;
static CGSize CCPGlowUnit(UIView *v) {unitCalls++;return metrics;}
static void CCPGlowObserveWindows(BOOL active) {listening=active;}
static BOOL CCGAttach(UIView *v,CGRect b,CGSize full,CGFloat top,CGFloat r,int n,double phase,BOOL continuous,int actual){
    assert(style==actual && actual>=0 && actual<CCGStyleCount);
    assert(!v.hidden && v.window && n==width && master && on);
    assert(v!=rootTile && (v!=splitTile||!parts));
    if(CCPGroupedView(v))assert(full.height==264 && phase==.34 && top==88*(v==group[0]?0:v==group[1]?1:2));
    else if(custom)assert(r==radius);
    assert(CCGMake(full.width,full.height,r,n).samples);
    BOOL fresh=!v.selected;
    if(fresh){count++;creations++;}
    v.selected=YES;adds++;return fresh;
}
static void CCGRemove(UIView *v){assert(v.selected);v.selected=NO;count--;}
#undef kCACornerCurveContinuous
#define kCACornerCurveContinuous @"continuous"
#define CGRectGetMinX(r) ((r).x)
#define CGRectGetMinY(r) ((r).y)
CLASS(CCUIContentModuleBackgroundView,UIView)
#include "src/Common/Surface55.h"
#include "src/Common/GlowCell56.h"
#define CACurrentMediaTime() 301.5
static void CCGSetThermal(UIView *v,BOOL hot,double now){assert(v.selected);}
static int transactionDepth,transactions;
@interface CATransaction:NSObject
+ (void)begin;
+ (void)setDisableActions:(BOOL)value;
+ (void)commit;
@end
@implementation CATransaction
+ (void)begin {assert(transactionDepth++==0);transactions++;}
+ (void)setDisableActions:(BOOL)value {assert(value && transactionDepth==1);}
+ (void)commit {assert(--transactionDepth==0);}
@end
static double seenAlpha,seenDuration;
static int updates;
static void CCGSetPresentation(UIView *v,double target,double duration) {
    assert(transactionDepth==1);
    assert(v.window && v.bounds.size.width>0 && v.bounds.size.height>0);
    assert(v.selected && isfinite(target) && target>=0 && target<=1);
    seenAlpha=target;seenDuration=duration;updates++;
}
static int captureCalls;
static void CCGCaptureChanged(UIView *v,BOOL captured) {
    assert(transactionDepth==1 && v.selected);captureCalls++;
}
static BOOL isBackgrounded;
#define UIApplicationStateBackground 2
@interface UIApplication:NSObject
+(UIApplication *)sharedApplication;
-(NSUInteger)applicationState;
@end
@implementation UIApplication
+(UIApplication *)sharedApplication{static UIApplication *app;if(!app)app=[self new];return app;}
-(NSUInteger)applicationState{return isBackgrounded?UIApplicationStateBackground:0;}
@end

#include "logic.inc"
static UIView *make(Class c, UIView *parent,int x,int y){
    UIView *v=[c new];v.window=grid.window;v.layer.bounds=CGRectMake(0,0,x*92-12,y*92-12);
    if(parent)[parent add:v];return v;
}
int main(void){
    UIViewController *owner=[UIViewController new];grid=[UIView new];grid.window=owner;
    [owner add:grid];
    int shapes[][2]={{1,1},{2,1},{2,3},{4,1},{1,3},{3,1},{3,2},{3,3},{1,2},{2,2}};
    for(int i=0;i<10;i++){
        UIView *v=make(CCUIContentModuleContainerView.class,grid,shapes[i][0],shapes[i][1]);
        make(CCUIContentModuleContentContainerView.class,v,shapes[i][0],shapes[i][1]);
        if(!i)rootTile=v;
        if(i==3)splitTile=v;
    }
    UIView *fallback=make(CCUIContentModuleContentContainerView.class,grid,1,1);
    for(int i=0;i<3;i++){group[i]=make(CCUIContentModuleContainerView.class,grid,2,1);group[i].layer.bounds=CGRectMake(0,0,172,88);}
    UIView *host=rootTile.subviews.lastObject;
    UIView *material=make(CCUIContentModuleBackgroundView.class,host,1,1);
    material.layer.bounds=CGRectMake(1,1,78,78);material.layer.cornerRadius=13;
    material.layer.cornerCurve=kCACornerCurveContinuous;
    rootTile.layer.cornerRadius=22;
    resolveTypes();
    CCGFace f={0};findFace(rootTile,host,5,&f,nil);
    assert(f.score==6 && f.radius==13 && f.continuous && f.box.size.width==78);
    material.layer.bounds=CGRectMake(0,0,44,44);
    f=(CCGFace){0};findFace(rootTile,host,5,&f,nil);
    assert(f.radius==22 && f.box.size.width==80 && !f.continuous);
    material.hidden=YES;
    UIView *icon=make(CCUIButtonModuleView.class,host,1,1);
    icon.layer.bounds=CGRectMake(0,0,40,40);
    UIView *button=make(CCUIButtonModuleView.class,host,1,1);
    button.layer.bounds=CGRectMake(1,0,80,80);
    assert(singleChoice(host).view==host);
    button.layer.bounds=CGRectMake(.25,.25,79.5,79.5);
    CCGFace adjusted={host.bounds,18,YES,0};
    assert(singleHost(host,&adjusted,singleChoice(host))==button && adjusted.box.size.width==79.5 && adjusted.box.x==.25);
    button.layer.bounds=host.bounds;
    assert(singleChoice(host).view==button);
    CCPGlowPresent(owner);flush();assert(count==0);
    on=YES;CCPGlowPreferences();flush();assert(count==0);
    master=YES;width=2;CCPGlowPreferences();flush();assert(count==14);
    held=fallback;CCPGlowLayout();flush();assert(!held.selected && count==13);held=nil;
    parts=[NSArray array];
    for(int i=0;i<6;i++){
        UIView *v=make(CCPConnectionTile.class,splitTile,1+(i%2),1);v.accessibilityTraits=i;
        [parts addObject:v];
    }
    for(int choice=0;choice<CCGStyleCount;choice++)for(int mask=0;mask<64;mask++){
        style=choice;
        for(int i=0;i<6;i++) [(UIView *)[parts at:i] setHidden:!(mask&(1<<i))];
        custom=mask%2;radius=mask%39;width=1+mask%5;
        CCPGlowLayout();CCPGlowLayout();CCPGlowLayout();flush();
        assert(!splitTile.selected && count==13+__builtin_popcount(mask));
        assert(mounted.count==count);
        int made=creations, prior=updates, total=count;
        CCPGlowLayout();CCPGlowExpanded(YES);flush();
        assert(!seenAlpha && count==total && updates==prior+total && !job);
        CCPGlowExpanded(NO);assert(!job && seenAlpha==1 && seenDuration==.08);
        assert(count==13+__builtin_popcount(mask) && creations==made);
    }
    parts=nil;CCPGlowLayout();flush();assert(count==14);
    CCPGlowLayout();on=NO;CCPGlowPreferences();flush();assert(!count);
    on=YES;
    CCPGlowDismiss();
    UIViewController *other=[UIViewController new];
    for(int c=0;c<CCGStyleCount;c++){
        style=c;
        CCPGlowOpening(owner,YES,.04);flush();
        assert(count==14 && button.selected && !host.selected && !icon.selected && !seenAlpha);
        int before=adds;
        int prior=transactions,steps=updates,queries=unitCalls;
        assert(mounted.count==14 && listening);
        for(int i=0;i<=1000;i++)CCPGlowProgress(owner,i/1000.);
        assert(transactions-prior==740 && !transactionDepth);
        assert(updates-steps==740*14 && unitCalls==queries);
        assert(adds==before && !job && seenAlpha==1);
        CCPGlowPresent(owner);flush();
        before=adds;
        CCPGlowLayout();assert(job);
        CCPGlowClosing(owner);
        assert(seenAlpha==0 && seenDuration==0);
        CCPGlowProgress(owner,.98);CCPGlowProgress(owner,1);
        assert(!seenDuration);
        int saved=updates;
        if(c%2) CCPGlowProgress(owner,0);else CCPGlowGridVisibility(owner,.005);
        assert(!seenDuration && !seenAlpha && updates==saved);
        CCPGlowProgress(owner,0);CCPGlowGridVisibility(owner,0);
        assert(updates==saved);
        CCPGlowLayout();flush();assert(adds==before && !seenAlpha);
        CCPGlowOpening(owner,YES,NAN);flush();assert(!seenAlpha);
        CCPGlowProgress(owner,1);assert(!seenAlpha);
        CCPGlowPresent(owner);flush();
        CCPGlowProgress(owner,.5);assert(fabs(seenAlpha-.5)<1e-6);
        CCPGlowClosing(owner);
        CCPGlowProgress(owner,.15);assert(seenAlpha<.01);
        CCPGlowProgress(owner,.8);assert(!seenAlpha);
        CCPGlowPresent(owner);flush();assert(seenAlpha==1 && count==14);
        CCPGlowClosing(owner);assert(!seenAlpha && !seenDuration);
        int u=updates;
        CCPGlowProgress(other,.35);assert(u==updates);
        CCPGlowDismiss();CCPGlowProgress(owner,.35);flush();
        assert(!count && updates==u);
    }
    puts("PASS 1x1 surface selection, 7007 native samples without remounting, pending layout at close, cancellation, immediate dismissal");
    for(int s=0;s<7;s++) {
        style=s;
        CCPGlowOpening(owner,YES,0);flush();
        assert(!seenAlpha && count==14 && listening);
        CCPGlowProgress(owner,.51);assert(seenAlpha>.5 && seenDuration==0);
        CCPGlowPresent(owner);flush();
        int heldCreations=creations;
        int was=captureCalls, units=unitCalls;
        CCPGlowCapture(YES);CCPGlowCapture(NO);
        assert(captureCalls==was+2*count && !job && units==unitCalls && heldCreations==creations);
        CCPGlowZoom(host,YES);assert(!seenAlpha);
        CCPGlowSheet(owner,YES);
        CCPGlowSheet(other,NO);assert(!seenAlpha);
        CCPGlowZoom(host,NO);assert(!seenAlpha);
        CCPGlowSheet(owner,NO);assert(seenAlpha==1 && creations==heldCreations);
        CCPGlowZoom(host,YES);CCPGlowZoom(host,NO);
        assert(seenAlpha==1 && creations==heldCreations);
        int initial=updates;
        CCPGlowGridVisibility(owner,.5);assert(fabs(seenAlpha-.5)<1e-6);
        CCPGlowProgress(owner,1);assert(fabs(seenAlpha-.5)<1e-6);
        CCPGlowGridVisibility(owner,0);assert(seenAlpha==0);
        CCPGlowGridVisibility(other,1);assert(seenAlpha==0);
        CCPGlowGridVisibility(owner,1);assert(seenAlpha==1);
        CCPGlowProgress(owner,.48);
        double native=seenAlpha;
        CCPGlowGridVisibility(owner,.08);assert(seenAlpha==native);
        CCPGlowProgress(owner,1);assert(seenAlpha==1);
        initial=updates;
        CCPGlowClosing(owner);assert(updates==initial+count && !seenAlpha);
        CCPGlowProgress(owner,.7);assert(seenAlpha<1 && !seenDuration);
        CCPGlowProgress(owner,0);assert(!seenAlpha && !seenDuration);
        CCPGlowProgress(owner,1);assert(!seenAlpha);
        CCPGlowProgress(owner,.28);assert(!seenAlpha);
        CCPGlowPresent(owner);flush();
        CCPGlowEdge(owner,.4,NO);assert(seenAlpha==.4);
        CCPGlowProgress(owner,.94);assert(seenAlpha==.4);
        CCPGlowEdge(owner,0,NO);CCPGlowProgress(owner,1);assert(!seenAlpha);
        CCPGlowEdge(owner,1,YES);assert(seenAlpha==1 && seenDuration>0);
        CCPGlowLayout();int beforeLanding=unitCalls;CCPGlowLanding();flush();
        assert(unitCalls==beforeLanding+1);
        CCPGlowVisibility(other,YES);assert(count==14);
        CCPGlowLayout();assert(job);
        CCPGlowVisibility(nil,YES);assert(!count && !mounted.count);flush();
        assert(!count && !job);
        int before=adds;
        for(int i=0;i<500;i++){CCPGlowProgress(owner,(i%60)/60.);CCPGlowLayout();}
        assert(!job && before==adds);
        CCPGlowVisibility(nil,NO);flush();assert(count==14);
        owner.hidden=YES;
        CCPGlowVisibility(owner,YES);assert(!count);
        CCPGlowLayout();flush();assert(!count);
        owner.hidden=NO;
        CCPGlowVisibility(owner,NO);flush();assert(count==14);
        CCPGlowClosing(owner);
        CCPGlowVisibility(owner,YES);CCPGlowVisibility(owner,NO);flush();
        assert(!count && !job);
        CCPGlowDismiss();assert(!listening && !mounted);
        CCPGlowVisibility(owner,NO);flush();assert(!count);
    }
    puts("PASS all seven styles, hidden window, unrelated window, background, 3500 suppressed callbacks, matching foreground, observer removal");
    for(int i=0;i<1000;i++){
        style=i%CCGStyleCount;CCPGlowPresent(owner);if(i%2){flush();assert(count==14);}
        CCPGlowDismiss();flush();assert(!count);
    }
    printf("PASS module host routing, native and fallback containers, 7 styles x 64 visibility masks, 3 grouped rows, expansion, 1000 presentation/dismiss cycles, %d simulated attachments\n",adds);
}
