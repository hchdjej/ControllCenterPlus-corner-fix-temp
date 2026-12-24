#include "../Common/VideoExit116.h"
#include "../Common/GlowSync111.h"
#include <assert.h>
#include <stdio.h>

static void idle_and_errors(void) {
    CCVExit116 s={0};
    assert(CCVExitLimit116(s,0)==1);
    assert(!CCVExitSample116(&s,CCVHidden,false,0,false,1,1));
    assert(!CCVExitSample116(&s,CCVOpening,false,0,true,1,1));
    assert(!CCVExitSample116(&s,CCVPresented,true,.5,true,1,1));
    assert(!CCVExitSample116(&s,CCVPresented,false,NAN,true,1,1));
    assert(!CCVExitSample116(&s,CCVPresented,false,INFINITY,true,1,1));
    assert(!CCVExitSample116(&s,CCVPresented,false,-1,true,1,1));
    assert(!CCVExitSample116(&s,CCVPresented,false,1.5,true,1,1));
    assert(!CCVExitSample116(&s,CCVPresented,false,.6,true,NAN,1));
    assert(!CCVExitSample116(&s,CCVPresented,false,1,true,1,1));
    assert(!CCVExitSample116(&s,CCVPresented,false,.7,false,1,1));
    assert(!s.tracking);
    // A fast flick can commit without any interactive samples.
    assert(CCVExitSample116(&s,CCVPresented,false,0,false,1,1));
    assert(CCVExitLimit116(s,1)==1 && CCVExitLimit116(s,1.066)==0);
    assert(!CCVExitSample116(&s,CCVClosing,false,.98,true,1.08,1));
    assert(CCVExitLimit116(s,2)==0);
}
static void late_appearance(void) {
    // Reproduce the late willDisappear sequence: grid fully opaque,
    // no legacy progress setter, system transition already halfway out.
    G57Motion driver=G57Begin(false,true);
    G58Pull pull={0};
    driver=G111Read(driver,&pull,.5,true);
    assert(driver.phase==G57Leaving);
    CCVFadeHistory h={0};
    double grid=CCVPanelSignal(&h,CCVPresented,1,1,false,false);
    assert(CCVBackdropGain(grid,1)==1); // 115 path
    CCVExit116 s={0};
    assert(CCVExitSample116(&s,CCVPresented,false,.5,true,1,1));
    double half=CCVExitLimit116(s,1);
    assert(half>.3 && half<.4);
    assert(CCVExitGain116(grid,half,1)==half);
    assert(CCVExitSample116(&s,CCVPresented,false,.09,true,1.1,1));
    assert(!CCVExitSample116(&s,CCVPresented,false,1,true,1.11,1));
    assert(CCVExitLimit116(s,1.11)==0);
    assert(CCVExitSample116(&s,CCVClosing,false,.5,true,1.12,1));
    assert(CCVExitLimit116(s,1.12)==half);
    assert(CCVExitSample116(&s,CCVClosing,false,.85,true,1.13,1));
    assert(CCVExitLimit116(s,1.13)>half);
    assert(CCVExitSample116(&s,CCVClosing,false,1,true,1.14,1));
    assert(CCVExitLimit116(s,1.14)==1);
}
int main(void) {
    assert(CCVExitDirection116(true,710,800,0,-44));
    assert(!CCVExitDirection116(false,710,800,0,-44));
    assert(CCVExitDirection116(false,49,800,0,-44));
    assert(!CCVExitDirection116(true,49,800,80,-44));
    assert(!CCVExitDirection116(true,49,800,0,44));
    assert(!CCVExitDirection116(false,49,800,NAN,-44));
    idle_and_errors();
    late_appearance();
    // Opaque hosts, only a commit signal, delayed controller teardown.
    for (int pass=0;pass<2;pass++) {
        double end=pass?4.028:1.543,disappeared=pass?3.512:1.077;
        CCVExit116 trace={0};
        assert(CCVExitSample116(&trace,CCVPresented,false,0,false,disappeared,1));
        for (double now=disappeared+.067;now<end;now+=1./60.)
            assert(CCVExitGain116(1,CCVExitLimit116(trace,now),1)==0);
    }
    unsigned cycles=0;
    for (int hz=30;hz<=120;hz+=30) for(int frames=1;frames<=100;frames++)
    for(int cut=0;cut<=frames;cut++) for (int native=0;native<2;native++) {
        CCVExit116 e={0};
        CCVTransition flow={0};
        CCVMoveTo(&flow,CCVOpening);CCVMoveTo(&flow,CCVPresented);
        double last=1;
        for(int i=0;i<=cut;i++) {
            double p=1.-(double)i/frames,now=(double)i/hz;
            CCVExitSample116(&e,flow.phase,false,p,true,now,1);
            double cap=CCVExitLimit116(e,now);
            double inherited=native?CCVPanelCurve(p,false):1;
            double shown=inherited*CCVExitGain116(1,cap,inherited);
            assert(shown>=0 && shown<=last+1e-8 && fabs(shown-cap)<.0011);
            last=shown;
        }
        CCVMoveTo(&flow,CCVClosing);
        uint64_t ticket=flow.generation;
        double t=(double)cut/hz;
        assert(CCVExitSample116(&e,flow.phase,false,0,false,t,last));
        for(int i=0;i<=hz/10+1;i++) {
            double a=CCVExitLimit116(e,t+(double)i/hz);
            assert(a>=0 && a<=last+1e-8);
            last=a;
        }
        assert(last==0);
        assert(CCVMoveTo(&flow,CCVCompletionPhase(flow,ticket,false)));
        assert(!CCVMoveTo(&flow,CCVHidden)); // duplicate disappearance
        CCVMoveTo(&flow,CCVOpening);e=(CCVExit116){0};
        assert(CCVCompletionPhase(flow,ticket,false)==CCVOpening);
        assert(CCVExitLimit116(e,t+.01)==1);
        cycles++;
    }
    printf("PASS 116: late dismissal, reversals, duplicate callbacks, %u close/reopen traces at 30/60/90/120 Hz\n",cycles);
}
