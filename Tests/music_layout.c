#include "../MusicPlus/CCPMIdleLayout.h"
#include "../Common/MusicGeometry.h"
#include "../Prefs/MusicGesture.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
static void check(double w,double h,CCPMusicValues v) {
    CCPMusicFrames a=CCPMusicFit(w,h,v);
    const double e=1e-5;
    for (int width=76;width<=116;width+=20) {
        CCPMIdleFit idle=CCPMFitPrompt(w,h,a.buttonY-a.buttonSide*.5,width);
        assert(idle.scale>0 && idle.scale<=1);
        assert(idle.x>=4-1e-6 && fabs(2*idle.x+width*idle.scale-w)<1e-6);
        assert(idle.y>=2 && idle.y+CCPMIdleHeight*idle.scale+4<=a.buttonY-a.buttonSide*.5+1e-6);
    }
    assert(a.side>0 && a.coverX>=a.side/2-e && a.coverX+a.side/2<=w+e);
    assert(a.coverY>=a.side/2-e && a.coverY+a.side/2<=a.seekY-12+e);
    assert(a.step>=a.buttonSide-e && a.step+a.buttonSide/2<=w/2+e);
    assert(a.buttonY+a.buttonSide/2<=h+e && a.buttonY-a.buttonSide/2>=a.timeY+7-e);
    assert(a.seekY+12<=a.buttonY-a.buttonSide/2+e);
    assert(a.seekX-a.length/2>=-e && a.seekX+a.length/2<=w+e);
    if (!a.stackedTime) assert(a.seekX-a.length/2>=52-e && a.seekX+a.length/2<=w-52+e);
    double half=ceil(a.font*1.22)+1.5;
    assert(a.labelWidth>0 && a.labelX+a.labelWidth<=w+e && a.labelX>=0);
    assert(a.labelY>=half-e && a.labelY+half<=a.seekY-12+e);
    assert(a.labelX>=a.coverX+a.side/2-e || a.labelY-half>=a.coverY+a.side/2-e);
}
int main(void) {
    int dims[][2]={{2,3},{4,2},{3,2},{2,2}};
    CCPMusicValues start={.8,0,0,0,0,13,0,0,1,0,44};
    for (int mode=-1;mode<=4;mode++) {
        for (int enabled=0;enabled<2;enabled++) {
            CCSize size=CCPMusicGrid(enabled,mode);
            int n=enabled && mode>=0 && mode<4?mode:2;
            assert(size.width==(size_t)dims[n][0] && size.height==(size_t)dims[n][1]);
        }
    }
    CCPMSettingGesture gesture={0};
    assert(!CCPMSettingUpdate(&gesture,.8,0,0).persist);
    for (int i=0;i<18;i++) assert(!CCPMSettingUpdate(&gesture,.8+i*.05,1,i*.02).persist);
    assert(CCPMSettingUpdate(&gesture,1.65,0,.4).persist);
    assert(!CCPMSettingUpdate(&gesture,1.65,0,.5).persist);
    assert(!CCPMusicFit(0,0,start).side);
    assert(!CCPMusicFit(168,NAN,start).side);
    assert(!CCPMusicFit(80,168,start).side);
    unsigned count=0;
    for (int mode=0;mode<4;mode++) for (int cell=48;cell<=114;cell+=3) {
        CCSize s=CCPMusicGrid(1,mode);
        for (int gap=8;gap<=20;gap+=4) {
            double w=(cell+gap)*s.width-gap,h=(cell+gap)*s.height-gap;
            if (mode==0 && h>=198) {
                CCPMusicFrames f=CCPMusicFit(w,h,start);
                assert(CCPMusicPortrait(w,h));
                assert(fabs(f.coverX-w/2)<.001 && fabs(f.labelX+f.labelWidth/2-w/2)<.001);
            } else if (mode!=0) assert(!CCPMusicPortrait(w,h));
            check(w,h,start);count++;
            for (int i=0;i<2048;i++) {
                CCPMusicValues v={i&1?.6:1.8,i&2?90:-90,i&4?90:-90,i&8?120:-120,i&16?120:-120,
                   i&32?10:30,i&64?120:-120,i&128?120:-120,i&256?.5:1.5,i&512?120:-120,i&1024?12:90};
                check(w,h,v);count++;
            }
        }
    }
    printf("PASS %u MusicPlus layouts, 4 modes, master fallback, gesture commit\n",count);
}
