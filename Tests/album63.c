#include "../MusicPlus/AlbumMath.h"
#include "../Audio/FMLegacyDSP.h"
#include "../Audio/FMDisplayDSP.h"
#include "../Common/MusicGeometry.h"
#include <assert.h>
#include <stdio.h>
int main(void) {
    const int sizes[][2]={{169,256},{343,166},{256,166},{166,166}};
    int cases=0;
    for (int j=0;j<4;j++) for (int s=6;s<=18;s++) {
        double w=sizes[j][0],h=sizes[j][1];
        CCPMusicFrames a=CCPMusicFit(w,h,(CCPMusicValues){.scale=s*.1,.font=13,.length=1,.spacing=44});
        double room=fmin(fmin(a.coverX,w-a.coverX),fmin(a.coverY,a.seekY-a.coverY-6));
        room=fmin(room,CCPMusicPortrait(w,h)?a.labelY-a.coverY-ceil(a.font*1.22)-2:a.labelX-a.coverX-2);
        room=fmax(a.side*.5,room-1);
        for(int i=1;i<=200;i++)for(int k=6;k<=50;k++)for(int p=0;p<2;p++){
            double width=i*.05, strength=k*.05;
            double side=CCPMDiscSide(a.side,room,true,p,width,strength,true);
            FMAlbumRadii r=FMAlbumGeometry(p,width);
            assert(side>0 && side<=a.side);
            if (p) assert(r.outer-width>=32.749 && r.start-2.2>r.outer);
            assert((FMSpokeEnd(r.start,1,strength)+2.2)*side/64*1.22<=room+1e-6);
            cases++;
        }
    }
    for(int speed=4;speed<=100;speed++){
        double angle=0.;
        for(int i=0;i<1080;i++)angle=CCPMAlbumAngle(angle,1./60,speed*.05);
        assert(fabs(cos(angle)-cos(speed*.05*6.283185307179586))<1e-8);
    }
    double st[72]={0},response[72],levels[72];
    FMBeatState beat={0,0,1}; double peak=1;
    for(int i=0;i<12000;i++){
        for (int k=0;k<72;k++) levels[k]=i%30<6?.8+.2*sin(.1*k):.01;
        double e=FMRingEnvelope(st,levels,response);
        for(int k=0;k<72;k++)assert(response[k]>=0 && response[k]<=1.000001);
        peak=fmax(peak,FMBeatStep(&beat,e,2.5));
    }
    assert(peak>1.1 && peak<=1.22);
    for(int i=0;i<48;i++)FMReleaseBeat(&beat);
    assert(FMAtRest(0,beat.scale));
    printf("PASS %d layouts and ring parameters, 97 speeds, 12000 beat frames, peak %.4f, release %.4f\n",cases,peak,beat.scale);
}
