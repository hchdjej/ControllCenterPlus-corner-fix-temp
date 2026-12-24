#include <objc/runtime.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <assert.h>
#include "../Common/MusicBackgroundPolicy.h"
typedef unsigned long NSUInteger;
typedef void (^Job)(void);
static id arena[100],picture,standard,small;
@class Stub;static Stub *queue;
static unsigned objects,starts;
static BOOL attached,captured,power,heat,reduce,valid;
void *_NSConcreteStackBlock[32],*_NSConcreteGlobalBlock[32];
void _Block_object_assign(void *d,const void *o,int f){abort();}
void _Block_object_dispose(const void *o,int f){abort();}
struct block {void *isa;int flags,reserved;void *invoke;struct {unsigned long reserved,size;} *desc;};
static Job copyBlock(Job job) {
    struct block *b=(void *)job;
    return memcpy(malloc(b->desc->size),b,b->desc->size);
}
static Job jobs[12],timers[32];static int count,nt;
static void later(Job job){assert(count<12);jobs[count++]=copyBlock(job);}
static void drain(void){assert(count);Job job=jobs[--count];job();free(job);}
static void expire(void){for(int i=0;i<nt;i++){timers[i]();free(timers[i]);}nt=0;}
#define dispatch_after(t,q,job) do{assert(nt<32);timers[nt++]=copyBlock(job);}while(0)
#define CCVID(x) (x)
#define UIAccessibilityIsReduceMotionEnabled() reduce
#include "../Common/CCPMFramePolicy.h"
static double now;
static unsigned running,detaches,returns;
#define CACurrentMediaTime() now
typedef void *dispatch_queue_t;
enum { NSProcessInfoThermalStateSerious=1 };
__attribute__((objc_root_class))
@interface Stub {Class isa;BOOL hiddenFlag,fail,detachedFlag;id urlValue,photo;double t;}
@property BOOL hidden,stalled,detached;
@property(assign) id url,image;
@property double position;
@property(readonly) void (^onDisplay)(BOOL);
@property(readonly) int thermalState;
+(id)new;
+(Stub*)processInfo;
-(BOOL)isCaptured;
-(BOOL)lowPowerModeEnabled;
-(BOOL)isEqual:(id)v;
-(id)copy;
-(Stub*)screen;
-(Stub*)window;
-(void)stop;
-(void)cancelAllOperations;
-(void)flushAndRemoveImage;
-(void)removeFromSuperlayer;
-(void)didMoveToWindow;
@end
@implementation Stub
@synthesize detached=detachedFlag,hidden=hiddenFlag,url=urlValue,image=photo,stalled=fail,position=t;
+(id)new{assert(objects<100);return arena[objects++]=class_createInstance(self,0);}
+(Stub*)processInfo{return queue;}
-(BOOL)isCaptured{return captured;}
-(BOOL)lowPowerModeEnabled{return power;}
-(int)thermalState{return heat;}
-(BOOL)isEqual:(id)v{return self==v;}
-(id)copy{return self;}
-(Stub*)screen{return self;}
-(Stub*)window{return attached?self:nil;}
-(void (^)(BOOL))onDisplay{return NULL;}
-(void)stop{assert(running==1);--running;}
-(void)cancelAllOperations{}
-(void)flushAndRemoveImage{}
-(void)removeFromSuperlayer{}
-(void)didMoveToWindow{}
@end
typedef Stub UIImageView,UIView,AVSampleBufferDisplayLayer,CCPMFramePump,NSURL,NSString,NSOperationQueue;
#define NSProcessInfo Stub
#include "life.inc"
#define show() [v present:YES hasSong:NO]
#define moving(file) assert(!v.hidden && v->_pump.url==(file) && running==1 && v->_still.hidden)
int main(void){
 for(int j=0;j<10000;j++){
    now=100+j;
    standard=[Stub new];small=[Stub new];picture=[Stub new];queue=[Stub new];
    id video=[Stub new];
    CCPMBackgroundView *v=[CCPMBackgroundView new];v->_still=[Stub new];v.hidden=YES;
    attached=captured=power=heat=reduce=NO;valid=YES;
    [v configureToken:video hideForSong:NO];show();assert(!count && v.hidden);
    attached=YES;[v didMoveToWindow];assert(count==1);
    [v configureToken:picture hideForSong:NO];show();drain();drain();
    assert(v->_still.image==picture && !v.hidden && !count && !running);
    [v configureToken:video hideForSong:NO];show();drain();
    captured=YES;show();drain();valid=NO;drain();valid=YES;moving(small);
    v->_pump.position=j/617.;captured=NO;show();drain();moving(standard);assert(v->_pump.position==j/617.);
    unsigned n=starts;for(int k=0;k<50;k++)show();assert(n==starts&&!count);
    for(int i=0;i<6;i++){
        attached=NO;[v didMoveToWindow];assert(v->_pump.detached && running==1);detaches++;
        show();assert(v->_pump.detached && running==1); // metadata update during window move
        attached=YES;[v didMoveToWindow];expire();moving(standard);
        assert(!v->_pump.detached && n==starts && v->_pump.position==j/617.);returns++;
    }
    attached=NO;[v didMoveToWindow];assert(v->_pump.detached);expire();assert(v.hidden&&!running);
    attached=YES;[v didMoveToWindow];if(count)drain();if(count)drain();moving(standard);assert(n+1==starts);
    [v configureToken:video hideForSong:YES];[v present:YES hasSong:YES];
    assert(v.hidden&&!running);expire();assert(!v->_pump&&!v->_still.image);
    power=YES;show();drain();drain();moving(small);
    heat=YES;show();assert(!running&&!v.hidden);
    heat=power=NO;reduce=YES;show();assert(!running&&!count);
    reduce=NO;show();valid=NO;drain();drain();
    assert(!v.hidden && !running && !count);show();assert(!count);
    valid=YES;now+=.40;show();drain();moving(standard);
    v->_pump.stalled=YES;show();drain();moving(small);
    captured=YES;show();moving(small);
    attached=NO;[v didMoveToWindow];assert(v->_pump.detached);
    [v present:NO hasSong:NO];assert(!running);expire();attached=YES;[v didMoveToWindow];show();drain();assert(count==1);
    [v invalidate];drain();expire();
    assert(!v->_still.image && v.hidden && !running && !count);
    while(objects)object_dispose(arena[--objects]);
 }
 printf("PASS %u transient window transfers, %u resumptions without reader restart.\n",detaches,returns);
 printf("PASS 10000 mocked background sessions, %u reader starts. No concurrent readers, stale deliveries rejected, position preserved, capture, close, failure, stall and retry.\n",starts);
}
