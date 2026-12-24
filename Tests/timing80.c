// Stress the same eligibility and commit functions used by each producer.
#include "../Audio/FMEnergy.h"
#include <assert.h>
#include <stdio.h>
#include <inttypes.h>
static void stream(unsigned hz,bool jitter) {
    CCPMPace80 s={0};
    const unsigned ms[]={28,38,30,37,29,38};
    uint64_t t=5000,old=0,n=0,before=0,gap=0;
    for(unsigned j=0;j<hz*1200;j++) {
        t+=jitter?ms[j%6]:1000*(j+1)/hz-1000*j/hz;
        if(FMShouldAnalyzeMixer(old,t,true)) { old=t;before++; }
        if(CCPMDue80(&s,t,true)) {
            assert(CCPMDue80(&s,t,true)); // rejected data does not spend a slot
            if(s.last) {
                assert(t-s.last>=20);
                if(t-s.last>gap)gap=t-s.last;
            }
            CCPMCommit80(&s,t,true);
            assert(s.credit>=-24 && s.credit<=40);
            assert(!CCPMDue80(&s,t,true) && !CCPMDue80(&s,t-1,false));
            n++;
        }
    }
    printf("%u Hz%s over 1200s. v79 accepted %"PRIu64", v80 accepted %"PRIu64", max gap %"PRIu64" ms.\n",hz,jitter?" jitter":"",before,n,gap);
    uint64_t target=(hz<30?hz:30)*1200;
    assert(n+1>=target && n<=target+1 && gap<=50);
    assert(CCPMDue80(&s,t+3600000,true));
    CCPMCommit80(&s,t+3600000,true);
    assert(!s.credit && !CCPMDue80(&s,s.last+10,true));
    assert(CCPMDue80(&s,s.last+16,false));
    CCPMCommit80(&s,s.last+16,false);
    assert(CCPMDue80(&s,s.last+17,true));
}
int main(void){
    assert(!CCPMDue80(&(CCPMPace80){0},0,false));
    const unsigned rates[]={20,24,25,30,48,50,60,90,100,120,240,1000};
    for(unsigned i=0;i<sizeof(rates)/sizeof(*rates);i++)stream(rates[i],false);
    stream(30,true);
    return 0;
}
