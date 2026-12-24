// Faults are isolated to sender tokens. Receiver tokens keep their normal
// channel names. Compile with -DBASE68 against the original 68 headers for
// the no-repair baseline. No iOS processes are involved.
#include "FMLevelBus.h"
#include "FMMixerDelivery.h"
#include <stdio.h>
static Model storage;
static void test(bool mixer,bool barsOnly) {
    memset(&storage,0,sizeof(storage));
    model=&storage; tokenID=nkeys=0;failRead69=-1;
    FMLevelBus tx={0},rx={0};
    assert(FMOpenBus(&tx,mixer) && FMOpenBus(&rx,mixer));
    badToken=tx.word[barsOnly?10:2];
    unsigned full=0,below=0,missing=0;
    uint64_t prior=0;
#ifndef BASE68
    CCPMWriterHealth h={0};
#endif
    for(unsigned i=0;i<1800;i++) {
        nowMS=50000+33*i;
        int width=mixer?48:0;
        if(i%10==0) assert(!notify_set_state(rx.demand,CCPMDemand(nowMS,width,mixer)));
        int w=0;bool paced=false;
        assert(FMRequestedWithPace(&tx,nowMS,&w,&paced) && w==width && paced==mixer);
        FMLegacyFrame f={.metadata=FMFrameID(nowMS)|((uint64_t)width<<56)};
        f.words[0]=nowMS;
#ifdef BASE68
        if(mixer) FMDeliver(&tx,&f); else FMPublish(&tx,f.words,f.metadata);
#else
        bool partial=false;
        bool ok=mixer?CCPMDeliverChecked(&tx,&f,&partial):FMPublish(&tx,f.words,f.metadata);
        CCPMRetryWriter(&tx,mixer,&h,nowMS,ok&&!partial);
#endif
        uint64_t words[FMMixerWords]={0},meta=0;
        if(!FMReadNew(&rx,prior,words,&meta)){++missing;continue;}
        assert(words[0]==nowMS);
        prior=meta&FMSequenceMask;
        if (meta==f.metadata) ++full; else ++below;
    }
#ifdef BASE68
    assert(!full && (barsOnly?below:missing)==1800);
#else
    assert(full==1797 && (barsOnly?below:missing)==3);
    assert(keys[badToken]==-1);
    // Unreadable sender demand token. The peer's state remains intact.
    badToken=-1; int stale=tx.demand;
    failRead69=stale;
    bool paced=false;
    int width=0;
    assert(CCPMProducerRequest(&tx,mixer,nowMS,&width,&paced));
    assert(tx.demand!=stale && keys[stale]==-1 && width==(mixer?48:0));
    assert(!notify_set_state(rx.demand,0));
    assert(!CCPMProducerRequest(&tx,mixer,nowMS,&width,&paced));
#endif
    printf("sender %s %s: full=%u partial=%u missing=%u\n",mixer?"mixer":"remote",barsOnly?"bars":"core",full,below,missing);
    FMCloseBus(&tx);FMCloseBus(&rx);
}
int main(void){test(true,false);test(true,true);test(false,false);}
