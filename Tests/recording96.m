#include "time.inc"
static double now,last;
#define CACurrentMediaTime() now
static unsigned created,draws,stops,rests;
@class NSTimer;
typedef void (^Tick)(NSTimer *);
@interface NSTimer:Stub {
    Tick tick;
    BOOL live;
}
+(instancetype)timerWithTimeInterval:(double)d repeats:(BOOL)repeat block:(Tick)b;
-(BOOL)valid;
-(void)invalidate;
-(void)fire;
@end
@implementation NSTimer
+(instancetype)timerWithTimeInterval:(double)d repeats:(BOOL)repeat block:(Tick)b {
    assert(d>0 && repeat);created++;
    NSTimer *t=[NSTimer new];t->tick=hold(b);t->live=YES;return t;
}
-(BOOL)valid {return live;}
-(void)invalidate {if(live)stops++;live=NO;}
-(void)fire {if(live)tick(self);}
-(void)dispose {assert(!live);free(tick);object_dispose(self);}
@end
#define NSRunLoopCommonModes 0
@interface NSRunLoop:Stub
+(NSRunLoop *)mainRunLoop;
-(void)addTimer:(NSTimer *)t forMode:(int)m;
@end
@implementation NSRunLoop
+(NSRunLoop *)mainRunLoop {return nil;}
-(void)addTimer:(NSTimer *)t forMode:(int)m {}
@end
@interface CCPMButtonArt:Stub
+(void)stopOn:(UIImageView *)v;
-(void)showCaptureFrame96:(UIImageView *)v elapsed:(double)t rate:(unsigned)fps;
@end
@implementation CCPMButtonArt
+(void)stopOn:(UIImageView *)v {}
-(void)showCaptureFrame96:(UIImageView *)v elapsed:(double)t rate:(unsigned)fps {
    assert(t>=last && (fps==8 || fps==12));last=t;draws++;
}
@end
@interface CCPMusicPanel:Stub {
@public
    BOOL _visible,_effectsParked,_backgroundSuppressed;
    struct {int mode;} _idle;
    UIImageView *_cover;
    CCPMButtonArt *_coverArt94;
    unsigned _coverPace94;
    double _captureStart96;
    NSTimer *_captureClock96;
}
-(void)renderCover94;
@end
@implementation CCPMusicPanel
#include "methods.inc"
-(void)renderCover94 {rests++;[self stopCapture96];}
@end
int main(void) {
    CCPMusicPanel *p=[CCPMusicPanel new];
    p->_cover=[UIImageView new];p->_coverArt94=[CCPMButtonArt new];
    for(int i=0;i<7000;i++) {
        p->_visible=connected=recording=YES;
        reduce=p->_backgroundSuppressed=p->_effectsParked=NO;
        p->_idle.mode=CCPMNowPlaying;last=0;
        [p recordCover96:12];
        NSTimer *normal=p->_captureClock96;
        for(int j=0;j<12;j++){now+=1./12;[p recordCover96:12];[normal fire];}
        assert(p->_captureClock96==normal && last>.99);
        [p recordCover96:8];[normal dispose];
        NSTimer *hot=p->_captureClock96;
        now+=.25;[hot fire];assert(last>1.24);
        switch(i%7){
            case 0:connected=NO;break;
            case 1:recording=NO;break;
            case 2:reduce=YES;break;
            case 3:p->_visible=NO;break;
            case 4:p->_effectsParked=YES;break;
            case 5:p->_backgroundSuppressed=YES;break;
            case 6:p->_idle.mode=CCPMIdleEmpty;break;
        }
        [hot fire];[hot dispose];assert(!p->_captureClock96);
    }
    assert(created==14000 && created==stops && rests==2000 && draws==105000);
    puts("PASS 7000 capture cycles, timer reuse, pace changes, detachment, hidden, idle and recording stop");
}
