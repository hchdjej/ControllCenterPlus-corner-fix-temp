#include "../Common/ConnectionInteraction.h"
#include <stdio.h>
#include <assert.h>

static double cx(CCRect r) { return r.x+r.width*.5; }
static int near(double a,double b) { return fabs(a-b)<1e-6; }

// Middle row center samples at the end of the temporary drawing, then
// at the native handoff. Units are MOV pixels. Use a single scale for the
// entire fixture. This is not a claim about the phone's native resolution.
static void checkVideo(void) {
    const double frames[][3]={{2.2,171.5,522},{6.3,171,522},{8.2333,171,522},
        {10.4667,171.5,522},{12.2333,171.5,522},{14.7,171,522},
        {17.0667,171.5,522},{18.9333,171.5,522},{20.7,171.5,522}};
    double before=0,after=0;
    for (unsigned f=0;f<sizeof(frames)/sizeof(frames[0]);f++) {
        // At handoff the panel spans [77,810) by [488,1434) MOV pixels.
        CCPExpandedLayout raw={.panel={38.5,244,366.5,473}};
        const int positions[]={0,1,3,2,4,5};
        for (int i=0;i<6;i++) {
            int j=positions[i];
            raw.slot[i]=(CCRect){frames[f][1+j%2]*.5-31,294+j/2*136,62,62};
        }
        // The old completeness check did not detect the shared offset.
        assert(CCPLayoutComplete(raw));
        CCPFlightFrame wrong={.panel=raw.panel,.icon=raw.slot[CCPWifi]};
        assert(CCPRevealAt(wrong,raw.slot[CCPWifi],1,true).title==0);
        CCPExpandedLayout fixed=raw;
        assert(CCPFitExpandedGrid(&fixed));
        for (int i=0;i<6;i++) {
            double x=positions[i]%2?619.:268.5;
            before=fmax(before,fabs(2*cx(raw.slot[i])-x));
            after=fmax(after,fabs(2*cx(fixed.slot[i])-x));
            assert(near(raw.slot[i].y,fixed.slot[i].y));
            CCRect tile={38+190*(i%2),184+95*(i/2),177,81};
            CCRect glyph={tile.x+11,tile.y+11,58,58};
            CCPRevealPlan plan=CCPPlanReveals(tile,glyph,fixed,i);
            for (int op=0;op<=1;op++) {
                CCPMotionStart start={.from=1-op,.opening=op,.press=op*.075,.lift=op};
                CCPMotionSample end=CCPMotionAt(start,tile,glyph,fixed,i,&plan,op);
                for (int j=0;j<6;j++) {
                    assert(near(end.face[j].title,1));
                    assert(near(end.face[j].icon,j!=i));
                }
            }
        }
        CCPExpandedLayout second=fixed;
        assert(CCPFitExpandedGrid(&second) && !CCPLayoutChanged(&second,&fixed));
    }
    assert(before>95 && after<1);
    printf("IMG_2215: 9 fixtures x 6 origins x 2 directions, max horizontal error %.2f -> %.2f MOV pixels (model)\n",before,after);
}
static void checkRejection(void) {
    for (int landscape=0;landscape<=1;landscape++) {
        CCPExpandedLayout original=CCPInitialLayout(landscape?(CCRect){0,0,844,390}:(CCRect){0,0,390,844});
        CCPExpandedLayout good=original;
        assert(CCPFitExpandedGrid(&good) && !CCPLayoutChanged(&good,&original));
        for (int i=0;i<6;i++) {
            for (int fault=0;fault<5;fault++) {
                CCPExpandedLayout bad=original;
                if (fault==0) bad.slot[i].x+=12;
                if (fault==1) bad.slot[i].y-=14;
                if (fault==2) bad.slot[i]=bad.slot[(i+1)%6];
                if (fault==3) bad.slot[i].x=NAN;
                if (fault==4) bad.slot[i].width=0;
                CCPExpandedLayout copy=bad;
                assert(!CCPFitExpandedGrid(&bad) && !memcmp(&copy,&bad,sizeof(bad)));
            }
        }
        CCRect tmp=good.slot[0];good.slot[0]=good.slot[5];good.slot[5]=tmp;
        assert(CCPFitExpandedGrid(&good) && good.slot[5].x==tmp.x && good.slot[5].y==tmp.y);
    }
}
static void checkReturn(void) {
    for (unsigned bits=0;bits<64;bits++) for (int retries=0;retries<=6;retries++) {
        bool current=bits&1,attached=bits&2,opening=bits&4;
        bool returning=bits&8,ready=bits&16,scheduled=bits&32;
        CCPReturnAction action=CCPReturnStep(current,attached,opening,returning,ready,scheduled,retries);
        assert((action==CCPReleaseGate)==(current && !opening &&
            (!attached || (!returning && !scheduled && (ready || !retries)))));
        assert((action==CCPWaitForLayout)==(current && attached && !opening &&
            !returning && !ready && !scheduled && retries>0));
        assert(CCPHandOffOnTouch(current,attached,opening,returning,ready)==((bits&31)==27));
    }
    assert(!CCPFreshPress(0,0,1));
    assert(!CCPFreshPress(1,1.2,1.4));
    assert(CCPFreshPress(1,1.2,1.28));
    assert(CCPFreshPress(1,0,1.29));
    assert(!CCPFreshPress(1,0,2.7));
    puts("Invalid layouts, reordered buttons, stale gestures, touch handoff and bounded return passed");
}
static void checkIdle(void) {
    unsigned scenarios=0;
    for (int hz=30;hz<=120;hz+=30) for (int start=0;start<=hz;start++)
        for (int end=0;end<=hz;end++) for (int busy=0;busy<2;busy++) {
            int count=0;
            for (int i=0;i<=hz;i++) {
                double now=i/(double)hz,free=busy?.001:.008;
                CCPIdleAction action=CCPIdleStep(count,now,free,true,i<end,i>=start);
                if (action==CCPStopIdle) break;
                if (action==CCPSkipIdle) continue;
                assert(i<start && !busy && now>=.08 && now<.90);
                assert(++count<=2*CCPCount);
            }
            if (start==hz && end==hz && !busy) assert(count==2*CCPCount);
            if (start==0 || busy) assert(count==0);
            scenarios++;
        }
    assert(CCPIdleStep(0,.15,.02,false,true,false)==CCPStopIdle);
    assert(CCPIdleStep(0,.15,.006,true,false,false)==CCPCopyIdle);
    assert(CCPIdleStep(0,.15,.006,true,true,false)==CCPSkipIdle);
    for (int i=0;i<2;i++) {
        assert(CCPTrackSteps(i,60,false)==CCPIntervals(i));
        assert(CCPTrackSteps(i,120,true)==CCPIntervals(i));
        assert(CCPTrackSteps(i,120,false)==2*CCPIntervals(i));
    }
    assert(CCPIdleStep(0,.15,.02,true,true,true)==CCPStopIdle);
    assert(CCPIdleStep(0,.15,.004,true,true,false)==CCPSkipIdle);
    assert(CCPIdleStep(0,.90,.02,true,true,false)==CCPStopIdle);
    assert(CCPIdleStep(0,.15,.008,true,true,false)==CCPCopyIdle);
    printf("Idle preparation with capture changes: %u interruption and frame budget scenarios passed\n",scenarios);
}
int main(void) { checkVideo();checkRejection();checkReturn();checkIdle(); }
