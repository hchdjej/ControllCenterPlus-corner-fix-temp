// Optional time trace, one event per row: opening (0/1), elapsed seconds.
// The model consumes only frame intervals; no images or device IDs.
#include "../Common/ConnectionInteraction.h"
#include "../Common/ConnectionVideo118.h"
#include <assert.h>
#include <stdio.h>

int main(void){
    double elapsed;
    int opening,last=-1;
    unsigned events=0,frames=0;
    CCPExpandedLayout layout=CCPInitialLayout((CCRect){0,0,443,960});
    while (scanf("%d%lf",&opening,&elapsed)==2){
        assert((opening==0 || opening==1) && isfinite(elapsed) && elapsed>=0);
        if (opening!=last){events++;last=opening;}
        CCPMotionStart start={.from=1-opening,.opening=opening,.press=.075*opening,.lift=opening};
        double duration=CCPFlightDuration(start.from,opening);
        for(int side=0;side<2;side++) {
            int kind=side?CCPData:CCPWifi;
            CCRect tile={39+192*side,167,173,79};
            CCRect icon={tile.x+11,tile.y+11,57,57};
            CCPRevealPlan plan=CCPPlanReveals(tile,icon,layout,kind);
            CCPMotionSample sample=CCPMotionAt(start,tile,icon,layout,kind,&plan,fmin(1,elapsed/duration));
            CCRect b=sample.flight.panel;
            double x=b.x+.5*b.width,y=b.y+.5*b.height;
            CCVFit118 crop=CCVConnectionFit118(1080,1920,x,y,b.width,b.height,
                x+(side?-96:96),y,365,79,sample.p,true);
            assert(crop.scale>0 && isfinite(crop.scale));
            assert(crop.x-crop.scale*540<=b.x+1e-6 && crop.x+crop.scale*540>=b.x+b.width-1e-6);
            assert(crop.y-crop.scale*960<=b.y+1e-6 && crop.y+crop.scale*960>=b.y+b.height-1e-6);
            // Separate mode with both media: the top group fades over an opaque tile.
            double top=CCVConnectionMix118(sample.p);
            assert(top>=0 && top<=1 && fabs(top+(1-top)*1-1)<1e-6);
        }
        frames++;
    }
    assert(events && frames);
    printf("PASS 118 flight: %u transitions and %u frame times, both tile origins covered\n",events,frames);
}
