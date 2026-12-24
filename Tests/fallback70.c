#include "../MusicPlus/AlbumSignal.h"
#include "../Audio/FMEnergy.h"
#include "../Audio/FMDisplayDSP.h"
#include "../Common/CCPMContinuity.h"
#include "../Audio/CCPMPCM.h"
#include <stdio.h>
#include <assert.h>

static void testWave(void) {
    float mags[64]={0},raw[64],rings[72],shaped[72];
    double levels[72];
    FMEnvelope env={0};
    FMProfile profile={0};
    for(unsigned j=0;j<600;j++){
        uint64_t ms=30000+j*34;
        bool silent=j>=300 && j<400;
        memset(mags,0,sizeof(mags));
        if (!silent) mags[j%64]=.2f;
        assert(FMAnalyze(&env,mags,64,48000,j%17==0,ms*.001,ms,&profile)
            || (env.lastFFT && ms*.001-env.lastFFT<=.12));
        if (env.lastUpdate!=ms*.001) continue;
        FMUnpack(&profile,raw);
        for (unsigned k=0;k<72;k++) rings[k]=FMResample(raw,k,72,true);
        FMRingShape(rings,shaped);
        for (unsigned k=0;k<72;k++) levels[k]=shaped[k];
        double pk=CCPMPeak(levels,72);
        assert((pk>0)==!silent);
        assert(CCPMSelectSource(true,ms,29000,0,0,ms,pk,0)==(silent?CCPMSilence:CCPMWave));
        assert(CCPMSelectSource(true,ms,29000,ms,.23,ms,pk,0)==CCPMDirect);
        assert(CCPMSelectSource(true,ms+801,29000,ms,.23,ms,pk,0)==CCPMWaiting);
        assert(CCPMSelectSource(false,ms,29000,ms,.23,ms,pk,0)==CCPMWaiting);
    }
}
static void testLateAnalyzer(void) {
    // A replacement appears after the old four-probe budget is exhausted.
    // A healthy stream must never cause discovery work, even on capture toggles.
    for(unsigned i=1;i<=5000;i++) {
        uint64_t base=10000000ULL*i, prior=0, delivered=0;
        CCPMDiscovery d={0};
        unsigned searches=0;
        uint64_t start=base+250000+(i*1237u)%3200000u;
        for(uint64_t ms=base;ms<=base+3600000;ms+=350) {
            if(delivered) {
                assert(!CCPMDiscoveryDue(&d,ms,ms-12,ms%7000<350));
                continue;
            }
            if(!CCPMDiscoveryDue(&d,ms,0,false)) continue;
            if(searches>=4) assert(ms-prior>=(6000ULL<<(searches<7?searches-4:3)));
            if(ms>=start) delivered=ms;
            ++searches;
            prior=ms;
        }
        assert(delivered && delivered-start<=48350 && searches<=82);
        // Fresh audio resets the sparse retry clock after prolonged loss.
        assert(!CCPMDiscoveryDue(&d,base+3600800,base+3600000,false));
        assert(CCPMDiscoveryDue(&d,base+3600801,base+3600000,false));
        assert(d.cooldown==0 && d.stream.probe.searches==1);
    }
    puts("PASS 5000 one-hour discovery models, late source replacement, sparse backoff, no searches during healthy playback");
}
int main(void) {
    testLateAnalyzer();
    for (unsigned i=1;i<=20000;i++) {
        uint64_t t=i*10000ULL;
        assert(!CCPMWantsWave(false,true,t+4000,t,0,0));
        assert(!CCPMWantsWave(true,false,t+119,t,0,0));
        assert(CCPMWantsWave(true,false,t+120,t,0,0));
        assert(!CCPMWantsWave(true,false,t+799,t,t+790,0));
        assert(CCPMWantsWave(true,false,t+800,t,t+790,0));
        assert(CCPMWantsWave(true,true,t+799,t,t+799,t));
        assert(!CCPMWantsWave(true,true,t+800,t,t+800,t));
        assert(!CCPMAnalyzerExpired(0,t,t+4000));
        assert(!CCPMAnalyzerExpired(t,t-1,t+1999));
        assert(CCPMAnalyzerExpired(t,t-1,t+2000));
        assert(!CCPMAnalyzerExpired(t,t+666,t+2665));
        assert(CCPMAnalyzerExpired(t,t+666,t+2666));
        assert(!CCPMAnalyzerExpired(t,t+1,t));
    }
    assert(CCPMDisplayTime(NAN,10,10,9)==10);
    assert(CCPMDisplayTime(NAN,NAN,10,9)==10);
    assert(CCPMDisplayTime(0,0,10,10.01)==10.01);
    assert(CCPMDisplayDelta(4,2)==.1 && !CCPMDisplayDelta(3,3.1));
    float x[512]={0};
    assert(CCPMPlanePower(x,512)==0);
    for (int j=0;j<512;j++) x[j]=.21f;
    assert(CCPMPlanePower(x,512)==0);
    x[255]=-.07f;
    assert(CCPMPlanePower(x,512)>0);
    x[511]=NAN;
    assert(CCPMPlanePower(x,512)<0);
    assert(CCPMPlanePower(NULL,128)<0 && CCPMPlanePower(x,513)<0);
    testWave();
    puts("PASS 20000 missing/silent/recovery/timeout boundaries, 600 waveform updates with FFT preference, display jitter and plane validation");
}
