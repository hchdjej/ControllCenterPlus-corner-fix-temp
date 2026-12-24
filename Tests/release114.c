#include "../Common/VideoSplit113.h"
#include "../Common/VideoStatus.h"
#include "../Common/ModuleGIFPlayback.h"
#include "../Common/ModuleGIFBudget.h"
#include "../Common/CornerGIF.h"
#include "../Common/ConnectionGrid.h"
#include "../Common/Display93.h"
#include "../Common/CCPMRecovery74.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>

static void videos(void) {
    CCVEnvironment e={.presented=true};
    CCVMask tiles=0;
    for(int i=4;i<20;i++) tiles|=CCVBit(i);
    CCVRequest r={.ready=tiles,.movie=tiles,.compact=tiles,.settled=true};
    for(int i=0;i<CCVCount;i++) r.sources[i]=CCVBit(i);
    CCVPlan p=CCVAllocate(e,&r);
    assert(p.total==15 && p.full==0 && p.sourceLimit==CCVBit(19));
    assert((p.live|p.sourceLimit)==tiles);
    r.sources[19]=r.sources[4];
    p=CCVAllocate(e,&r);
    assert(p.live==tiles && !p.sourceLimit && p.total==15);
    r.movie=r.ready=31u<<4;r.compact=0;
    p=CCVAllocate(e,&r);
    assert(p.full==4 && p.total==4 && !p.sourceLimit && !(p.live&CCVBit(8)));
    r.ready=r.movie=r.compact=UINT64_MAX;
    for(unsigned mode=0;mode<32;mode++) {
        e.hot=mode&1;e.reduce=mode&2;e.recording=mode&4;e.saving=mode&8;
        r.service=r.wantsMovie=mode&16;
        p=CCVAllocate(e,&r);
        assert(!(p.live&p.sourceLimit) && p.total<=15 && p.full<=4);
        if(e.hot || e.reduce) assert(!p.live && !p.sourceLimit);
    }
    uint64_t codes[CCVPages112]={0};
    for(int i=0;i<64;i++) {
        codes[i/16]=CCVSetCode(codes[i/16],i%16,CCVSourceLimit114);
        assert(CCVCode112(codes,i)==CCVSourceLimit114);
    }
    for(unsigned bits=0;bits<4096;bits++) {
        CCPGrid grid=CCPArrange(CCP_DEFAULT_ORDER,bits);
        unsigned hidden=bits>>6;
        assert(CCPGridEmpty114(grid)==(hidden==63));
        for(int i=0;i<64;i++) {
            bool include=!CCVIsSplit112(i) || grid.cell[i-CCVSplit112].w;
            assert(CCVVisible114(i,hidden)==include);
        }
    }
    puts("PASS 114: 15 sources vs 4 originals, shared feeds, 64 codes, 4096 visibility/width masks");
}

static void cadence(void) {
    const unsigned rates[]={12,15,18,20,24,25,30,50,60};
    unsigned trials=0;
    for(unsigned r=0;r<sizeof(rates)/sizeof(*rates);r++)
    for(unsigned target=12;target<=30;target+=3)
    for(unsigned frames=1;frames<=65;frames++) {
        CCVLoopClock114 clock={0};
        double prev=0,rate=rates[r];
        int accepted=0;
        for(int loop=0;loop<100;loop++) for(unsigned i=0;i<frames;i++) {
            double pts=i/rate;
            accepted+=CCVSubmitLoop114(&clock,pts,prev,1./rate,rate,target,i==0);
            prev=pts;
        }
        double expected=100.*frames*fmin(rate,target)/rate;
        assert(fabs(accepted-expected)<=1.001);
        if (rate==20 && target==12 && (frames==1||frames==6||frames==20||frames==21))
            printf("loop %u frames at 20fps, target 12: %.2f accepted/s\n",frames,accepted*rate/(frames*100));
        trials++;
    }
    for(unsigned hz=30;hz<=144;hz++) for(unsigned m=0;m<8;m++) {
        unsigned fps=CCPDisplay84(hz,m&1,m&2);
        assert(fps<=hz && fps<=120 && CCPMinimum114(fps,m&4)<=fps);
        if(m&2) assert(fps<=30);
        if(m&1) assert(fps<=60);
        if(!(m&3) && hz>=120) assert(fps==120 && CCPMinimum114(fps,m&4)==(m&4?60:80));
    }
    CCPMRenderBudget budget={0};
    for(int i=0;i<3;i++) CCPMTightFrame(&budget,1./60.,120,.0001);
    assert(budget.reduced);
    for(int i=0;i<120;i++) CCPMTightFrame(&budget,1./120.,120,.006);
    assert(!budget.reduced);
    printf("PASS 114: %u cadence trials, 30..144Hz panels, capture/thermal/power, render recovery\n",trials);
}
static void timing(void) {
    uint32_t module[100],music[100]; CCPMCornerPlan p;
    for(int i=0;i<100;i++) {
        module[i]=CCGIFDelayMS(.01);
        music[i]=CCPMDelayMilliseconds(.01);
    }
    CCGIFSchedule timeline;
    double times[CCPMArtFrameLimit],seconds;
    assert(CCGIFPlan(module,100,&timeline) && CCPMPlanCorner(music,100,300,&p));
    assert(CCPMArtTimes(p.delay,p.header.count,times,&seconds));
    assert(seconds==1. && seconds==timeline.seconds && p.header.count==25);
    assert(CCPMArtTimes(music,100,times,&seconds) && seconds==1.);
    uint32_t mixed[]={50,150,800};
    assert(CCPMArtTimes(mixed,3,times,&seconds) && times[2]==.2 && seconds==1.);
    assert(CCGIFPlan(mixed,3,&timeline) && timeline.time[3]==1.);
    for(int i=0;i<3;i++) assert(timeline.time[i]==times[i]);
    puts("PASS 114: 100 x 10ms = 1s for module, MusicPlus button and corner. 800ms last frame retained in plan");
}
static void pixels(void) {
    // Distinct solid colors test cell isolation, padded edges and delay preservation.
    CCPMArtHeader h=CCGIFSharpInput(64,512,true);
    size_t n=CCGIFLength(h),base=sizeof(h)+4*h.count;
    uint8_t *source=calloc(1,n),*scratch=malloc(4*h.side*h.side);
    assert(source && scratch);
    memcpy(source,&h,sizeof(h));
    for(unsigned i=0;i<h.count;i++) {
        uint32_t ms=10+i;
        memcpy(source+sizeof(h)+4*i,&ms,4);
        memset(scratch,i,4*h.side*h.side);
        assert(CCGIFWriteCell(h,i,scratch,4*h.side*h.side,source+base,n-base));
    }
    for(unsigned limit=1;limit<=4;limit*=2) {
        CCPMArtHeader dst=CCGIFFit114(h,limit<<20);
        size_t len=CCGIFLength(dst);
        assert(len && len<=(limit<<20));
        uint8_t *out=calloc(1,len);
        assert(out && !CCGIFScale114(dst,source,n,out,len-1,scratch,4*h.side*h.side));
        assert(CCGIFScale114(dst,source,n,out,len,scratch,4*h.side*h.side));
        assert(!memcmp(source+sizeof(h),out+sizeof(h),4*h.count));
        unsigned edge=CCGIFSheetEdge(dst);
        for(unsigned i=0;i<h.count;i++) {
            CCGIFCell c=CCGIFCellAt(CCGIFColumns(h.count),dst.side,i);
            for(unsigned y=c.y-1;y<=c.y+dst.side;y++)
                for(unsigned x=c.x-1;x<=c.x+dst.side;x++)
                    for(int k=0;k<4;k++) assert(out[base+4*(y*edge+x)+k]==i);
        }
        free(out);
    }
    free(source);free(scratch);
    puts("PASS 114: per-frame resize, timing and padded cell borders at 1/2/4 MiB");
}
static void memory(void) {
    for(unsigned big=0;big<2;big++) {
        CCPMArtHeader h=CCGIFSharpInput(64,512,big),small=CCGIFCompactPlan(h);
        for(unsigned count=1;count<=64;count++) {
            size_t before=0,after=0;
            for(unsigned i=0;i<count;i++) {
                before+=CCGIFLength(CCGIFPreferCompact(before,big)?small:h);
                size_t share=CCGIFShare114(after,count-i,big,false);
                CCPMArtHeader asset=CCGIFLength(h)<=share?h:small;
                CCPMArtHeader fit=CCGIFFit114(asset,share);
                size_t actual=CCGIFLength(fit.side?fit:asset);
                assert(actual>0 && actual<=share);
                after+=actual;
            }
            assert(after<=CCGIFLiveBudget(big));
            if(count==16) printf("16 GIFs, 64 frames, 512px, budget %.0f MiB: %.2f -> %.2f MiB (payload only)\n",
                CCGIFLiveBudget(big)/1048576.,before/1048576.,after/1048576.);
        }
        assert(CCGIFShare114(0,1,big,true)==(2u<<20));
        assert(CCGIFShare114(SIZE_MAX,0,big,false)==(1u<<20));
    }
    for(int n=2;n<=2000;n++) {
        CCPMArtHeader h=CCGIFSharpInput(n,512,true);
        for(int m=1;m<=16;m++) {
            unsigned limit=m<<20;
            CCPMArtHeader s=CCGIFFit114(h,limit);
            if(CCGIFLength(h)<=limit) assert(!s.side);
            else assert(s.count==h.count && s.side<h.side && CCGIFLength(s) && CCGIFLength(s)<=limit);
        }
    }
    puts("PASS 114: 1..64 unique simultaneous GIF requests, 2..2000 frame atlas plans");
}
int main(void) {videos();cadence();timing();memory();pixels();}
