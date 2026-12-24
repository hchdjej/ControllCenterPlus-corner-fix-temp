#include "../Common/MusicMisc.h"
#include "../Common/MusicGeometry.h"
#include <assert.h>
#include <stdio.h>

#include "../MusicPlus/CCPMIdleLayout.h"
#include <string.h>

static void checkPrompt(void) {
    assert(strcmp(CCPM_IDLE_CAPTION,"saoqiang")==0);
    assert(CCPM_IDLE_PERIOD==2.8 && CCPM_IDLE_STAGGER==.13);
    assert((strlen(CCPM_IDLE_CAPTION)-1)*CCPM_IDLE_STAGGER+.14*CCPM_IDLE_PERIOD<CCPM_IDLE_PERIOD);
    assert(CCPMIdleHeight==73 && CCPMIdleGap>3);
    assert(!CCPMFitPrompt(0,140,95,80).scale && !CCPMFitPrompt(120,140,NAN,80).scale);
    CCPMIdleFit normal=CCPMFitPrompt(162,162,111,80);
    assert(normal.x==41 && normal.y==29.5 && normal.scale==1);
    puts("PASS saoqiang caption, nominal icon and text layout, timing and invalid bounds");
}

static void checkIdle(void) {
    unsigned states=0;
    for (int mode=0;mode<4;mode++) {
        CCSize grid=CCPMusicGrid(true,mode);
        assert(grid.width>0 && grid.height>0);
        for (int flags=0;flags<64;flags++) {
            bool master=flags&1,hide=flags&2,keep=flags&4,playing=flags&8,meta=flags&16;
            double seconds=flags&32 ? 165. : 0.;
            CCPMIdleState s={0};
            bool active=!master || meta || playing || seconds>0;
            CCPMUpdateIdle(&s,master,hide,keep,playing,meta,seconds);
            CCPMIdleMode initial=s.mode;
            assert(s.canReveal==(!active && hide && !keep));
            if (active) assert(initial==CCPMNowPlaying);
            else if (!hide) assert(initial==CCPMIdlePrompt);
            else assert(initial==(keep?CCPMIdleButtons:CCPMIdleEmpty));
            for (int t=1;t<=50;t++) {
                CCPMTapTwice(&s);
                CCPMUpdateIdle(&s,master,hide,keep,playing,meta,seconds);
                bool revealed=initial==CCPMIdleEmpty && (t%2);
                assert(s.mode==(revealed?CCPMIdlePrompt:initial));
                assert(s.revealed==revealed);
                states++;
            }
        }
    }
    CCPMIdleState s={0};
    for(int i=0;i<5;i++) {
        CCPMUpdateIdle(&s,true,true,false,false,false,.1);
        assert(s.mode==CCPMIdleEmpty);
        CCPMTapTwice(&s);
        assert(s.revealed && s.mode==CCPMIdlePrompt);
        CCPMUpdateIdle(&s,i!=0,i!=1,i==2,i==3,i==4,0);
        assert(!s.revealed && !s.canReveal);
    }
    for (int play=0;play<2;play++) {
        assert(CCPMSlotForButton(0,play)==CCPMPrevious);
        assert(CCPMSlotForButton(1,play)==(play?CCPMPause:CCPMPlay));
        assert(CCPMSlotForButton(2,play)==CCPMNext);
    }
    printf("PASS %u idle updates, all sizes, two-tap reveal, pause, hide, reset and 4 independent slots\n",states);
}
static void checkTiming(void) {
    uint32_t delays[CCPMArtFrameLimit];
    double keys[CCPMArtFrameLimit],seconds;
    assert(CCPMDelayMilliseconds(NAN)==100 && CCPMDelayMilliseconds(.01)==10 && CCPMDelayMilliseconds(0)==100);
    assert(CCPMDelayMilliseconds(.033)==33 && CCPMDelayMilliseconds(99)==60000);
    assert(!CCPMArtLength(CCPMPlanArt(0)) && !CCPMArtLength(CCPMPlanArt(2001)));
    assert(!CCPMArtLength((CCPMArtHeader){CCPMArtMagic,UINT32_MAX,UINT32_MAX}));
    assert(!CCPMArtLength((CCPMArtHeader){0,1,1}));
    assert(!CCPMArtLength((CCPMArtHeader){CCPMArtMagic,120,120}));
    for (size_t n=1;n<=CCPMArtSourceLimit;n++) {
        CCPMArtHeader h=CCPMPlanArt(n);
        size_t length=CCPMArtLength(h);
        assert(length<=CCPMArtMaxBytes && length>0);
        assert(h.count==(n<120?n:120) && h.side>=72 && h.side<=120);
        size_t visited=0;
        uint64_t total=0;
        for(size_t i=0;i<h.count;i++) {
            size_t start=CCPMFirstFrame(i,n,h.count),end=CCPMFirstFrame(i+1,n,h.count);
            assert(start==visited && start<end);
            delays[i]=0;
            for(size_t j=start;j<end;j++) {
                uint32_t ms=(j%2)?16:120;
                total+=ms;
                delays[i]+=ms;
                visited++;
            }
        }
        assert(visited==n && CCPMArtTimes(delays,h.count,keys,&seconds));
        assert(fabs(seconds*1000.-total)<1e-6);
        assert(keys[0]==0 && keys[h.count-1]<1);
        for(size_t i=1;i<h.count;i++) assert(keys[i]>keys[i-1]);
        delays[h.count-1]=0;
        assert(!CCPMArtTimes(delays,h.count,keys,&seconds));
    }
    puts("PASS 2000 frame counts, time boundaries, duration preservation, invalid headers, size limits");
}
int main(void) { checkPrompt(); checkIdle(); checkTiming(); }
