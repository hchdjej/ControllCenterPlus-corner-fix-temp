// Reuse the measured cadence of an earlier screen recording. The same
// display instants are also tested on nominal 60 and 120 Hz clocks.
// This exercises C state/geometry with late callbacks, not UIKit, IPC or FPS.
#include <stdio.h>
#include "Cadence.h"
#include "../Common/StackSync.h"
#include "../Common/StackPlacement.h"
#include "../Common/StackHealth.h"

static void verifyGrid(CCPStackOrder order,unsigned changed,unsigned turn,bool enabled) {
    CCPGroupPlan plan=CCPEmptyGroup();
    const int items[7]={-1,2,6,0,-1,-1,-1};
    for (size_t i=0;i<7;i++) CCPSelectRow(&plan,CCPStackPosition(order,items[i]),i,(CCSize){2,1});
    assert(CCPCompleteGroup(&plan,enabled,true,7)==enabled);
    if (!enabled) return;
    assert(plan.slot[1]==3 && plan.slot[0]==(changed?2:1) && plan.slot[2]==(changed?1:2));
    assert(!CCPIsMember(plan,0) && !CCPIsMember(plan,4) && !CCPIsMember(plan,5) && !CCPIsMember(plan,6));
    double h=turn?63.5:79.5, gap=turn?11.5:14.25;
    double width=2*h+gap;
    CCRect total={turn?31.5:19.0,47,width,3*h+2*gap};
    double edge=total.y;
    for (int row=0;row<3;row++) {
        CCRect original={total.x,total.y+row*(h+gap),width,h};
        CCRect r=CCPJoinRow(total,original,row,3);
        assert(fabs(r.y-edge)<1e-7 && r.height>44);
        edge=r.y+r.height;
        // A touch in the center of an original control stays in that row.
        assert(original.y+h/2>r.y && original.y+h/2<edge);
    }
    assert(fabs(edge-total.y-total.height)<1e-7);
}
int main(void) {
    const unsigned n=load();
    unsigned count=0, late=0, ready=0;
    for (int hz=0;hz<=120;hz+=60) {
        unsigned limit=hz?(unsigned)(times[n-1]*hz)+1:n;
        for (unsigned first=0;first<limit;first++) {
            double t0=hz?(double)first/hz:times[first];
            if (t0+1.25>times[n-1]) break;
            for (int restart=0;restart<=1;restart++) {
                CCPStackSync state={0};
                CCPStackOrder a={{2,0,6}},b=CCPStackChoose(a,0,6);
                uint64_t start=CCPStackRequest(&state,true);
                double retry=CCPStackRetryDelay(&state)*.001;
                bool toggled=false,again=false,settled=false;
                for (unsigned f=first;f<limit;f++) {
                    double dt=(hz?(double)f/hz:times[f])-t0;
                    if (dt>=.12 && !toggled) {
                        toggled=true;
                        CCPStackRequest(&state,false);
                        assert(!CCPStackCurrent(state,start,true));
                    }
                    if (restart && dt>=.137 && !again) {
                        again=true;
                        CCPStackRequest(&state,true);
                        assert(!CCPStackCurrent(state,start,true));
                    }
                    if(dt>=retry && !settled) {
                        assert(toggled && !CCPStackCurrent(state,start,true));
                        assert(CCPStackCurrent(state,state.generation,restart));
                        settled=true; late++;
                        state.pending=false;
                    }
                    if(dt<.115)assert(CCPStackResult(true,false,5)==CCPRowTwoMissing);
                    else if(dt>.19) {
                        bool swap=dt>.41;
                        verifyGrid(swap?b:a,swap,dt>.69,restart!=0);
                        if (restart) ready++;
                    }
                    if(dt>=1.15) break;
                }
                assert(settled && !state.pending && state.enabled==restart);
                count++;
            }
        }
    }
    assert(late==count && ready>0);
    printf("PASS %u rapid toggle sequences, %u stale tickets rejected, %u joined layouts across recorded/60/120 Hz cadence\n",count,late,ready);
}
