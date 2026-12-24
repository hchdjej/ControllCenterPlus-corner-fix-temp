#include "../Common/VideoPlan.h"
#include "../Common/VideoCadence119.h"
#include <assert.h>
#include <stdio.h>
static void fixed(unsigned in, unsigned cap,unsigned length) {
    CCVPhaseClock119 c={0};
    CCVLoopClock114 s={0};
    double last=0,step=1./in;
    unsigned n=0;
    for(unsigned i=0;i<60*in;i++) {
        unsigned k=i%length;
        double pts=k*step;
        if(!CCVSubmitLoop114(&s,pts,(k?k-1:length-1)*step,step,in,cap,k==0)) continue;
        double due=i*step;
        double out=CCVPresent119(&c,s.last,due,last,step,in,cap);
        if(n) assert(fabs(out-last-1./fmin(in,cap))<1.e-7);
        assert(fabs(out-due)<=.501/in);
        n++;last=out;
    }
    assert(n==60*fmin(cap,in));
}
int main(void) {
    unsigned rates[]={12,15,18,20,24,25,30,60};
    for(int i=0;i<8;i++) for(int j=0;j<8;j++) for(int len=1;len<=83;len++)
        fixed(rates[i],rates[j],len);
    CCVPhaseClock119 c={0};
    assert(CCVPresent119(&c,0,0,0,.05,20,15)==0);
    assert(CCVPresent119(&c,.05,.05,.01,.05,20,12)==.05);
    assert(CCVPresent119(&c,.15,.7,.69,.05,20,12)==.7);
    assert(CCVPresent119(&c,.25,.8,.71,.1,20,12)==.8 && !c.target);
    assert(CCVPresent119(&c,NAN,.9,.81,.05,20,12)==.9 && !c.target);
    puts("PASS 119: 5312 source/target/loop combinations, unchanged admission, uniform presentation deadlines, VFR, capture and stall reset");
}
