#include "../Common/CornerGIF.h"
#include "../Common/MusicBars.h"
#include "../Common/Options.h"
#include <assert.h>
#include <stdio.h>
int main(void) {
    for(unsigned i=0;i<MBModeCount;i++)assert(MBStyle(MBStored(i))==i);
    for(int i=0;i<4;i++)assert(MBStyle(i)==MBNone);
    assert(MBStyle(4)==MBMinis && MBStyle(5)==MBOrbit);
    assert(CCKeyIsOption("ccbMusicIdleName") && CCKeyIsOption("ccbMusicCover94"));
    int fps[]={20,24,30,60,90,120};
    for(int n=0;n<6;n++)for(int period=10;period<=120;period++)for(int d=-1;d<=1;d+=2){
        double angle=0;
        for(int k=1;k<=fps[n]*period;k++) {
            angle=MBOrbitAdvance94(angle,d*MBTau/period,1./fps[n]);
            double expected=d*MBTau*k/(fps[n]*period);
            assert(fabs(sin(angle)-sin(expected))<1e-9 && fabs(cos(angle)-cos(expected))<1e-9);
        }
    }
    int screens[][2]={{320,568},{390,844},{430,932},{1024,1366}};
    for(int i=0;i<4;i++)for(int orientation=0;orientation<2;orientation++){
        double w=screens[i][orientation],h=screens[i][1-orientation];
        for(int edge=1;edge<=300;edge++)for(int n=0;n<=100;n++){
            CCPMCornerRect r=CCPMScreen95(w,h,edge,1.5*n,100-n);
            assert(r.x>=0 && r.y>=0 && r.x+edge<=w && r.y+edge<=h);
            if(!n)assert(r.x==0 && r.y==h-edge);
            if(n==100)assert(r.x==w-edge && r.y==0);
        }
    }
    assert(!CCPMScreen95(0,600,42,0,0).side && !CCPMScreen95(320,640,33,NAN,0).side);
    assert(CCPMCornerLength((CCPMArtHeader){CCPMStillMagic94,900,1})==3240016);
    assert(!CCPMCornerLength((CCPMArtHeader){CCPMStillMagic94,901,1}));
    assert(!CCPMCornerLength((CCPMArtHeader){CCPMStillMagic94,90,2}));
    puts("PASS 94: legacy IDs, orbit time and direction at 20..120 Hz, 242400 placements and cover header bounds");
}
