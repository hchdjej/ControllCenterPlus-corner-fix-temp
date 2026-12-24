// The movie is not needed to run this test. Only its presentation intervals
// are stored, in 1/600 s units. These are NOT touch timestamps or UIKit FPS.
#include "../Common/ConnectionInteraction.h"
#include <assert.h>
#include <stdio.h>

#include "Cadence.h"

int main(void) {
    const unsigned n=load();
    unsigned runs=0,frames=0;
    double maxOverrun=0;
    // Use the compact layout from the recording. iOS exchanges Wi-Fi
    // and Bluetooth in the expanded sheet, so index by identity.
    CCPExpandedLayout l=CCPInitialLayout((CCRect){0,0,443,960});
    assert(l.slot[CCPWifi].x<l.slot[CCPBluetooth].x);
    assert(l.slot[CCPWifi].y==l.slot[CCPBluetooth].y);
    for (int k=0;k<CCPCount;k++) {
        CCRect tile={38+190*(k%2),184+95*(k/2),177,81};
        CCRect icon={tile.x+11,tile.y+11,58,58};
        CCPRevealPlan plan=CCPPlanReveals(tile,icon,l,k);
        for (int op=0;op<2;op++) for (int rec=0;rec<2;rec++) {
            CCPMotionStart s={.from=1-op,.opening=op,.press=op*.075,.lift=op};
            int steps=CCPTrackSteps(op,120,rec);
            double d=CCPFlightDuration(s.from,op);
            CCPMotionSample samples[CCPMaxSteps+1];
            for (int i=0;i<=steps;i++)
                samples[i]=CCPMotionAt(s,tile,icon,l,k,&plan,(double)i/steps);
            // Start at every possible movie frame with a complete window.
            for (unsigned b=0;b<n && times[b]+d<=times[n-1];b++) {
                double t0=1+times[b],last=s.from;
                CCPPlayback c={.duration=d};
                CCPMarkSubmitted(&c,t0);
                CCPResolveEpoch(&c,t0,t0,t0);
                bool done=false;
                for (unsigned f=b;f<n;f++) {
                    double t=1+times[f],x=CCPPlaybackFraction(c,t);
                    double a=x*steps;
                    int i=(int)fmin(steps-1,floor(a));
                    double u=a-i;
                    CCPMotionSample left=samples[i],right=samples[i+1];
                    double p=left.p+(right.p-left.p)*u;
                    assert(fabs(p-CCPFlightProgress(s.from,op,t-t0,d))<1e-8);
                    assert(op?p>=last-1e-8:p<=last+1e-8);
                    last=p;
                    CCRect panel=CCPInterpolateRect(left.flight.panel,right.flight.panel,u);
                    CCRect glyph=CCPInterpolateRect(left.flight.icon,right.flight.icon,u);
                    assert(CCPFlightRectOK(panel) && CCPFlightRectOK(glyph));
                    assert(glyph.x>=panel.x-1e-7 && glyph.y>=panel.y-1e-7);
                    assert(glyph.x+glyph.width<=panel.x+panel.width+1e-7);
                    assert(glyph.y+glyph.height<=panel.y+panel.height+1e-7);
                    frames++;
                    if (x>=1.-1e-10) {
                        assert(fabs(p-op)<1e-8);
                        maxOverrun=fmax(maxOverrun,t-t0-d);
                        done=true; break;
                    }
                }
                assert(done);
                runs++;
            }
        }
    }
    assert(maxOverrun<=.06500001);
    printf("IMG_2217: %u timestamps, %u simulated transitions, %u samples. Maximum wait for next recorded frame %.2f ms.\n",
        n,runs,frames,1000.*maxOverrun);
}
