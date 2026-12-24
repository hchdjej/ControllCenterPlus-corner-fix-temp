#include "../Common/StackSync.h"
#include <assert.h>
#include <stdio.h>
// Exercise every length-8 interleaving of on, off, retry, collapse,
// presentation and completion. Check generation ownership independently.
static unsigned paths;
static void run(int left,CCPStackSync s,uint64_t old,bool wanted) {
    if (!left) { ++paths;return; }
    for (int step=0;step<7;++step) {
        CCPStackSync next=s;
        bool w=wanted;
        uint64_t prev=old;
        if (step<=1) {
            w=step;
            prev=s.generation;
            assert(CCPStackRequest(&next,w)==prev+1);
            assert(next.pending&&next.attempts==0);
        } else if (step==2 && next.pending) {
            unsigned delay=CCPStackRetryDelay(&next);
            assert(next.attempts<=5);
            assert(delay==(s.attempts<3?150u<<s.attempts:0));
        } else if (step==3) {
            bool consumed=CCPStackOnReady(&next);
            assert(consumed==(s.pending&&s.attempts>0));
            assert(next.attempts==s.attempts);
            if (consumed) prev=s.generation;
        } else if(step==4 || step==6) {
            bool occupied=step==6;
            bool immediate=!occupied && s.pending && !s.attempts;
            bool resume=!occupied && s.pending && s.attempts==4;
            assert(CCPStackOnPresentation(&next,occupied)==(immediate||resume));
            assert(next.generation==s.generation+immediate);
            assert(next.attempts==s.attempts+resume);
            if (immediate) prev=s.generation;
        } else if(step==5) {
            next.pending=false;
        }
        assert(next.enabled==w);
        assert(!CCPStackCurrent(next,next.generation,!w));
        assert(!CCPStackCurrent(next,prev,w));
        assert(CCPStackCurrent(next,next.generation,w)==next.pending);
        run(left-1,next,prev,w);
    }
}
int main(void) {
    run(8,(CCPStackSync){0},0,false);
    assert(paths==5764801);
    printf("PASS %u interleavings of switch, retry, collapse, presentation and completion.\n",paths);
}
