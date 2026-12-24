#include <assert.h>
#include <stdio.h>
#include "../Common/Effect110.h"
#include "../Common/Options.h"
#include "../Common/MusicBars.h"
#include "../Common/Display93.h"

int main(void) {
    double prefs[FXCount110];
    for (unsigned i=0;i<FXCount110;i++) {
        CCFXRange110 r=CCFXRanges110[i];
        assert((r.base-r.low)%r.step==0 && (r.high-r.base)%r.step==0);
        prefs[i]=r.base;
    }
    CCFX110 def=CCFXValues110(prefs);
    assert(def.width==1 && def.height==1 && def.x==0 && def.y==0 && def.gain==1 && def.speed==1);
    const char *names[]={"Width","Height","X","Y","Gain","Speed"};
    char key[64];
    unsigned checked=0;
    for(int e=0;e<=1;e++) {
        for(int style=1;style<=5;style++) for(int i=0;i<FXCount110;i++) {
            snprintf(key,sizeof key,"ccbMusicFX110%d%c%s",style,e?'E':'C',names[i]);
            assert(CCKeyIsOption(key)); checked++;
        }
        for(unsigned style=0;style<MBModeCount;style++){
            unsigned id=MBStored(style);
            assert(MBStyle(id)==style);
            snprintf(key,sizeof key,"ccbMusicZoom110%u%c",id,e?'E':'C');
            assert(CCKeyIsOption(key)); checked++;
            for(int percent=CCZoomRange110.low;percent<=CCZoomRange110.high;percent+=CCZoomRange110.step)
            for(int room=1;room<=350;room+=3) {
                double zoom=percent/100.;
                CCZoom110 z=CCZoomFit110(zoom,room);
                assert(z.canvas<=1.35 && z.canvas>0 && z.transform>=1);
                assert(fabs(z.canvas*z.transform-zoom)<1e-12);
                if(percent==100) assert(z.canvas==1 && z.transform==1);
                if (!style) continue;
                double unit=MBDisc(72,72,room,style,true)/(2*MBRadius(style));
                assert(fabs((room*z.canvas)/(unit*z.canvas)-room/unit)<1e-9);
            }
        }
    }
    assert(checked==82 && !CCKeyIsOption("ccbMusicZoom1102E") && !CCKeyIsOption("ccbMusicFX1100CX"));
    double in[96]={0},raw[96],res[96];
    for(unsigned j=0;j<96;j++)raw[j]=2+30.*j/95.;
    for(int fps=30;fps<=120;fps+=30){
        CCPulse105 slow={0},ref={0},fast={0};
        for(int i=0;i<fps*8;i++){
            in[0]=i%(fps/2)==0?.08:0;
            CCBeatTimed110(&slow,in,96,1./fps,.5);
            CCBeat105(&ref,in,96,1./fps);
            CCBeatTimed110(&fast,in,96,1./fps,2);
            assert(slow.serial==ref.serial && fast.serial==ref.serial);
            if(!in[0]) assert(slow.kick>ref.kick && ref.kick>fast.kick);
            CCPulse105 copy=ref;
            double gain=(10+5*(i%59))*.01;
            double accent=CCBeatHeight110(gain,&ref);
            assert(accent>=1 && accent<=1.4000001);
            if(gain<=1) assert(accent==1);
            if(gain>1 && in[0]) assert(accent>1);
            CCAmplify110(&copy,res,raw,96,gain);
            assert(copy.kick>=0 && copy.kick<=1);
            for(int j=0;j<96;j++){
                assert(res[j]>=2 && res[j]<=32.0000001);
                if(j) assert(res[j]>res[j-1]);
                if(gain==1) assert(fabs(res[j]-raw[j])<1e-10);
            }
        }
        assert(ref.serial==16 && slow.clock==ref.clock*.5 && fast.clock==ref.clock*2);
    }
    puts("PASS 110: 82 settings, all 11 album styles, both layouts, 30–120 Hz, independent visual speed and audio triggers");
    return 0;
}
