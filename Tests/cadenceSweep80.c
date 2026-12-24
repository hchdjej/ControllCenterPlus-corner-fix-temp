// Pressure test regular audio blocks against a separate 30 Hz consumer.
// No measured device timing. One slot overwrites unsent frames.
#include "../Audio/FMEnergy.h"
#include <assert.h>
#include <stdio.h>
#include <inttypes.h>
typedef struct {uint64_t n,fresh,offers,accepted,maxAge,expired,repeats;} Metrics;
static Metrics trial(unsigned rate,unsigned frames,unsigned skew,bool jitter,bool revised){
    Metrics s={0};CCPMPace80 clock={0};uint64_t i=1,stamp=0,seen=0;
    for(unsigned j=1;j<=3600;j++) {
        uint64_t now=5000u+skew+(j*1000u)/30u;
        if(jitter)now+=(j*7u)%11u;
        for(;;) {
            uint64_t next=5000u+(i*frames*1000u+rate/2)/rate;
            if(next>now)break;
            if(revised?CCPMMixerDue80(&clock,next,true):FMShouldAnalyzeMixer(stamp,next,true)){
                if(revised)CCPMCommit80(&clock,next,true);
                stamp=next;s.accepted++;
            }
            i++;s.offers++;
        }
        if(j<=30)continue;
        assert(stamp && now>=stamp);
        uint64_t age=now-stamp;
        s.n++;s.fresh+=stamp!=seen;s.repeats+=stamp==seen;
        if(age>s.maxAge)s.maxAge=age;
        s.expired+=age>120;seen=stamp;
    }
    assert(!s.expired && s.n==s.repeats+s.fresh);
    assert(!revised || s.accepted<=3880);
    return s;
}
int main(void) {
    const unsigned rates[]={44100,48000};
    const unsigned blocks[]={128,256,480,512,960,1024,2048};
    for(unsigned k=0;k<2;k++)for(unsigned j=0;j<7;j++) {
        uint64_t sum[2]={0},seen[2]={0},maxAge[2]={0},offers[2]={0};
        for(unsigned d=0;d<34;d++)for(unsigned q=0;q<2;q++)for(unsigned v=0;v<2;v++) {
            Metrics m=trial(rates[k],blocks[j],d,q,v);
            sum[v]+=m.n;seen[v]+=m.fresh;offers[v]+=m.accepted;
            if(m.maxAge>maxAge[v])maxAge[v]=m.maxAge;
        }
        assert(sum[0]==sum[1] && seen[1]>=seen[0] && maxAge[1]<=maxAge[0]);
        printf("%5u %4u n=%"PRIu64" fresh=%"PRIu64"->%"PRIu64" accepted=%"PRIu64"->%"PRIu64" maxAge=%"PRIu64"->%"PRIu64"ms\n",rates[k],blocks[j],sum[0],seen[0],seen[1],offers[0],offers[1],maxAge[0],maxAge[1]);
    }
    return 0;
}
