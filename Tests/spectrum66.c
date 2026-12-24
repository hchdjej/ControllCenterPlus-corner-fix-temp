#include "../Common/CCPMSpectrum.h"
#include "../Prefs/MusicGesture.h"
#include "../Audio/CCPMPCM.h"
#include "../Audio/FMDisplayDSP.h"
#include "../MusicPlus/AlbumSignal.h"
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#include <string.h>
static unsigned layouts=0;
static const CCPMusicValues normal={.8,0,0,0,0,13,0,0,1,0,44};
static void check(double w,double h,CCPMusicValues v,bool large,double knob,bool sp) {
    CCPMExpanded e=large?CCPMExpandFit(w,h):(CCPMExpanded){0};
    CCPMusicFrames f=large?e.music:CCPMusicFit(w,h,v),orig=f;
    CCPMSpectrumSpace s=CCPMSpectrumFit(&f,w,h,large,sp,knob);
    ++layouts;
    if (!knob && !sp) {
        assert(memcmp(&orig,&f,sizeof(f))==0 && s.leftWidth==39 && s.rightWidth==41);
        return;
    }
    if (large) CCPMSpectrumSheet(&e,f,s);
    double line=ceil(f.font*1.22)+1.5;
    double badge=large?fmax(16,22*f.side/76.)*.41:0;
    double coverBottom=f.coverY+f.side*.5+badge;
    double limit=sp?s.top:f.seekY-fmax(6,.5*knob+3);
    const double eps=1e-5;
    assert(f.coverY>=f.side/2-eps && limit+eps>=coverBottom);
    assert(f.labelY>=line-eps && limit+eps>=f.labelY+line);
    assert(f.seekX-f.length/2>=.5*knob+3-eps && w-f.seekX-f.length/2>=.5*knob+3-eps);
    assert(f.buttonY-f.buttonSide*.5-f.seekY>=fmax(.5*knob+2,12)-eps);
    assert(f.timeY+7<=f.buttonY-f.buttonSide*.5+eps);
    assert(f.buttonY+f.buttonSide*.5<=h+eps);
    assert(f.labelX>=f.coverX+f.side*.5-eps || f.labelY-line>=coverBottom-eps);
    assert(s.leftWidth>=24 && s.rightWidth>=24);
    if (sp) {
        assert(s.height>=2 && s.height<=32 && s.top>0);
        assert(fabs(s.top+s.height+CCPMBarGap(knob)-f.seekY)<eps);
        assert(CCPMSpectrumCount(f.length)>=1 && CCPMSpectrumCount(f.length)<=96);
    }
    if (knob && f.stackedTime) assert(f.timeY-7>=f.seekY+.5*knob+3-eps);
    if (large) {
        assert(f.labelY-line>=e.deviceY+e.deviceH*.5-eps && e.deviceY>=e.deviceH*.5-eps);
        assert(e.routeY>=22 && limit>=e.routeY+22-eps);
        assert(f.seekY-e.seekHit/2>=f.coverY+f.side*.5-eps && e.seekHit>=18);
    }
}
static void geometry(void) {
    for (int j=0;j<2;j++) {
        CCPMusicFrames f=CCPMusicFit(j?258:350,172,normal);
        CCPMSpectrumSpace sp=CCPMSpectrumFit(&f,j?258:350,172,false,true,14);
        assert(CCPMSpectrumCount(f.length)==(j?23:38));
        assert(f.length==(j?140:232) && f.seekY==104 && fabs(f.side-48)<1e-8);
        assert(fabs(sp.height-32)<1e-5 && fabs(sp.top-61.5)<1e-5);
    }
    assert(!CCPMSpectrumCount(NAN) && !CCPMSpectrumCount(-1));
    assert(CCPMKnobSize(NAN)==12 && CCPMKnobSize(-5)==5 && CCPMKnobSize(999)==25);
    for(int sp=0;sp<=1;sp++)for(int k=-1;k<=40;k++) {
        double knob=k<0?0:5+.5*k;
        assert(!knob || CCPMKnobSize(knob)==knob);
        for(int w=218;w<=480;w+=9)for(int h=225;h<=462;h++)check(w,h,normal,1,knob,sp);
        for (int mode=0;mode<4;mode++) for(int cell=48;cell<=114;cell+=3) {
            CCSize size=CCPMusicGrid(1,mode);
            for (int gap=8;gap<=20;gap+=4) {
                double w=(cell+gap)*size.width-gap,h=(cell+gap)*size.height-gap;
                check(w,h,normal,0,knob,sp);
                int step=(k==0 || k==40 || k==18 || k==-1)?1:53;
                for (int i=0;i<2048;i+=step) {
                    CCPMusicValues v={i&1?.6:1.8,i&2?90:-90,i&4?90:-90,i&8?120:-120,i&16?120:-120,
                        i&32?10:30,i&64?120:-120,i&128?120:-120,i&256?.5:1.5,i&512?120:-120,i&1024?12:90};
                    check(w,h,v,0,knob,sp);
                }
            }
        }
    }
    printf("PASS %u compact/expanded layouts, offsets, 41 knob sizes, same frames when disabled\n",layouts);
}
static void scrub(void) {
    CCPMSettingGesture slider={0};
    assert(!CCPMSettingUpdate(&slider,12,false,0).persist);
    unsigned changes=0;
    for (int i=0;i<=40;i++) {
        double x=5.+i*.5;
        assert(!CCPMSettingUpdate(&slider,x,true,i).persist);
        changes+=CCPMSettingUpdate(&slider,x,false,i+.2).persist;
        assert(!CCPMSettingUpdate(&slider,x,false,i+.3).persist);
    }
    assert(changes==41);
    for (int width=18;width<=576;width++) {
        CCPMSeek s={.current=.32};
        for(int x=-5;x<=width+5;x++) {
            double before=s.current;
            CCPMSeekMove(&s,x,width);
            assert(s.dragging && s.current==before);
            double target=CCPMSeekPosition(&s);
            assert(target==CCPMUnit((double)x/width));
            assert(!CCPMSeekFinish(&s,false) && !s.dragging && CCPMSeekPosition(&s)==before);
            CCPMSeekMove(&s,x,width);
            assert(CCPMSeekFinish(&s,true) && !s.dragging && CCPMSeekPosition(&s)==target);
            assert(!CCPMSeekFinish(&s,true));
            FMDragScale stretch=FMStretch(target,before);
            assert(stretch.x>=1 && stretch.x<=1.012 && stretch.y>=1 && stretch.y<=1.1);
        }
    }
    puts("PASS slider +/- and gesture commits, clamped seek, cancel, duplicate finish, elastic response");
}
static void signal(void) {
    static FMLegacyDSP dsp;
    FMLegacyPrepare(&dsp);
    double heights[96]={0};
    int16_t input[1600];
    float window[512],ring[72],bands[96],shaped[96];
    for (int frame=1;frame<=4800;frame++) {
        int n=1+(frame-1)/50;
        for(int i=0;i<800;i++) {
            input[i*2]=frame%50<20?0:(int16_t)(21000*sin(.0013*n*(frame*800+i)));
            input[i*2+1]=-input[i*2];
        }
        assert(CCPMWindow(input,800,sizeof(input),2,CCPMSigned16,window)==512);
        FMLegacyFrame f;
        assert(FMLegacyAnalyze(&dsp,window,512,n,frame,&f));
        assert((f.metadata>>56)==(uint64_t)n);
        FMLegacyUnpack(&f,ring,bands);FMBarShape(bands,shaped,n);
        for (int i=0;i<n;i++) {
            double h=heights[i]=FMBarHeight(heights[i],shaped[i],i,n);
            assert(h>=2 && h<=32);
        }
    }
    assert(CCPMSelectSource(1,3000,100,2900,.4,2910,.6,120)==CCPMDirect);
    assert(CCPMSelectSource(1,3000,100,2100,.4,2910,.6,120)==CCPMWave);
    assert(CCPMSelectSource(1,3000,100,2900,0,0,0,120)==CCPMSilence);
    puts("PASS 4800 stereo FFT frames, widths 1..96, wave fallback and silence");
}
int main(void) { geometry();scrub();signal(); }
