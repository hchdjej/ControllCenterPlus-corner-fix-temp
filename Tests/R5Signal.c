// Test the same inline logic as the two audio publishers and the reader.
#include "../Audio/FMLevelBus.h"
#include "../Audio/FMEnergy.h"
#include "../Audio/FMSignalReport.h"
#include "../MusicPlus/FMAlbumRings.h"
#include <assert.h>

static void test_watch(void) {
    FMStreamWatch w = {0};
    assert(!FMStreamProbeDue(&w, 1000, 0));
    assert(!FMStreamProbeDue(&w, 1379, 0));
    assert(FMStreamProbeDue(&w, 1380, 0));
    assert(FMStreamProbeDue(&w, 1730, 0));
    assert(FMStreamProbeDue(&w, 2430, 0));
    assert(FMStreamProbeDue(&w, 3830, 0));
    assert(!FMStreamProbeDue(&w, 100000, 0));
    uint64_t t=101000;
    for (int i=0;i<10000;i++) {
        t+=17;
        assert(!FMStreamProbeDue(&w,t,t));
        assert(!FMStreamProbeDue(&w,t+800,t));
        assert(FMStreamProbeDue(&w,t+801,t));
        assert(!FMStreamProbeDue(&w,t+1150,t));
        assert(FMStreamProbeDue(&w,t+1151,t));
        assert(FMStreamProbeDue(&w,t+1851,t));
        assert(FMStreamProbeDue(&w,t+3251,t));
        assert(!FMStreamProbeDue(&w,t+65000,t));
        assert(!FMStreamProbeDue(&w,t+65001,0));
        assert(w.probe.searches==4);
        t+=66000;
    }
    for (int i=0;i<120000;i++,t+=17) assert(!FMStreamProbeDue(&w,t,t));
    puts("PASS 10000 gaps and recoveries, 4 searches per gap, 120000 live ticks without searches");
}
static void test_report(void) {
    FMSignalSummary s={0};
    assert(FMSignalResult(&s,700,true,false)==FMNoTest);
    s.start=1000;
    FMObserveSignal(&s,999,true,true);
    assert(FMSignalResult(&s,1999,true,false)==FMReading);
    assert(FMSignalResult(&s,2000,true,false)==FMNoReply);
    assert(FMSignalResult(&s,2000,true,true)==FMNoFrames);
    FMObserveSignal(&s,2100,true,false);
    assert(FMSignalResult(&s,2100,true,true)==FMRingOnly);
    assert(FMSignalResult(&s,2100,false,true)==FMHealthy);
    FMObserveSignal(&s,2200,true,true);
    FMObserveSignal(&s,2350,false,true);
    assert(FMSignalResult(&s,3000,true,true)==FMHealthy);
    assert(FMSignalResult(&s,3001,true,true)==FMSilent);
    assert(FMSignalResult(&s,3151,true,true)==FMDropped);
    FMObserveSignal(&s,3300,true,true);
    FMObserveSignal(&s,3200,false,false);
    assert(s.last==3300 && FMSignalResult(&s,3300,true,true)==FMRecovered);
    failAfter=failRead=failWrite=replaceOnRead=-1;
    int token=-1;
    testTime=UINT64_C(10000000000000);
    uint64_t now=FMNowMS(),word=0;
    for (int state=FMReading;state<=FMChannelError;state++) {
        FMWriteStatus(&token,FMReportName,FMEncodeReport(now,state));
        assert(notify_get_state(token,&word)==NOTIFY_STATUS_OK);
        assert(FMDecodeReport(now+300000,word)==(enum FMSignalState)state);
        assert(FMDecodeReport(now+300001,word)==FMNoTest);
        assert(FMDecodeReport(now-1,word)==FMNoTest);
    }
    assert(FMDecodeReport(now,(now<<8)|255)==FMNoTest);
    failWrite=token;
    FMWriteStatus(&token,FMReportName,19);
    assert(token==-1 && cancelled==1);
    failAfter=registered;
    assert(!FMEnsureStatus(&token,FMReportName));
    failAfter=-1;
    assert(FMEnsureStatus(&token,FMReportName));
    int idx=registered;
    FMAcknowledge(true,now);
    FMAcknowledge(true,now+249);
    assert(sharedState[idx]==now);
    FMAcknowledge(true,now+250);
    assert(sharedState[idx]==now+250);
    puts("PASS signal states, old and invalid snapshots, 5 min expiry, acknowledgement cadence and retry");
}
static void test_rings(void) {
    unsigned count=0;
    for (int w=5;w<=100;w++) {
        double width=w*.1;
        FMAlbumRadii solo=FMAlbumGeometry(false,width);
        assert(solo.outer==36 && solo.start==32.75);
        FMAlbumRadii pair=FMAlbumGeometry(true,width);
        assert(pair.outer-width>=32.75-1e-12);
        for(int i=3;i<=25;i++) for(int level=0;level<=100;level++) {
            double end=FMSpokeEnd(pair.start,level*.01,i*.1);
            assert(end>=pair.start && end+2.2<72.);
            for(int k=6;k<=18;k++) for(int m=100;m<=122;m+=2) {
                double scale=k*.1*m*.01;
                assert((pair.start-2.2)*scale > pair.outer*scale);
                assert((pair.outer-width)*scale > 32.*scale);
                count++;
            }
        }
    }
    printf("PASS %u geometry combinations, solo and paired radii, round caps and gradient margin\n",count);
}
int main(void) {
    test_watch(); test_report(); test_rings();
    float samples[1024]={0};
    samples[0]=.1f; samples[513]=NAN; samples[514]=INFINITY;
    assert(!FMHasMixerSignal(NULL,512) && !FMHasMixerSignal(samples,1024));
    assert(!FMHasMixerSignal(samples,31) && !FMHasMixerSignal(samples,8193));
    samples[1023]=.1f;
    assert(FMHasMixerSignal(samples,1024));
    puts("PASS null, short, non-finite, padding and last valid mixer samples");
    return 0;
}
