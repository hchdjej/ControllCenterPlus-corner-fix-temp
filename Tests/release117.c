#include "../Common/VideoPanel117.h"
#include "../Common/VideoTint.h"
#include <assert.h>
#include <stdio.h>

static void resting(void) {
    // Opening with delayed rows and out-of-order progress. An attached
    // still or movie must be visible even when the last fraction is zero.
    const double trace[]={0,.01,.1,.4,.7,1,0,0,.03,.9,1,0};
    for(int panel=0;panel<3;panel++) {
        CCVPanel117 s={0};
        assert(!CCVArm117(&s,CCVHidden,false));
        assert(!CCVArm117(&s,CCVOpening,false));
        assert(!CCVArm117(&s,CCVPresented,true));
        for(int i=0;i<120;i++) {
            double p=trace[i%12];
            CCVPhase phase=i<10?CCVOpening:CCVPresented;
            assert(!CCVDrag117(&s,p));
            assert(!CCVCommit117(&s,i/60.,1));
            assert(CCVFrame117(&s,phase,false,p,i/60.)==1);
        }
        assert(CCVArm117(&s,CCVPresented,false));
        assert(!CCVDrag117(&s,0));
        assert(CCVFrame117(&s,CCVPresented,false,1,2)==1);
        assert(CCVCommit117(&s,2,1));
        assert(CCVFrame117(&s,CCVClosing,false,1,2.03)==1);
        assert(CCVFrame117(&s,CCVClosing,false,.8,2.06)==.8);
        double mid=CCVFrame117(&s,CCVClosing,false,1,2.10);
        assert(mid>0 && mid<.8);
        assert(CCVFrame117(&s,CCVClosing,false,0,2.16)==0);
        assert(CCVFrame117(&s,CCVClosing,false,1,2.17)==0);
        assert(CCVFrame117(&s,CCVHidden,false,1,2.18)==0);
    }
    CCVPanel117 fixed={0};
    assert(CCVArm117(&fixed,CCVPresented,false));
    assert(CCVFrame117(&fixed,CCVPresented,false,0,0)==1);
    assert(CCVCommit117(&fixed,0,1));
    assert(CCVFrame117(&fixed,CCVClosing,false,0,.04)>.98);
    assert(CCVFrame117(&fixed,CCVClosing,false,NAN,.22)==0);
}
int main(void) {
    resting();
    unsigned n=0;
    for (int hz=30;hz<=120;hz+=30) for(int len=1;len<=100;len++)
    for(int turn=0;turn<=len;turn++) for(int tiles=0;tiles<2;tiles++) {
        CCVPanel117 s={0};
        assert(CCVFrame117(&s,CCVPresented,false,tiles?1:NAN,0)==1);
        assert(CCVArm117(&s,CCVPresented,false));
        assert(!CCVDrag117(&s,NAN) && !CCVDrag117(&s,-.1) && !CCVDrag117(&s,1.1));
        double last=1;
        for(int i=0;i<=turn;i++){
            double p=1.-(double)i/len;
            CCVDrag117(&s,p);
            double a=CCVFrame117(&s,CCVPresented,false,tiles?p:NAN,(double)i/hz);
            assert(a>=0 && a<=last);
            last=a;
        }
        CCVPanel117 reversal=s;
        double prev=last;
        for(int i=turn;i>=0;i--) {
            double p=1.-(double)i/len;
            CCVDrag117(&reversal,p);
            double a=CCVFrame117(&reversal,CCVPresented,false,tiles?p:NAN,(double)(turn*2-i)/hz);
            assert(a>=prev && a<=1);
            prev=a;
        }
        assert(prev==1);
        double t=(double)turn/hz;
        assert(CCVCommit117(&s,t,last));
        assert(!CCVCommit117(&s,t+.1,1));
        assert(!CCVDrag117(&s,1) && !CCVArm117(&s,CCVClosing,false));
        for(int i=0;i<=hz;i++){
            double a=CCVFrame117(&s,CCVClosing,false,tiles?(i%2?.8:1.):NAN,t+(double)i/hz);
            assert(a>=0 && a<=last);
            if((double)i/hz>.21) assert(a==0);
            last=a;
        }
        s=(CCVPanel117){0};
        assert(CCVFrame117(&s,CCVOpening,false,0,t+1)==1);
        n++;
    }
    for(int wide=0;wide<2;wide++) for(int on=0;on<2;on++) {
        assert(CCVTintFor(1,true)==CCVTintConnection);
        assert(CCVTintSelection(1,true,on,wide)==0);
        assert(CCVTintSelection(5,true,on,wide)==(on?(wide?.22:.34):0));
    }
    printf("PASS 117: resting zero, delayed rows, %u interactive/reverse/reopen traces, native Connectivity colors\n",n);
}
