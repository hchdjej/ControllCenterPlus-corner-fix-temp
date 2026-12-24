#include "../Common/VideoPlan.h"
#include <assert.h>
#include <stdio.h>
#include <inttypes.h>
#ifdef NDEBUG
#error Assertions required
#endif
int main(void) {
    const double rates[]={10,12,15,20,23.976,24,25,29.97,30,50,59.94,60};
    const unsigned cap[]={12,15,18,20,30};
    unsigned long long frames=0,delivered=0,saved=0;
    unsigned scenarios=0;
    for (unsigned i=0;i<sizeof(rates)/sizeof(*rates);i++)
    for (unsigned j=0;j<sizeof(cap)/sizeof(*cap);j++)
    for (int scale=0;scale<2;scale++)
    for (int offset=0;offset<3;offset++) {
        unsigned hits=0;
        double last=0,now=0,r=rates[i],start=offset*.017;
        unsigned budget=cap[j];
        bool batch=true;
        for (int k=0;k<100*r;k++) {
            double t=start+k/r;
            if (scale) t=round(t*600.)/600.;
            assert(!CCVSubmitPTS(t,last,r,0,k==0));
            if (CCVSubmitPTS(t,last,r,budget,k==0)) {
                assert(k==0 || t>last);
                assert(!CCVSubmitPTS(t,t,r,budget,false));
                if (k>0) assert(t-last<=1./budget+1./r+.004);
                hits++;last=t;now=t;batch=true;
            } else if (CCVBatchDiscard(batch,t-now,budget)) {
                ++saved;batch=false;
            } else {
                now=t;batch=true;
            }
            frames++;
        }
        if (scale==0 && offset==0 && budget==12 && (r==29.97 || r==25))
            printf("%.3f fps, cap 12, %.2f frames/s selected over 100 s\n",r,hits/100.);
        assert(hits<=budget*100+1);
        // Timestamp quantisation can move a frame across a bucket boundary.
        assert(hits>=floor(fmin(budget,r)*100*.98));
        scenarios++;delivered+=hits;
    }
    assert(!CCVBatchDiscard(true,.1,12) && !CCVBatchDiscard(true,NAN,15));
    assert(!CCVBatchDiscard(true,.02,0) && !CCVBatchDiscard(false,0,12));
    assert(CCVSubmitPTS(0.,2.,30.,12,false) && CCVSubmitPTS(2.,1.,NAN,18,false));
    printf("PASS %u cadence scenarios, %llu inputs, %llu submissions, %llu modeled worker deferrals avoided\n",
            scenarios,frames,delivered,saved);
}
