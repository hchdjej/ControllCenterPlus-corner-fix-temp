#include "Tint35/mocks.h"
#include "src/Common/VideoPanel117.h"
typedef double CFTimeInterval;
@interface NSThread:NSObject
+(BOOL)isMainThread;
@end
@implementation NSThread
+(BOOL)isMainThread {return YES;}
@end
@interface CATransaction:NSObject
+(void)begin;
+(void)commit;
+(void)setDisableActions:(BOOL)v;
@end
@implementation CATransaction
+(void)begin{}
+(void)commit{}
+(void)setDisableActions:(BOOL)v{assert(v);}
@end
@interface Stub117:UIViewController {UIView *_cover; CALayer *_base;}
@property(assign) UIView *cover;
@property(assign) CALayer *base;
-(Stub117*)transitionCoordinator;
-(BOOL)isInteractive;
-(Stub117*)stream;
-(void)resumeIfParked;
-(BOOL)closingPan;
@end
@implementation Stub117
@synthesize cover=_cover,base=_base;
-(Stub117*)transitionCoordinator{return self;}
-(BOOL)isInteractive{return NO;}
-(Stub117*)stream{return self;}
-(void)resumeIfParked{}
-(BOOL)closingPan{return NO;}
@end
typedef Stub117 CCVSurface;
static Stub117 *surfaces[1],*currentController,*root,*mockEvents;
#define events mockEvents
static CCVTransition flow;
static CCVPanel117 panelExit;
static CCVFadeHistory panelHistory;
static BOOL choice[4]={YES},configured=YES,remoteVolume,nativeSheet,expandedSlot,panelClock,motionLink;
static BOOL nativeProgress,awaitingDismissal,haveProgress;
static double time117,rows,motionUntil,rawProgress,exitHeartbeat113;
static unsigned openingStep113;
static NSMutableArray *splitProfiles113;
static struct { BOOL held; } volumeExit;
static double CACurrentMediaTime(void){return time117;}
static double gridOpacity(void){return rows;}
static void sampleMotion(BOOL on){motionLink=on;}
static void CCPGlowGridVisibility(id controller,CGFloat a){}
static void releaseVolumeExit(BOOL returning){volumeExit.held=NO;}
static void checkVolumeExit(void){}
static void beginVolumeExit(void){volumeExit.held=YES;}
static void schedule(void){}
#define CCVSplitMask113() 0
@interface CCVStream:Stub117
-(unsigned)sinks;
@end
@interface Streams117:NSObject
-(NSMutableArray*)allValues;
@end
static Streams117 *streams;
#include "panel.inc"
int main(void){
    currentController=root=[Stub117 new];
    Stub117 *old=[Stub117 new];
    Stub117 *s=surfaces[0]=[Stub117 new];
    s.cover=[UIView new]; [root add:s.cover]; s.base=[CALayer layer];
    choice[3]=YES;
    for(int video=0;video<2;video++) for(int hz=30;hz<=120;hz+=30){
        panelClock=video;
        for(int cycle=0;cycle<3;cycle++) {
            flow.phase=CCVOpening; panelExit=(CCVPanel117){0};
            haveProgress=NO;motionLink=YES;
            CCVProgressChanged(root,0);followPanel();
            assert(s.cover.alpha==1 && s.base.opacity==1);
            flow.phase=CCVPresented;haveProgress=NO;
            CCVProgressChanged(root,0);
            assert(!volumeExit.held);
            for(int f=0;f<2*hz;f++){
                time117=(double)f/hz;rows=f<hz/4?0:1;
                CCVSystemBegin116(old,NO);
                CCVSystemExit116(root,0,NO);
                CCVSystemExit116(root,.15,YES);
                CCVProgressChanged(root,0);followPanel();
                assert(s.cover.alpha==1 && s.base.opacity==1);
            }
            nativeSheet=YES;CCVSystemBegin116(root,NO);nativeSheet=NO;
            assert(!panelExit.tracking);
            CCVSystemBegin116(root,YES);
            CCVSystemExit116(root,.5,YES);followPanel();
            assert(s.base.opacity==.5 && s.cover.alpha==1);
            CCVSystemReturn116(root);followPanel();
            assert(s.base.opacity==1);
            CCVSystemBegin116(root,NO);
            double start=time117;
            for(int f=0;f<=hz;f++){
                time117=start+(double)f/hz;
                CCVProgressChanged(root,1);
                CCVSystemBegin116(root,NO);followPanel();
                if(f==0) assert(s.base.opacity==1);
                if((double)f/hz>.21) assert(s.base.opacity==0);
            }
            CCVSystemReturn116(root);
            assert(s.base.opacity==1 && !panelExit.tracking);
        }
    }
    puts("PASS Objective-C panel: still/movie, resting zero, stale controller, sheet, cancel, delayed close, repeated opens");
}
