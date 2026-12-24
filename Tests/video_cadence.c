// Reuse the existing recording timestamp fixture and two regular schedules.
// The gesture and power changes below are synthetic. This checks ordering,
// coalescing and budgets, not decoding time, touch latency or measured FPS.
#include "Cadence.h"
#include "../Common/VideoTransition.h"
#include <inttypes.h>
#include <stdio.h>

static uint64_t stamp(unsigned i, unsigned hz) {
    return hz?((uint64_t)i*1000000000u)/hz:(uint64_t)(times[i]*1e9+.5);
}
int main(void) {
    const unsigned n=load();
    uint64_t cases=0,samples=0,starts=0,ignored=0;
    for(unsigned hz=0;hz<=120;hz+=60) {
        unsigned count=hz?(unsigned)(times[n-1]*hz)+1:n;
        for(unsigned i=0;i<count && stamp(i,hz)+1200000000<=stamp(count-1,hz);i++)
        for(unsigned recorded=0;recorded<2;recorded++)
        for(unsigned mode=0;mode<6;mode++) {
            CCVTransition flow={0};
            assert(CCVMoveTo(&flow,CCVOpening));
            const uint64_t first=flow.generation;
            uint64_t ticket=0,scheduledFor=0,previousDeadline=0;
            unsigned live=0,peak=0;
            bool pulling=true,reversed=false,closing=false;
            for(unsigned j=i;j<count;j++) {
                uint64_t now=stamp(j,hz),elapsed=now-stamp(i,hz);
                CCVEnvironment e={true,recorded,false,false,false};
                if (mode==1 && elapsed>=283000000) e.recording=!e.recording;
                if (mode==2) e.saving=elapsed>=317000000 && elapsed<545000000;
                if (mode==3) e.hot=elapsed>=311000000 && elapsed<618000000;
                if (mode==4) e.reduce=elapsed>=311000000 && elapsed<618000000;
                unsigned budget=(e.hot||e.reduce)?0:4;
                if (pulling && elapsed>=265000000) {
                    assert(CCVMoveTo(&flow,CCVPresented));pulling=false;
                }
                if (mode==5 && !reversed && elapsed>=281000000) {
                    assert(CCVMoveTo(&flow,CCVClosing));
                    uint64_t exitTicket=flow.generation;
                    assert(CCVNextPlayer(&flow,e,now,0)==CCVDefer);
                    if (ticket) {assert(!CCVConsumeWake(&flow,ticket));ticket=0;ignored++;}
                    assert(CCVMoveTo(&flow,CCVOpening));
                    assert(CCVCompletionPhase(flow,exitTicket,false)==CCVOpening);
                    assert(CCVMoveTo(&flow,CCVPresented));reversed=true;
                }
                if (!closing && elapsed>=890000000) {
                    assert(live==budget);
                    assert(CCVMoveTo(&flow,CCVClosing));closing=true;
                }
                samples++;
                if (elapsed>=1080000000) {
                    assert(CCVMoveTo(&flow,CCVHidden));
                    assert(!CCVCurrentWork(flow,first) && !CCVConsumeWake(&flow,ticket));
                    assert(!flow.nextStartNS && !flow.wakePending);
                    assert(CCVNextPlayer(&flow,e,now,0)==CCVDefer);
                    break;
                }
                if (flow.phase!=CCVPresented) {
                    assert(CCVNextPlayer(&flow,e,now,0)==CCVDefer);
                    continue;
                }
                if (ticket && now>=scheduledFor) {
                    assert(CCVConsumeWake(&flow,ticket));ticket=0;
                }
                if (live>budget) live=budget;
                unsigned inTurn=0;
                // All fifteen areas request distinct videos. Repeated layout
                // passes at the same timestamp must not start a second one.
                for(unsigned k=0;k<CCVCount;k++) {
                    CCVStartDecision action=CCVNextPlayer(&flow,e,now,live);
                    if (live>=budget) {assert(action==CCVDefer);continue;}
                    if (action==CCVStart) {
                        assert(now>=previousDeadline);
                        previousDeadline=now+((e.recording||e.saving)?33333334:16666667);
                        assert(previousDeadline==flow.nextStartNS);
                        inTurn++;live++;starts++;
                    } else if (action==CCVSchedule) {
                        assert(!ticket);
                        ticket=flow.generation;scheduledFor=flow.nextStartNS;
                    } else assert(ticket && scheduledFor>now);
                }
                assert(inTurn<=1 && live<=budget);
                if (live>peak) peak=live;
            }
            assert(peak && flow.phase==CCVHidden);
            cases++;
        }
    }
    printf("PASS video cadence: %"PRIu64" sequences, %"PRIu64" time samples, %"PRIu64
           " starts, %"PRIu64" old wakes rejected, 1187 recorded timestamps plus 60/120 Hz model clocks\n",
           cases,samples,starts,ignored);
    return 0;
}
