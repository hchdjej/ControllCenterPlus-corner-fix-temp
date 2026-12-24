#include "../Common/MusicCorner98.h"
#include "../Prefs/MusicGesture.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>
static const double eps=1e-6;
#define CHECK(x) do { if (!(x)) {fprintf(stderr,"%s: %dx%d at %d%%, knob %d, spectrum %d, edge %f, x/y %f/%f, top %f, seek %f\n",#x,w,h,p,k,s,f.side,f.coverX,f.coverY,space.top,f.seekY); assert(x);} } while(0)
static unsigned expanded(int w,int h) {
    CCPMExpanded base=CCPMExpandFit(w,h);
    double last=0;
    unsigned count=0;
    for(int p=50;p<=125;p++) {
        CCPMusicFrames original=base.music;
        CCPMScaleSheet104(&original,p*.01);
        assert(original.side>=last-eps && original.side<=base.music.side*p*.01+eps);
        if (p==100) assert(!memcmp(&original,&base.music,sizeof original));
        if (p<=100 || (w==350 && h==345)) assert(fabs(original.side-base.music.side*p*.01)<eps);
        last=original.side;
        for(int k=0;k<=25;k+=5) for(int s=0;s<=1;s++) {
            CCPMusicFrames f=original;
            CCPMSpectrumSpace space=CCPMSpectrumFit(&f,w,h,true,s,k);
            CCPMSheetAlbum103(&f,original,s,k,&space);
            double half=f.side*.5,edge=fmax(16,22*f.side/76.);
            CHECK(f.side==original.side && f.coverX>=half && f.coverY>=half);
            CHECK(f.coverX+half+.41*edge<=f.labelX+eps);
            CHECK(f.coverY+half<=f.seekY-k*.5+eps);
            for(int round=0;round<=1;round++) {
                CCPMSpectrumSpace sp=space;
                CCPMExclusion ex=CCPMEffectSpace103(f,w,h,true,round,.4,s,(CCPMCornerRect){0},&sp);
                CCPMExpanded sheet=base;
                if (s || k) CCPMSpectrumSheet(&sheet,f,sp);
                CHECK(sheet.seekHit>0 && sheet.routeY>=22);
                CHECK(f.coverY+half<=f.seekY-sheet.seekHit*.5+eps);
                CHECK(!s || (sp.height>=2 && sp.height<=32));
                CHECK(f.labelY+ceil(1.22*f.font)+1.5<=sp.top+eps);
                CHECK(f.coverY+half<=(ex.r?ex.base-2:sp.top)+eps);
                double y=CCPMBadgeTop103(f,edge,sp,ex);
                CHECK(y>=0 && y+edge<=(ex.r?ex.base-2:sp.top)+eps);
            }
            count++;
        }
    }
    return count;
}
static unsigned compact(void) {
    unsigned count=0;
    for(int m=0;m<4;m++) for(int u=124;u<=224;u+=4) {
        CCSize g=CCPMusicGrid(true,m);
        int w=u+(g.width-2)*(u/2+9),h=u+(g.height-2)*(u/2+9);
        double last=0;
        for(int p=50;p<=225;p++) {
            CCPMusicValues v={p*.008,0,0,0,0,13,0,0,1,0,44};
            CCPMusicFrames original=CCPMusicFit(w,h,v);
            assert(original.side>=last-eps);
            last=original.side;
            for(int k=0;k<=25;k+=5) for(int s=0;s<=1;s++) {
                CCPMusicFrames f=original;
                CCPMSpectrumSpace space=CCPMSpectrumFit(&f,w,h,false,s,k);
                CCPMCornerRect r=CCPMCompact103(&f,original,v,w,h,50,s,k,&space);
                CCPMCornerFit98(&f,space,r,w,h);
                CHECK(f.side==original.side && f.coverX>=f.side*.5 && f.coverY>=f.side*.5);
                CHECK(f.coverY+f.side*.5<=space.top+eps);
                CHECK(CCPMusicPortrait(w,h)? f.coverY+f.side*.5<=f.labelY-ceil(f.font*1.22)-1.5+eps : f.coverX+f.side*.5<=f.labelX+eps);
                count++;
            }
        }
    }
    return count;
}
int main(void) {
    CCPMSettingGesture g={0};
    assert(!CCPMSettingUpdate(&g,.8,false,0).persist);
    for(int p=50;p<=225;p++) assert(!CCPMSettingUpdate(&g,p*.008,true,p).persist);
    assert(CCPMSettingUpdate(&g,1.8,false,226).persist);
    assert(!CCPMSettingUpdate(&g,1.8,false,227).persist);
    unsigned n=expanded(350,345);
    for(int w=218;w<=438;w+=5) for(int h=225;h<=450;h+=5) n+=expanded(w,h);
    printf("PASS 104: %u compact and %u expanded size combinations\n",compact(),n);
}
