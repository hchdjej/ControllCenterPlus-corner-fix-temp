#include <assert.h>
#include <stdio.h>
#include "../Common/SliderThemePolicy.h"
#include "../Common/VolumeVisual.h"
int main(void) {
    int cases=0;
    for(int i=0;i<=100;i++){
        assert(CCPLevelState(false,i)==(i==0?CCPMuted:i<=33?CCPQuiet:i<=66?CCPMedium:CCPLoud));
        assert(CCPLevelState(true,i)==(i<=44?CCPDim:CCPBright));
    }
    for(int mask=0;mask<1024;mask++){
        bool compact=mask&1,wide=mask&2,ordered=mask&4,measured=mask&8,force=mask&16;
        bool ca=mask&32,png=mask&64,clip=mask&128,shared=mask&256,movie=mask&512;
        CCVolumePlane plane=CCVVolumePlane(wide,ordered,measured,force);
        bool covered=(movie && plane==CCVFront) ||
            (wide && CCPNeedsForeground(false,clip,false,shared,false,true));
        CCPLevelSource kind=CCPChooseLevel(compact,covered,ca,png);
        if (!compact) assert(kind==CCPKeepNative);
        else if (ca) assert(kind==(covered?CCPMirrorCA:CCPKeepNative));
        else if (png) assert(kind==CCPShowPNG);
        else assert(kind==(covered?CCPDrawSystem:CCPKeepNative));
        for (int i=0;i<=100;i++){
            double v=i/100.;
            CCVolumeMeter m=CCVVolumeMeter(wide?156:70,wide?70:156,3,v,wide,!compact);
            assert(m.valid && fabs(m.alpha-(compact?.34:.22))<.00001);
            assert(fabs((wide?m.fill.width:m.fill.height)-v*156)<.17);
            ++cases;
        }
    }
    bool dirty=CCPNeedsForeground(0,1,0,0,0,0);
    assert(dirty && CCPNeedsForeground(0,0,0,0,1,dirty));
    assert(!CCPNeedsForeground(0,0,0,0,0,dirty));
    assert(CCPNeedsForeground(0,0,1,0,0,0));
    assert(CCPNeedsForeground(1,0,0,0,0,0));
    printf("PASS slider theme policy, six states, transition out of clip, white meter: %d combinations of flags and levels\n",cases);
}
