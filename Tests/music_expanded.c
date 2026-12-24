#include "../MusicPlus/CCPMIdleLayout.h"
#include "../Common/MusicExpanded.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>
static int count;
static void test(double w,double h) {
    CCPMExpanded e=CCPMExpandFit(w,h);
    const double eps=1e-6;
    CCPMusicFrames f=e.music;
    double top=f.labelY-ceil(1.22*f.font)-1.5, bottom=2*f.labelY-top;
    double badge=fmax(16,22*f.side/76.)*.41;
    assert(f.side>0 && f.coverX-f.side*.5>0 && f.coverY-f.side*.5>0);
    assert(f.coverX+f.side*.5+badge<=f.labelX+eps);
    assert(f.coverY+f.side*.5+badge<=f.seekY-4+eps);
    assert(e.deviceY-e.deviceH*.5>=0 && e.deviceY+e.deviceH*.5<=top+eps);
    assert(f.labelWidth>60 && f.labelX+f.labelWidth<=e.routeX-22 && e.routeX+22<=w);
    assert(e.routeY-22>=0 && e.routeY+22<=f.seekY-4);
    assert(bottom<=f.seekY-6 && f.length<w && e.seekHit>=20);
    assert(f.seekY-e.seekHit*.5>=f.coverY+f.side*.5);
    assert(f.timeY-7>f.seekY+4);
    double buttonTop=f.buttonY-f.buttonSide*.5;
    for (int width=76;width<=116;width+=20) {
        CCPMIdleFit idle=CCPMFitPrompt(w,h,buttonTop,width);
        assert(idle.scale>0 && idle.scale<=1);
        assert(idle.x>=4-1e-6 && fabs(2*idle.x+width*idle.scale-w)<1e-6);
        assert(idle.y>=2 && idle.y+CCPMIdleHeight*idle.scale+4<=buttonTop+1e-6);
    }
    assert(f.timeY+7<=buttonTop+eps && f.seekY+e.seekHit*.5<=buttonTop+eps);
    assert(f.step>=f.buttonSide && f.step+f.buttonSide*.5<=w*.5);
    assert(f.buttonY+f.buttonSide*.5<=e.volumeY-18+eps);
    assert(e.volumeY+18<=e.height && e.volumeInset>=35 && 2*e.volumeInset<w);
    assert(e.footerW<=w && e.footerH>=44 && e.footerY-e.footerH*.5>e.height);
    assert(e.footerY+e.footerH*.5<=h+eps);
    count++;
}
int main(void) {
    assert(!CCPMExpandFit(NAN,333).music.side && !CCPMExpandFit(350,INFINITY).music.side);
    assert(!CCPMExpandFit(167,260).music.side && !CCPMExpandFit(350,180).music.side);
    CCPMPanelSize normal=CCPMPreferred(390,763);
    assert(normal.w==350 && normal.h==345);
    CCPMExpanded demo=CCPMExpandFit(normal.w,normal.h);
    assert(demo.height==282 && demo.music.side==76 && demo.music.length==306);
    assert(demo.music.seekY==124 && demo.music.buttonY==190 && demo.volumeY==247);
    assert(demo.footerY==321 && demo.footerH==48 && demo.footerW==266);
    for(int w=218;w<=580;w++) for(int h=225;h<=520;h++) test(w,h);
    for(int w=280;w<=1024;w+=4) for(int h=292;h<=1366;h+=3) {
        CCPMPanelSize a=CCPMPreferred(w,h);
        assert(a.w<=w-40 && a.h<=h-48);
        test(a.w,a.h);
    }
    for(int mode=0;mode<4;mode++) {
        CCSize grid=CCPMusicGrid(true,mode);
        CCPMExpansion s={0};
        for(int i=0;i<2048;i++) {
            CCPMusicValues v={i&1?.6:1.8,i&2?90:-90,i&4?90:-90,i&8?120:-120,i&16?120:-120,
               i&32?10:30,i&64?120:-120,i&128?120:-120,i&256?.5:1.5,i&512?120:-120,i&1024?12:90};
            double w=grid.width*91-14,h=grid.height*91-14;
            CCPMExpanded sheet;
            CCPMusicFrames orig=CCPMVisibleFrames(&s,w,h,v,&sheet);
            assert(!sheet.music.side && orig.side>0);
            uint64_t open=CCPMExpandBegin(&s,true);
            assert(s.target && s.moving);
            CCPMusicFrames openFrame=CCPMVisibleFrames(&s,normal.w,normal.h,v,&sheet);
            assert(!memcmp(&openFrame,&demo.music,sizeof(openFrame)) && sheet.height==282);
            if (i&1) assert(CCPMExpandComplete(&s,true,open));
            uint64_t close=CCPMExpandBegin(&s,false);
            assert(!CCPMExpandComplete(&s,true,open));
            assert(!CCPMExpandComplete(&s,true,close));
            assert(CCPMExpandComplete(&s,false,close));
            assert(!s.moving && !s.target);
            CCPMusicFrames closed=CCPMVisibleFrames(&s,w,h,v,&sheet);
            assert(!sheet.music.side && !memcmp(&orig,&closed,sizeof(closed)));
            uint64_t next=CCPMExpandBegin(&s,true);
            assert(!CCPMExpandComplete(&s,true,open));
            CCPMExpandReset(&s);
            assert(!CCPMExpandComplete(&s,true,next) && !s.target && !s.moving);
            CCPMusicFrames restored=CCPMVisibleFrames(&s,w,h,v,&sheet);
            assert(memcmp(&orig,&restored,sizeof(orig))==0);
        }
    }
    printf("PASS %d expanded frames, 8192 compact returns and transition sequences\n",count);
}
