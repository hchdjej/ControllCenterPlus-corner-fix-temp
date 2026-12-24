#include <assert.h>
#include <stdio.h>
#include "../Common/StackSync.h"

int main(void) {
    CCPStackSync sync={0};
    assert(!CCPStackCanResume(sync));
    // Idle/no-op cases, including a disabled feature at process startup.
    assert(!CCPStackOnReady(&sync));
    assert(CCPStackNeedsApply(true,false,false));
    assert(!CCPStackNeedsApply(true,false,true));
    assert(CCPStackNeedsApply(true,true,true));
    assert(CCPStackNeedsApply(false,false,true));
    unsigned checks=0;
    for (unsigned pass=0;pass<500;pass++) {
        for (unsigned i=0;i<200;i++) {
            bool active=(pass+i)%2;
            uint64_t old=sync.generation;
            uint64_t token=CCPStackRequest(&sync,active);
            assert(!CCPStackCurrent(sync,old,active));
            assert(!CCPStackCurrent(sync,token,!active));
            assert(CCPStackCurrent(sync,token,active));
            assert(!CCPStackCanResume(sync));
            for (unsigned j=0;j<3;j++) {
                assert(CCPStackRetryDelay(&sync)==(150u<<j));
                assert(!CCPStackCanResume(sync));
            }
            assert(!CCPStackRetryDelay(&sync));
            assert(CCPStackResume(&sync));
            assert(!CCPStackResume(&sync));
            if (i%3==0) {
                // ON -> OFF -> ON can have the same target, but a different generation.
                CCPStackRequest(&sync,!active);
                CCPStackRequest(&sync,active);
                assert(!CCPStackCurrent(sync,token,active));
            }
            // A module may remain expanded past the retry window.
            if (i%3!=0) {
                uint64_t late=sync.generation;
                assert(CCPStackOnReady(&sync));
                assert(!CCPStackCurrent(sync,late,active));
                assert(CCPStackCurrent(sync,sync.generation,active));
                assert(!CCPStackRetryDelay(&sync));
                uint64_t close=sync.generation;
                CCPStackRequest(&sync,!active);
                assert(!CCPStackCurrent(sync,close,active));
                assert(!CCPStackOnReady(&sync));
            }
            sync.pending=false;
            assert(!CCPStackOnReady(&sync));
            assert(!CCPStackCurrent(sync,sync.generation,active));
            checks++;
        }
    }
    printf("PASS %u request/retry sequences\n",checks);
}
