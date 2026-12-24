#include "../Audio/FMLevelBus.h"
#include <stdlib.h>
static unsigned long checks;
#define CHECK(expr) do { ++checks; if (!(expr)) {fprintf(stderr,"Line %d: %s\n", __LINE__, #expr); exit(1);} } while(0)
static void clearState(void) {
    registered=cancelled=0;
    failAfter=failWrite=failRead=replaceOnRead=-1;
    memset(sharedState,0,sizeof(sharedState));
}
static void test(bool mixer) {
    int capacity=mixer ? FMMixerWords : FMWordCount;
    for (int i=0; i<capacity+2; i++) {
        clearState();
        FMLevelBus b={0};
        failAfter=i;
        CHECK(!FMOpenBus(&b,mixer) && !b.valid && cancelled==i);
    }
    clearState();
    FMLevelBus b={0};
    CHECK(FMOpenBus(&b,mixer));
    CHECK(b.capacity==capacity && registered==capacity+2);
    uint64_t in[FMMixerWords]={0}, out[FMMixerWords]={0}, meta=0;
    CHECK(!FMReadNew(&b,0,out,&meta));
    CHECK(!FMRequested(&b,1000,NULL));
    uint64_t seq=0;
    for (int k=0; k<=(mixer ? 96 : 255); ++k) {
        int width=0;
        uint64_t high=(uint64_t)k<<56;
        CHECK(!FMPublish(&b,in,high)); // Sequence 0 is the incomplete sentinel.
        sharedState[b.demand]=FMDemandValue(3500,mixer ? k : 0);
        CHECK(sharedState[b.demand]==((mixer ? high : 0)|3500));
        CHECK(FMRequested(&b,3500,mixer ? &width : NULL));
        if (mixer) {
            CHECK(width==k);
            CHECK(!CCPMDemand(0,k,true));
            bool paced=true;
            CHECK(FMRequestedWithPace(&b,3500,&width,&paced) && !paced && width==k);
            sharedState[b.demand]=CCPMDemand(3500,k,true);
            CHECK(FMRequestedWithPace(&b,3500,&width,&paced) && paced && width==k);
            CHECK(!FMRequestedWithPace(&b,5101,&width,&paced));
        }
        CHECK(FMRequested(&b,5100,mixer ? &width : NULL));
        CHECK(!FMRequested(&b,5101,mixer ? &width : NULL));
        CHECK(!FMRequested(&b,3499,mixer ? &width : NULL));
        int used=mixer ? (72+k+7)/8 : 8;
        for (int i=0; i<capacity; i++) in[i]=(uint64_t)(k+1)*3037+i;
        for (int i=0; i<used; i++) {
            failWrite=b.word[i];
            CHECK(!FMPublish(&b,in,high|++seq));
            CHECK(!FMReadNew(&b,0,out,&meta));
            failWrite=-1;
            CHECK(FMPublish(&b,in,high|++seq));
            failRead=b.word[i];
            CHECK(!FMReadNew(&b,0,out,&meta));
            failRead=-1;
            memset(out,0,sizeof(out));
            CHECK(FMReadNew(&b,0,out,&meta));
            CHECK(meta==(high|seq));
            CHECK(!memcmp(out,in,used*sizeof(*out)));
            for (int j=used;j<capacity;j++) CHECK(!out[j]);
            CHECK(!FMReadNew(&b,seq,out,&meta));
            changingMeta=b.meta;
            replaceOnRead=b.word[i];
            CHECK(!FMReadNew(&b,0,out,&meta));
            replaceOnRead=-1;
        }
    }
    if (mixer) {
        for (int k=97; k<=255; ++k) {
            sharedState[b.meta]=((uint64_t)k<<56)|7;
            CHECK(!FMReadNew(&b,0,out,&meta));
            CHECK(!FMPublish(&b,in,sharedState[b.meta]));
        }
    }
    FMCloseBus(&b);
    CHECK(!b.valid && cancelled==registered);
    CHECK(!FMRequested(&b,3500,NULL));
    CHECK(!FMReadNew(&b,0,out,&meta));
}
static void sessions(void) {
    clearState();
    FMLevelBus b={0};
    CHECK(FMOpenBus(&b,true));
    CHECK(!FMDemandValue(0,72));
    CHECK(!FMDemandValue(FMSequenceMask+1,1));
    CHECK(FMDemandValue(1,-1)==1 && FMDemandValue(1,97)==1);
    CHECK(FMStableWidth(0,64,0,1)==64);
    CHECK(FMStableWidth(64,96,1,2)==96);
    CHECK(FMStableWidth(96,48,2,151)==96);
    CHECK(FMStableWidth(96,48,2,152)==48);
    uint64_t words[FMMixerWords]={1};
    for (uint64_t i=1;i<=10000;i++) {
        uint64_t open=6000000*i;
        int width=(int)(i%97), readWidth=0;
        uint64_t high=(uint64_t)width<<56;
        sharedState[b.demand]=FMDemandValue(open,width);
        CHECK(FMRequested(&b,open,&readWidth) && readWidth==width);
        FMFrameSnapshot snapshot={0};
        snapshot.session=i;
        // A delayed previous-session write may arrive after the request.
        CHECK(!FMFrameTime(high|FMFrameID(open-1),open,open+5));
        CHECK(!FMFrameTime(high|FMFrameID(open+30),open,open+5));
        CHECK(FMFrameTime(high|i,open,open+5)==open+5);
        uint64_t stamp=FMFrameID(open+17);
        CHECK(FMPublish(&b,words,high|stamp));
        CHECK(FMReadNew(&b,0,snapshot.frame.words,&snapshot.frame.metadata));
        CHECK(!FMReadNew(&b,stamp,snapshot.frame.words,&snapshot.frame.metadata));
        snapshot.received=FMFrameTime(snapshot.frame.metadata,open,open+20);
        CHECK(snapshot.received==open+17);
        CHECK(!FMFrameUsable(0,&snapshot,open+20));
        CHECK(!FMFrameUsable(i+1,&snapshot,open+20));
        CHECK(!FMFrameUsable(i,&snapshot,open+16));
        CHECK(FMFrameUsable(i,&snapshot,open+817));
        CHECK(!FMFrameUsable(i,&snapshot,open+818));
        for (int beat=1;beat<=6;beat++) {
            uint64_t now=open+350*beat;
            CHECK(FMRequested(&b,now,&readWidth));
            sharedState[b.demand]=FMDemandValue(now,width);
        }
        if (i%2) {
            sharedState[b.demand]=FMDemandValue(0,width);
            CHECK(!FMRequested(&b,open+2101,&readWidth));
        } else {
            CHECK(FMRequested(&b,open+3700,&readWidth));
            CHECK(!FMRequested(&b,open+3701,&readWidth));
        }
    }
    FMCloseBus(&b);
    unsigned absent=0,live=0,polled=0;
    uint64_t lastRetry=0;
    for (uint64_t t=100000;t<160000;t++) {
        if (FMRetryDue(t,0,lastRetry,false)) {lastRetry=t; absent++;}
        if (FMRetryDue(t,t-16,0,false)) live++;
        if (FMRetryDue(t,t-16,0,true)) polled++;
    }
    CHECK(absent==600 && !live && polled==60000);
    puts("PASS 10000 IPC sessions, reopen, delayed/stale frames, heartbeat timeout and retry budget");
}
int main(void) {
    testTime=12999999; CHECK(FMNowMS()==13);
    testTime=12499999; CHECK(FMNowMS()==12);
    test(false);
    test(true);
    sessions();
    printf("PASS %lu simulated IPC assertions (two formats, invalid and torn frames, visibility timeouts)\n",checks);
}
