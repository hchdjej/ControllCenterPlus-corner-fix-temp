#include <objc/runtime.h>
#include <assert.h>
#include <stdio.h>
#include "../Common/CCPMContinuity75.h"
enum { UIEventTypeTouches=0 };
static unsigned sends[3],scrubs,cancels;
static BOOL picking,onscreen=YES;
__attribute__((objc_root_class))
@interface Stub { Class isa; @public int tag;BOOL tracking,hidden,disabled; }
- (BOOL)tracking;
- (BOOL)hidden;
- (BOOL)enabled;
- (BOOL)selecting;
- (int)tag;
- (int)type;
- (Stub *)allTouches;
- (int)count;
- (Stub *)window;
- (void)cancelTrackingWithEvent:(id)e;
- (void)abortScrub;
- (void)togglePlay;
- (void)previous;
- (void)next;
@end
@implementation Stub
- (int)tag {return tag;}
- (BOOL)tracking {return tracking;}
- (BOOL)hidden {return hidden;}
- (BOOL)enabled {return !disabled;}
- (BOOL)selecting {return picking;}
- (int)type {return UIEventTypeTouches;}
- (Stub *)allTouches {return self;}
- (int)count {return 1;}
- (Stub *)window {return self;}
- (void)cancelTrackingWithEvent:(id)e {assert(tracking);tracking=NO;cancels++;}
- (void)abortScrub {scrubs++;}
- (void)togglePlay {sends[1]++;}
- (void)previous {sends[0]++;}
- (void)next {sends[2]++;}
@end
typedef Stub CCPMTransport,UIEvent;
@interface Panel:Stub {
@public
    BOOL _visible,_effectsParked,_backgroundSuppressed;
    struct {BOOL moving;} _expansion;
    Stub *_buttons[3],*_track,*_outputs,*_player;
    CCPMPressGate _presses;
}
@end
@implementation Panel
- (BOOL)panelOnScreen {return onscreen;}
#include "handlers.inc"
@end
int main(void) {
    Panel *p=class_createInstance(objc_getClass("Panel"),0);
    p->_visible=YES;p->_track=p->_outputs=p->_player=p;
    for(int i=0;i<3;i++){
        p->_buttons[i]=class_createInstance(objc_getClass("Stub"),0);
        p->_buttons[i]->tag=i;
    }
    for(int j=0;j<10000;j++)for(int i=0;i<3;i++){
        Stub *b=p->_buttons[i];
        unsigned before=scrubs;
        [p command:b event:p];
        [p startPress:b];[p cancelPress:b];[p command:b event:p];
        [p startPress:b];b->tracking=YES;
        [p cancelTransportTouches];[p command:b event:p];
        assert(!b->tracking&&scrubs==before);
        BOOL *states[]={&p->_effectsParked,&p->_backgroundSuppressed,&p->_expansion.moving,
            &b->hidden,&b->disabled,&picking,&onscreen,&p->_visible};
        for(int k=0;k<8;k++){
            BOOL prior=*states[k];
            [p startPress:b];*states[k]=!prior;
            [p command:b event:p];[p command:b event:nil];
            [p startPress:b];*states[k]=prior;[p command:b event:p];
            assert(scrubs==before);
        }
        [p startPress:b];[p command:b event:p];[p command:b event:p];
        assert(scrubs==before+1);[p command:b event:nil];assert(scrubs==before+2);
        assert(sends[i]==2*(j+1));
    }
    assert(scrubs==60000&&cancels==30000);
    for(int i=0;i<3;i++)object_dispose(p->_buttons[i]);
    object_dispose(p);
    puts("PASS real button handlers with 30000 interrupted presses, 30000 taps, 30000 non-touch activations, duplicates, cancels and eight blocked states. No unexpected commands.");
}
