// Optional CSV from ffprobe. This checks elapsed-time handling only.
// Recorded frames are not a measurement of display callbacks.
#include "../Common/Display93.h"
#include "../Common/CCPMMotion.h"
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
int main(void) {
    char line[128];unsigned frames=0,shortest=0,longest=0;
    double prev=-1,exact=0,newError=0,oldError=0;
    while(fgets(line,sizeof(line),stdin)){
        char *end;
        double t=strtod(line,&end);
        if(line==end || !isfinite(t) || t<0 || (prev>=0 && t<=prev))continue;
        if(prev>=0) {
            double dt=t-prev;
            if(dt<=.064) {
                CCPMInterval93 v=CCPMIntervalFor93(dt);
                double older=CCPFraction84(dt)*CCPMFrameSteps(dt)/60.;
                double newer=v.count*v.fraction/60.;
                exact+=dt;newError+=fabs(dt-newer);oldError+=fabs(dt-older);
                assert(fabs(dt-newer)<.000001);
            }
            shortest+=fabs(dt-1./60)<.001;
            longest+=fabs(dt-.05)<.001;
        }
        prev=t;frames++;
    }
    assert(frames>1);
    printf("PASS %u recorded timestamps, %u near 16.67ms, %u near 50ms. Cumulative absolute filter time error for %.3f s of intervals <=64 ms, %.3f -> %.3f ms. Model only.\n",frames,shortest,longest,exact,oldError*1000,newError*1000);
}
