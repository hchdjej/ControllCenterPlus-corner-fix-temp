#include "../Common/GlowTransition.h"
#include <assert.h>
#include <stdio.h>
int main(void) {
    assert(CCGVisibility(NAN)==0 && CCGVisibility(-5)==0 && CCGVisibility(9)==1);
    for(int rate=60;rate<=120;rate+=60) {
        for(int kind=0;kind<7;kind++) {
            CCGGate gate={CCGOpening,1,false};
            assert(CCGReadGate(&gate,0,false) && !gate.alpha);
            assert(!CCGReadGate(&gate,NAN,false));
            double samples[121]={0};
            for(int step=1;step<=rate;step++) {
                double p=(double)step/rate;
                CCGReadGate(&gate,p,false);
                samples[step]=gate.alpha;
                assert(gate.alpha>=samples[step-1] && gate.alpha<=1);
                assert(gate.alpha-samples[step-1]<2.04/rate);
                if(p<=.13) assert(gate.alpha==0);
                if(p>=.87) assert(gate.alpha==1);
            }
            gate.stage=CCGShown;
            for(int n=0;n<100;n++) {
                gate.stage=CCGClosing;
                for(int step=rate;step>=0;step--) {
                    CCGReadGate(&gate,(double)step/rate,true);
                    assert(gate.alpha==samples[step]);
                }
                assert(!CCGReadGate(&gate,1,true) && gate.alpha==0);
                for(int step=0;step<=rate;step++) {
                    CCGReadGate(&gate,(double)step/rate,true);
                    assert(gate.alpha==samples[step]);
                }
            }
            gate.alpha=0;
            assert(!CCGReadGate(&gate,.98,false) && gate.alpha==0);
            gate.stage=CCGHidden;
            assert(!CCGReadGate(&gate,.6,true) && gate.alpha==0);
        }
    }
    puts("PASS reversible glow visibility, endpoint resets, invalid samples and 1400 simulated 60/120 Hz reversals");
}
