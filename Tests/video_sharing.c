// Verify that every visible instance of the same video receives a frame
// even when it follows a different clip that has exhausted the budget.
#include "../Common/VideoGeometry.h"
#include "../Common/VideoPolicy.h"
#include <assert.h>
#include <stdio.h>
int main(void) {
    unsigned count=0;
    for(int flags=0;flags<32;flags++) for(int focus=0;focus<CCVCount;focus++)
    for(int groups=1;groups<=CCVCount;groups++) for(int hidden=-1;hidden<CCVCount;hidden++) {
        CCVEnvironment env={flags&1,flags&2,flags&4,flags&8,flags&16};
        int limit=!(flags&1) || (flags&24)?0:4;
        int sources[CCVCount]={0},running=0;
        CCVAction assigned[CCVCount]={CCVHide};
        for (int rank=0;rank<CCVCount;rank++) {
            int i=CCVSlotAt(rank,focus,CCVCount);
            int key=i%groups;
            CCVAction a=CCVDecide(env,i,true,i!=hidden,true,true,sources[key],running);
            if (a==CCVPlay) { assert(!sources[key]);sources[key]=1;running++; }
            if (a==CCVShare) assert(sources[key]);
            assigned[i]=a;
        }
        assert(running<=limit);
        if (limit && hidden!=0) assert(assigned[0]==CCVPlay);
        if (limit>=2 && focus && focus!=hidden) {
            assert(assigned[focus]==(hidden!=0 && focus%groups==0?CCVShare:CCVPlay));
        }
        for (int i=0;i<CCVCount;i++) {
            if (!env.presented || i==hidden) { assert(assigned[i]==CCVHide);continue; }
            if (sources[i%groups]) assert(assigned[i]==CCVShare || assigned[i]==CCVPlay);
            else { assert(assigned[i]==CCVStill);assert(running==limit); }
        }
        count++;
    }
    printf("PASS %u clip-sharing configurations, 64 targets, expansion priority, hidden rows and 32 power/capture states\n",count);
}
