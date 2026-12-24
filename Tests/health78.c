#include "../Common/CCPMHealth78.h"
#include "../Common/CCPMLiveSpectrum78.h"
#include <stdio.h>
#include <assert.h>
static bool output(FMProfile *p) {
    for(unsigned j=0;j<8;j++)if (p->words[j])return true;
    return false;
}
static void scaleSwap(void) {
    // Compare v77's shared envelope to independent FFT/amplitude histories.
    FMEnvelope legacy={0};
    CCPMMeasured m={0};FMProfile packet={0};
    float x[72];
    unsigned before=0,after=0;
    for (unsigned i=0;i<3000;i++) {
        for (unsigned k=0;k<72;k++)x[k]=800+(i%19);
        double t=100.+i;
        assert(FMAnalyze(&legacy,x,72,48000,true,t,1,&packet));
        assert(CCPMMeasure(&m,x,72,48000,true,true,t,1,&packet));
        for (unsigned k=0;k<72;k++)x[k]=.01f+.001f*(k%7);
        assert(FMAnalyze(&legacy,x,72,0,false,t+.15,2,&packet));
        before+=output(&packet);
        assert(CCPMMeasure(&m,x,72,0,false,true,t+.15,2,&packet));
        after+=output(&packet);
    }
    assert(!before && after==3000);
    printf("PASS changed numeric scale, first nonzero row after FFT: shared %u/3000, separate %u/3000.\n",before,after);
}
static void delivery(void) {
    float x[512]={0};CCPMNativeSlot s={0};CCPMLocalProfile p={0};
    x[15]=.5;
    assert(!CCPMNativePush(&s,NULL,512,48000,1000,true));
    assert(!CCPMNativePush(&s,x,1,48000,1000,true));
    assert(!CCPMNativePush(&s,x,512,NAN,1000,true));
    assert(CCPMNativePush(&s,x,512,48000,1000,true));
    assert(!CCPMNativeRead(&p,&s,999));
    assert(CCPMNativeRead(&p,&s,1120));
    assert(!CCPMNativeRead(&p,&s,1120));
    assert(!CCPMNativePush(&s,x,512,48000,1030,true));
    assert(CCPMNativePush(&s,x,512,48000,1031,true));
    assert(!CCPMNativeRead(&p,&s,1152));
    unsigned accepted=0,low=0,full=0;
    double last=0;
    for (unsigned i=0;i<72000;i++){
        uint64_t t=4000+i*1000ull/120;
        accepted+=CCPMNativePush(&s,x,512,48000,t,true);
        if (!(i%4)){
            bool refresh=CCPMParticleTint78(false,true,true,last,t*.001);
            if (refresh) {low++;last=t*.001;}
            full+=CCPMParticleTint78(false,true,false,last,t*.001);
        }
    }
    assert(accepted==18000 && full==18000 && low==9000);
    assert(CCPMParticleTint78(true,false,true,1,1));
    assert(!CCPMParticleTint78(false,false,true,1,2));
    printf("PASS 72000 FFT offers at 120 Hz, %u paced admissions, gradient refreshes %u/%u. No stale or future sample.\n",accepted,low,full);
}
static void capture(void) {
    CCPMDiscovery d={0};
    assert(CCPMDiscoveryDue78(&d,1000,0,true,true));
    assert(!CCPMDiscoveryDue78(&d,1100,0,false,true));
    for(unsigned i=0;i<30000;i++) {
        uint64_t t=2000+i*1200ull;
        assert(!CCPMDiscoveryDue78(&d,t,t,false,true));
        assert(!CCPMDiscoveryDue78(&d,t+249,t,false,true));
        assert(CCPMDiscoveryDue78(&d,t+350,t,false,true));
        assert(!CCPMDiscoveryDue78(&d,t+700,t,false,true));
    }
    CCPMHealth78 h={0};
    for(unsigned i=0;i<12000;i++){
        uint64_t start=60000+i*4000ull;
        unsigned mode=2+(i&1);
        for(unsigned k=0;k<=30;k++)CCPMHealthTick78(&h,start+k*1000/30,mode,4);
        uint64_t w=CCPMHealthWord78(&h);
        assert((w>>24)==start+1000 && (w&7)==4 && ((w>>3)&127)==30 && !(w&0xfffc00));
        CCPMHealthTick78(&h,start+2580,mode,0);
        assert(((CCPMHealthWord78(&h)>>10)&16383)==15);
        CCPMHealthTick78(&h,start+2710,mode,2);
        assert(h.source==2 && !h.gap);
        CCPMHealthTick78(&h,start+3000,0,1);
        assert(!CCPMHealthWord78(&h));
    }
    puts("PASS 30000 capture gaps with single early discovery. 12000 mode, age, source, cadence, empty and recovery reports.");
}
int main(void){scaleSwap();delivery();capture();}
