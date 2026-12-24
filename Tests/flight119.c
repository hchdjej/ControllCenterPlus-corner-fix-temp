#include "../Common/ConnectionInteraction.h"
#include "../Common/ConnectionVideo119.h"
#include "../Common/VideoSplit113.h"
#include <assert.h>
#include <stdio.h>

static unsigned checks;
static double fill(CCVSource119 source,double width,double height) {
    return fmax(width/source.width,height/source.height);
}
static void match(CCVSource119 frame,CCVSource119 poster,CCRect tile,int hz,bool opening) {
    CCVSource119 source=CCVFlightSource119(poster,frame,(CCVSource119){1280,720},true);
    CCPExpandedLayout end=CCPInitialLayout((CCRect){0,0,443,960});
    CCRect icon={tile.x+10,tile.y+10,58,58};
    CCPRevealPlan plan=CCPPlanReveals(tile,icon,end,CCPWifi);
    CCPMotionStart start={.from=!opening,.opening=opening};
    int steps=CCPTrackSteps(opening,hz,false);
    for (int n=0;n<=steps;n++) {
        CCPMotionSample a=CCPMotionAt(start,tile,icon,end,CCPWifi,&plan,n/(double)steps);
        CCRect b=a.flight.panel;
        CCVFit118 fit=CCVConnectionFit118(source.width,source.height,
            b.x+.5*b.width,b.y+.5*b.height,b.width,b.height,0,0,0,0,a.p,false);
        double direct=fill(frame,b.width,b.height);
        double flight=fill(frame,source.width,source.height)*fit.scale;
        assert(fabs(direct-flight)<1.e-10);
        assert(fabs(fit.x-b.x-.5*b.width)<1.e-10 && fabs(fit.y-b.y-.5*b.height)<1.e-10);
        ++checks;
    }
}
int main(void) {
    CCVSource119 raw[]={{720,1280},{1280,720},{720,720},{640,252},{120,720}};
    CCVSource119 poster={304,540},wide={512,256},none={0},invalid={NAN,1};
    // A portrait poster around an already cropped landscape video used to
    // double aspect-fill, even before the panel moved.
    double old=fill(wide,304,540)*fill(poster,160,80)/fill(wide,160,80);
    assert(old>3.55 && old<3.56);
    assert(CCVFlightSource119(poster,wide,wide,false).width==304);
    assert(CCVFlightSource119(poster,none,wide,true).width==512);
    assert(CCVFlightSource119(poster,none,invalid,true).height==540);
    assert(!CCVFlightSource119(none,invalid,none,true).height);
    assert(CCVCanHold119(720,1280,720*1280*3/2));
    assert(CCVCanHold119(512,256,512*256*3/2));
    assert(!CCVCanHold119(0,0,1) && !CCVCanHold119(512,256,0));
    assert(!CCVCanHold119(2160,3840,12345) && !CCVCanHold119(720,1280,(2u<<20)+1));
    for (unsigned i=0;i<sizeof(raw)/sizeof(*raw);i++) {
        for (unsigned columns=1;columns<=2;columns++) {
            CCVTilePixels px=CCVSplitPixels113(raw[i].width,raw[i].height,columns);
            for (int hz=60;hz<=120;hz+=30) for (int op=0;op<2;op++) {
                CCRect tile={39,167,columns==1?78:173,79};
                match((CCVSource119){px.width,px.height},raw[i],tile,hz,op);
                match(raw[i],poster,tile,hz,op);
            }
        }
    }
    double gain[]={0,.84,1};
    for (int a=0;a<3;a++) for (int b=0;b<3;b++) for (int n=0;n<=1200;n++) {
        double progress=n/1200.;
        double tile=CCVFlightGain119(progress,true,gain[a],gain[b]);
        double group=CCVFlightGain119(progress,false,gain[a],gain[b]);
        double mix=CCVConnectionMix118(progress);
        assert(tile>=0 && tile<=1 && group>=0 && group<=1);
        assert(fabs(group-gain[b]*mix)<1.e-10);
        assert(fabs((1.-group)*tile-gain[a]*(1.-mix))<1.e-10);
        ++checks;
    }
    printf("PASS 119: %u source crop and compositing checks, 60/90/120 Hz. 2:1 portrait flight %.4fx to 1.0000x\n",
           checks,old);
}
