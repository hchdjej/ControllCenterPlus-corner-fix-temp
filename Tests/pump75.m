#include "runtime.inc"
#include "../Common/CCPMContinuity75.h"
#include "../Common/CCPMFramePolicy.h"
typedef id CMSampleBufferRef;
static double tick,delay;
static unsigned requests,failures,accepted,flushes;
static BOOL ready;
static unsigned resumed;
static void CCPMResumeFrame93(id frame) {assert(frame);resumed++;}
#define CACurrentMediaTime() tick
#define dispatch_after(t,q,job) do{assert(!count);delay=wait;later(job);}while(0)
#define dispatch_async(q,job) do{(job)();}while(0)
#define atomic_load(p) (*(p))
enum { AVQueuedSampleBufferRenderingStatusFailed=2,AVQueuedSampleBufferRenderingStatusRendering=1 };
__attribute__((objc_root_class))
@interface AVSampleBufferDisplayLayer { Class isa; }
-(id)superlayer;
-(int)status;
-(BOOL)requiresFlushToResumeDecoding;
-(BOOL)readyForMoreMediaData;
-(void)flush;
-(void)enqueueSampleBuffer:(id)frame;
@end
@implementation AVSampleBufferDisplayLayer
-(id)superlayer{return self;}
-(int)status{return 1;}
-(BOOL)requiresFlushToResumeDecoding{return NO;}
-(BOOL)readyForMoreMediaData{return ready;}
-(void)flush{flushes++;}
-(void)enqueueSampleBuffer:(id)frame{assert(ready&&frame==self);accepted++;}
@end
@interface CCPMFramePump : AVSampleBufferDisplayLayer {
@public
    BOOL _stopped,_detached,_realign,_shown;
    AVSampleBufferDisplayLayer *_layer;
    void (^_event)(CCPMFramePump *,BOOL);
    double _started,_last,_heldPTS,_position;
    unsigned _submitted,_misses;
    id _held;
    CCPMSinkState _sink;
    CCPMFrameClock _clock;
}
- (void)submit:(id)frame at:(double)pts;
@end
@implementation CCPMFramePump
- (void)decode { requests++; }
- (void)fail { failures++;_stopped=YES; }
#include "pump.inc"
@end
static CCPMFramePump *create(void) {
    assert(!count);
    accepted=flushes=requests=failures=0;
    ready=NO;tick=10;
    CCPMFramePump *p=class_createInstance(objc_getClass("CCPMFramePump"),0);
    p->_layer=p;p->_started=tick;return p;
}
int main(void) {
    unsigned total=0;
    for(int n=0;n<10000;n++){
        CCPMFramePump *p=create();
        [p submit:p at:1.5];
        // Surface returns at +100 ms. Legacy producer follows a 30 fps clock.
        for(unsigned i=1;i<=8 && !ready;i++){
#if NEW
            assert(count==1&&requests==0&&accepted==0);
            tick+=delay;ready=(tick>=10.09999);drain();
#else
            assert(requests==i&&!count);
            tick=10.+i/30.;ready=(i==3);
            [p submit:p at:1.5+i/30.];
#endif
        }
        assert(ready&&accepted==1&&!count&&!failures&&!flushes);
        total+=requests-1;
#if NEW
        assert(p->_position==1.5&&p->_clock.due==tick);
        [p setDetached:YES];[p submit:p at:1.6];
        assert(!count&&requests==1&&p->_held==p);
        tick+=.08;[p setDetached:NO];
        assert(!p->_held&&requests==2&&accepted==2&&p->_clock.due==tick);
        ready=NO;[p submit:p at:1.65];
        p->_stopped=YES;ready=YES;drain();
        assert(!count&&requests==2&&accepted==2&&!failures);
#endif
        object_dispose(p);
    }
    assert(total==(NEW?0:30000));
    assert(!resumed || resumed==20000);
    printf("PASS version=%d 10000 busy periods of 100 ms at nominal 30 fps. Decode requests while blocked=%u, recovered=10000.\n",NEW?75:74,total);
#if NEW
    CCPMFramePump *p=create();[p submit:p at:0];
    unsigned tries=0;
    while(count){tick+=delay;drain();assert(++tries<=18);}
    assert(failures==1&&flushes==2&&!accepted&&!requests);
    object_dispose(p);
    printf("PASS 10000 detach/reattach cycles and cancelled callbacks. Long stall ends after %u retries, two flushes and one failure callback.\n",tries);
#endif
}
