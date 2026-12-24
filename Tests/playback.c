#include "../Common/ConnectionInteraction.h"
#include <assert.h>
#include <stdio.h>

static int near(double x,double y) { return fabs(x-y)<1e-8; }

static void timing(void) {
    unsigned cases=0;
    for (int op=0;op<=1;op++) for (int hz=60;hz<=120;hz+=30)
        for (int delay=0;delay<=160;delay+=2) for (int skip=0;skip<=8;skip++) {
            double duration=CCPFlightDuration(!op,op),start=123.0;
            double queued=start+delay*.001,committed=queued+.003;
            CCPPlayback c={.duration=duration};
            // No displayed movement while creating snapshots or arranging controls.
            assert(CCPPlaybackFraction(c,queued)==0 && CCPPlaybackBegin(c)==0);
            CCPMarkSubmitted(&c,queued);
            assert(CCPPlaybackBegin(c)==0 && CCPPlaybackFraction(c,queued)==0);
            double t=committed+skip/(double)hz;
            CCPResolveEpoch(&c,committed,t,t+.004);
            assert(near(CCPPlaybackBegin(c),committed));
            assert(CCPPlaybackFraction(c,committed)==0);
            for (int n=0;n<=hz*duration+1;n++) {
                double elapsed=n/(double)hz;
                double f=CCPPlaybackFraction(c,committed+elapsed);
                assert(near(f,CCPUnit(elapsed/duration)));
                double expected=CCPFlightProgress(!op,op,elapsed,duration);
                assert(near(expected,CCPFlightProgress(!op,op,f*duration,duration)));
                // Even a late measurement must use the original epoch.
                CCPMarkSubmitted(&c,t+.055);
                CCPResolveEpoch(&c,t+.061,t+.075,t+.099);
                assert(near(c.epoch,committed) && near(c.submitted,queued));
            }
            // If the compositor does not expose an epoch, a missed observer
            // callback cannot postpone a correction by several frames.
            for (int past=-1;past<=1;past++) {
                CCPPlayback fallback={.duration=duration};
                CCPMarkSubmitted(&fallback,queued);
                double display=queued+past*skip/(double)hz;
                CCPResolveEpoch(&fallback,0,display,queued+1);
                assert(fallback.epoch>=queued && fallback.epoch<=queued+1./60.);
                if (past<=0) assert(fallback.epoch==queued);
            }
            cases++;
        }
    CCPPlayback zero={0};
    assert(CCPPlaybackFraction(zero,2)==0);
    CCPMarkSubmitted(&zero,1);
    assert(CCPPlaybackFraction(zero,1)==1);
    printf("Playback: %u timing cases including 0..160 ms setup and 0..8 missed callbacks passed\n",cases);
}
static void events(void) {
    for (int d=0;d<=1;d++) {
        assert(CCPSameTransition(true,true,d,d));
        assert(!CCPSameTransition(true,true,d,!d));
        assert(!CCPSameTransition(false,true,d,d));
        assert(!CCPSameTransition(true,false,d,d));
    }
    const unsigned all=(1u<<CCPCount)-1u;
    for (unsigned bits=0;bits<=all;bits++) {
        assert(CCPQueueCell(bits,-1)==all && CCPQueueCell(bits,CCPCount)==all);
        for (int k=0;k<CCPCount;k++) {
            unsigned result=CCPQueueCell(bits,k);
            assert(result==(bits|(1u<<k)) && result==CCPQueueCell(result,k));
        }
    }
    puts("Repeated events and coalescing passed");
}
static unsigned total,submitted;
static bool recording;
static void verify(const double *v,int steps,CCPTrackSpan span,const double *visibility,int account) {
    int indices[CCPMaxSteps+1];
    int count=CCPSpanIndices(span,steps,indices);
    assert(count>=1 && count<=steps+1 && indices[count-1]==steps);
    if (count>1) assert(indices[0]==0);
    if (account) { total+=steps+1; submitted+=count>1?count:0; }
    for (int i=0;i<count-1;i++) assert(indices[i]<indices[i+1]);
    int j=0;
    for (int i=0;i<=steps;i++) {
        if (visibility && visibility[i]==0 && (i==0 || visibility[i-1]==0) &&
            (i==steps || visibility[i+1]==0)) continue;
        if (count==1) { assert(near(v[steps],v[i])); continue; }
        while (j+1<count && indices[j+1]<i) ++j;
        assert(j+1<count);
        int l=indices[j],r=indices[j+1];
        double value=v[l]+(v[r]-v[l])*(i-l)/(r-l);
        assert(near(value,v[i]));
    }
}
static void checkTrackSet(CCPMotionStart start,CCRect tile,CCRect icon,CCPExpandedLayout l,int k,int account) {
    CCPRevealPlan plan=CCPPlanReveals(tile,icon,l,k);
    CCPMotionSample a[CCPMaxSteps+1];
    double v[CCPMaxSteps+1],mask[CCPMaxSteps+1],label[CCPMaxSteps+1];
    int n=CCPTrackSteps(start.opening,120,recording);
    for(int i=0;i<=n;i++) {
        a[i]=CCPMotionAt(start,tile,icon,l,k,&plan,(double)i/n);
        mask[i]=a[i].flight.siblings;
        label[i]=a[i].flight.label;
    }
    CCPTrackSpan travel=CCPTravelSpan(a,n);
    CCPTrackSpan visible=CCPVisibleSpan(mask,n),text=CCPVisibleSpan(label,n);
    CCPTrackSpan zoom=start.press?text:(CCPTrackSpan){0,0};
    CCPTrackSpan canvas={0,(start.opening || start.reversed)?n:0};
    // Values here mirror the 22 themed tracks in installTracks. Compare
    // the components of the submitted geometry at every original knot.
#define TRACK(expr,span,limit,count) do { \
    for (int i=0;i<=n;i++) v[i]=(expr); \
    verify(v,n,span,limit,count); \
} while (0)
#define SCALAR(expr) TRACK(expr,CCPChangingSpan(v,n),NULL,account)
#define P a[i].flight.panel
#define G a[i].flight.icon
#define SCALE (1-a[i].press*(1-CCPFade(a[i].p,0,.36)))
    TRACK(P.x,travel,NULL,account);
    TRACK(P.y,travel,NULL,0);
    TRACK(P.width,travel,NULL,0);
    TRACK(P.height,travel,NULL,0);
    TRACK(P.x+P.width*.5,travel,NULL,account);
    TRACK(P.y+P.height*.5,travel,NULL,0);
    SCALAR(fmin(fmin(P.width,P.height)*.5,19+23*a[i].p));
    SCALAR(mask[i]);
    TRACK(P.x,visible,mask,account);
    TRACK(P.y,visible,mask,0);
    TRACK(P.width,visible,mask,0);
    TRACK(P.height,visible,mask,0);
    SCALAR(label[i]);
    TRACK(SCALE,zoom,label,account);
    TRACK(G.x+G.width*.5+(tile.x+tile.width*.5-icon.x-icon.width*.5)*SCALE,text,label,account);
    TRACK(G.y+G.height*.5,text,label,0);
    TRACK(G.x+G.width*.5,travel,NULL,account);
    TRACK(G.y+G.height*.5,travel,NULL,0);
    TRACK(G.width,travel,NULL,account);
    for (int b=0;b<CCPCount;b++) {
        if (k!=b) SCALAR(a[i].face[b].icon);
        SCALAR(a[i].face[b].title);
    }
    TRACK(a[i].settle+a[i].lift+(start.reversed?a[i].carry:0),canvas,NULL,account);
#undef SCALE
#undef P
#undef G
#undef TRACK
#undef SCALAR
}
static void interruptions(void) {
    CCPExpandedLayout layout=CCPInitialLayout((CCRect){0,0,443,960});
    unsigned checks=0;
    for (int k=0;k<CCPCount;k++) for (int op=0;op<=1;op++) {
        CCRect tile={38+190*(k%2),184+95*(k/2),177,81};
        CCRect icon={tile.x+11,tile.y+11,58,58};
        CCPMotionStart s={.from=1-op,.opening=op,.press=op*.075,.lift=op};
        CCPRevealPlan plan=CCPPlanReveals(tile,icon,layout,k);
        int steps=CCPTrackSteps(op,120,recording);
        CCRect panels[CCPMaxSteps+1];
        for (int i=0;i<=steps;i++)
            panels[i]=CCPMotionAt(s,tile,icon,layout,k,&plan,(double)i/steps).flight.panel;
        assert(near(CCPDisplayedFraction(panels,steps,(CCRect){0},.23),.23));
        assert(near(CCPDisplayedFraction(panels,steps,(CCRect){1500,800,50,50},.42),.42));
        for (int i=0;i<steps;i++) for (int j=0;j<8;j++) {
            double u=j/8.,t=(i+u)/steps;
            CCRect shown=CCPInterpolateRect(panels[i],panels[i+1],u);
            for (int gap=0;gap<=8;gap++) {
                double clock=CCPUnit(t+gap/(double)steps);
                double match=CCPDisplayedFraction(panels,steps,shown,clock);
                assert(match>=0 && match<=1);
                int from=(int)fmin(steps-1,floor(match*steps));
                CCRect recovered=CCPInterpolateRect(panels[from],panels[from+1],match*steps-from);
                assert(near(shown.x,recovered.x) && near(shown.y,recovered.y));
                assert(near(shown.width,recovered.width) && near(shown.height,recovered.height));
                if (!gap) assert(near(match,t));
                checks++;
            }
        }
    }
    printf("Interrupted transitions: %u displayed panel positions recovered with delayed frames\n",checks);
}
static void compression(void) {
    double one[]={1};
    verify(one,0,CCPChangingSpan(one,0),NULL,0);
    verify(one,0,CCPVisibleSpan(one,0),NULL,0);
    for (int h=0;h<2;h++) for (int k=0;k<CCPCount;k++) {
        CCPExpandedLayout l=CCPInitialLayout(h?(CCRect){0,0,960,443}:(CCRect){0,0,443,960});
        CCRect tile={38+190*(k%2),184+95*(k/2),177,81};
        if (h) tile=(CCRect){38+190*(k%3),84+95*(k/3),177,81};
        CCRect icon={tile.x+11,tile.y+11,58,58};
        for (int op=0;op<=1;op++) {
            CCPMotionStart s={.from=1-op,.opening=op,.press=op*.075,.lift=op};
            checkTrackSet(s,tile,icon,l,k,!h);
            for (int j=1;j<=49;j++) {
                CCPMotionStart back={.from=j/50.,.press=.062,.opacity=1-j/50.,
                                     .opening=op,.lift=.25,.reversed=true};
                checkTrackSet(back,tile,icon,l,k,0);
            }
        }
    }
    assert(submitted<total && total==6*22*(recording?27+22:53+43));
    printf("Tracks: %u -> %u submitted values for 6 opens and 6 closes, %.1f%% fewer. All visible knots matched.\n",
        total,submitted,100.-100.*submitted/total);
}
int main(void) {
    timing();
    events();
    interruptions();
    compression();
    unsigned baseline=submitted;
    total=submitted=0;
    recording=true;
    interruptions();
    compression();
    assert(submitted<baseline && baseline==5389);
    printf("60 Hz or capture: %u vs %u values, %.1f%% fewer than 1.2.6-12.\n",
        submitted,baseline,100.-100.*submitted/baseline);
}
