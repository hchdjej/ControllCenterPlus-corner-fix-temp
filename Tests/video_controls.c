// Host regression models for the four reported symptoms. This executable
// uses the same policy/geometry helpers as the iOS code. It does not run UIKit.
#include "../Common/VideoLayout.h"
#include "../Common/VideoTargets.h"
#include "../Common/VideoTransition.h"
#include <assert.h>
#include <stdio.h>
static uint32_t seed=0x1625;
static unsigned draw(unsigned n) {
    seed=1664525u*seed+1013904223u;
    return (seed>>5)%n;
}
static int shown,fitCount,fadeFrames,grants,reverse;
static void pull(CCVTransition *flow,CCVEnvironment e,int frames,int cancel) {
    assert(CCVMoveTo(flow,CCVOpening));
    uint64_t early=flow->generation;
    assert(CCVNextPlayer(flow,e,1,0)==CCVDefer);
    assert(CCVMoveTo(flow,CCVPresented));
    assert(!CCVCurrentWork(*flow,early));
    uint64_t ticket=flow->generation;
    assert(CCVNextPlayer(flow,e,2000000000ULL,0)==CCVStart);
    double previous=1;
    for (int f=0;f<=frames;f++) {
        double a=(frames-f)/(double)frames,b=a*a;
        double alpha=CCVPanelOpacity(a,b,false);
        assert(alpha<=previous && alpha>=0);
        assert(fabs(CCVBackdropGain(alpha,alpha)*alpha-alpha)<1e-6);
        assert(fabs(CCVBackdropGain(alpha,.63)*.63-fmin(alpha,.63))<1e-6);
        assert(CCVPanelOpacity(a,b,true)==1);
        assert(CCVPanelOpacity(a,1,false)==1);
        previous=alpha;fadeFrames++;
    }
    assert(previous==0);
    // The captured panel briefly had no visible tiles before the OS
    // completed dismissal. The background should remain hidden throughout.
    for (int i=0;i<16;i++) assert(CCVPanelOpacity(0,0,false)==0);
    assert(CCVMoveTo(flow,CCVClosing));
    assert(CCVNextPlayer(flow,e,3000000000ULL,0)==CCVDefer && !CCVCurrentWork(*flow,ticket));
    uint64_t closing=flow->generation;
    CCVPhase end=CCVCompletionPhase(*flow,closing,cancel);
    assert(CCVMoveTo(flow,end));
    if (cancel) {
        assert(end==CCVPresented && CCVPanelOpacity(1,1,false)==1);
        assert(CCVCompletionPhase(*flow,closing,false)==CCVPresented);
        reverse++;
        CCVMoveTo(flow,CCVClosing);CCVMoveTo(flow,CCVHidden);
    }
    assert(flow->phase==CCVHidden && !CCVCanLayout(*flow));
    assert(CCVGrant(false,true,true,true,0,3)==CCVRemoteOff);
}
static void mix(CCVEnvironment e,int expanded,int remote,int duplicate) {
    int seen[CCVCount]={0},player[CCVCount]={0};
    unsigned used=0,limit=CCVLimit(e);
    int priority=CCVPriority(expanded,true);
    assert(priority==(expanded?expanded:3));
    for (int n=0;n<CCVCount;n++) {
        int i=CCVSlotAt(n,priority,CCVCount);
        assert(i>=0 && i<CCVCount && !seen[i]++);
        int id=duplicate?i%2:i;
        if (remote && i==3) {
            unsigned grant=CCVGrant(true,true,true,true,used,limit);
            assert(grant==(used<limit?CCVRemoteMovie:CCVRemotePoster));
            if (grant==CCVRemoteMovie) {used++;grants++;}
            continue;
        }
        CCVAction a=CCVDecide(e,i,true,true,true,true,player[id],used);
        assert(a!=CCVHide);
        if (a==CCVPlay) {assert(!player[id]);player[id]=1;used++;}
        if (a==CCVShare) assert(player[id]);
        if (n==1 && limit>=2) assert(a==CCVPlay || a==CCVShare);
        if (i==4 && expanded==4 && limit>=2) {
            for (int j=0;j<9;j++) assert(CCVDecide(e,4,true,true,true,true,player[id],used)==CCVShare);
        }
        assert(used<=limit);
    }
    assert(used<=limit && (!limit || used>0));
    assert(CCVGrant(true,false,true,true,0,limit)==CCVRemoteOff);
    assert(CCVGrant(true,true,false,true,0,limit)==CCVRemoteOff);
    assert(CCVGrant(true,true,true,false,0,limit)==CCVRemotePoster);
}
static void activities(double w,int count,int offset) {
    double h=56+draw(32);
    assert(!CCVActivityFits(38,38,w,true,true,false));
    assert(!CCVActivityFits(w-42,60,w,false,true,true));
    assert(!CCVActivityFits(w,700,w,false,true,false));
    assert(!CCVActivityFits(w,60,w,false,false,false));
    assert(!CCVActivityFits(NAN,70,w,true,true,false));
    int visible=0;
    for (int i=0;i<count;i++) {
        double width=w-32-draw(23);
        double y=(i-offset)*(h+12.);
        if (y+h<=0 || y>=9*(h+12.)) continue;
        assert(CCVActivityFits(width,h,w,true,true,false));
        assert(CCVActivityFits(width,h,w,false,true,false));
        assert(CCVPill(width,h,0)==h/2);
        assert(CCVPill(width,h,200)==h/2);
        assert(CCVPill(width,h,17)==17);
        visible++;
    }
    assert(visible==(count-offset<9?count-offset:9));
    shown+=visible;
}
static void header(double width,double height,double originalX,double artWidth) {
    double left=-width*.5,top=-height*.5,y=-18.48;
    CCVArtworkFit f=CCVFitArtwork(originalX,y,artWidth,36.96,left,top,width,height);
    assert(f.scale>0 && f.scale<=1);
    double x0=originalX*f.scale+f.dx,x1=(originalX+artWidth)*f.scale+f.dx;
    double y0=y*f.scale+f.dy,y1=-y*f.scale+f.dy;
    assert(x0>=left+1.999 && x1<=left+width-1.999);
    assert(y0>=top+1.999 && y1<=top+height-1.999);
    assert(fabs(x0+x1)<1e-6 && fabs(y0+y1)<1e-6);
    fitCount++;
}
int main(void) {
    assert(CCVModule("com.apple.control-center.Volume")==3);
    assert(CCVModule("com.apple.mediaremote.controlcenter.audio")==3);
    assert(CCVModule("com.apple.control-center.Focus")==4);
    assert(CCVModule("com.apple.control-center.Shazam")==10);
    assert(CCVModule("com.apple.MusicRecognitionModule")==10);
    assert(CCVModule("com.example.fakeVolume")==-1);
    assert(CCVFitArtwork(NAN,0,30,30,0,0,36,36).scale==1);
    for (int run=0;run<500;run++) {
        CCVEnvironment e={true,run>=250,false,false,false};
        CCVTransition flow={0};
        for (int j=0;j<3;j++) pull(&flow,e,5+draw(e.recording?14:30),j==1 && run%2==0);
        const double sizes[]={320,375,390,393,414,428,430};
        double viewport=sizes[draw(7)];
        activities(viewport,9,0);
        int count=10+(int)draw(24);
        activities(viewport,count,(int)draw(count));
        // Luu Quang: root cx -12, radius 18.48, label centre 81.98,
        // label width 72 in a nominal 48-pt package.
        header(48,48,-54.48,112.46);
        header(36+draw(140),28+draw(45),-(double)draw(70),68+draw(116));
        for (int v=0;v<4;v++) {
            const int w[]={76,170,106,288},h[]={170,76,288,106};
            CCVShape mask=CCVClipShape(w[v],h[v],draw(80),15,15);
            assert(mask.radius<=fmin(w[v],h[v])*.5 && mask.corners==15);
            assert(CCVSingleVolume(true,false) && !CCVSingleVolume(true,true));
            assert(CCVSingleVolume(false,true));
            assert(CCVDetachedTrack(1,2,w[v]-2,h[v]-1,w[v],h[v]));
            assert(!CCVDetachedTrack(0,h[v]*.55,w[v],h[v],w[v],h[v]));
            assert(!CCVDetachedTrack(0,0,w[v]*.4,h[v],w[v],h[v]));
            assert(!CCVDetachedTrack(NAN,0,w[v],h[v],w[v],h[v]));
            assert(CCVCanRestore(.48,.48) && !CCVCanRestore(.85,.48));
        }
        for (int state=0;state<4;state++) {
            e.hot=state==1;e.saving=state==2;e.reduce=state==3;
            for (int remote=0;remote<2;remote++) {
                mix(e,0,remote,run%3==0);mix(e,4,remote,run%4==0);
                mix(e,10,remote,run%5==0);mix(e,3,remote,run%7==0);
            }
        }
    }
    printf("PASS 500 panel scenarios (250 normal + 250 capture), 1500 pulls, %d cancellations, %d fade samples, %d Focus rows, %d artwork fits, %d remote video grants\n",
           reverse,fadeFrames,shown,fitCount,grants);
}
