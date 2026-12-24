// A failed registration is simulated by redirecting only the receiver's
// metadata token to a dead channel. Real notifyd and UIKit are not involved.
#include "../../Audio/FMLevelBus.h"
#include "../../Common/CCPMMotion.h"
#include <stdio.h>
static Model storage;
int main(void) {
    model=&storage;
    FMLevelBus tx={0},rx={0};
    assert(FMOpenBus(&tx,true));
    const unsigned start=tokenID;
    assert(FMOpenBus(&rx,true));
    uint64_t session=0;
    unsigned opens=0,restored=0,ok=0,capture=0,quiet=0;
    CCPMRecovery recovery={0};
    FMFrameSnapshot packet={0};
    for(unsigned round=0;round<2000;round++) {
        uint64_t base=100000+round*20000;
        ++session;
        assert(!FMFrameUsable(session,&packet,base));
        uint64_t seq=0,seen=base,deadline=0;
        bool broken=false;
        for(unsigned i=0;i<600;i++) {
            nowMS=base+17*i;
            bool rec=i>=100 && i<400;
            int width=round%3==0?0:round%3==1?24:48;
            if(i==133) {keys[rx.meta]=63;broken=true;}
            bool opening=false;
            if(i==100 || i==400 || nowMS>=deadline) {
                if(CCPMReopen(&recovery,nowMS,seen,true)) {
                    // Close old tokens before reusing the token IDs. Model
                    // state stays attached to the channel's name.
                    assert(broken && nowMS-seen>=1200 && nowMS-seen<1570);
                    FMCloseBus(&rx);
                    for(int j=start;j<tokenID;j++)assert(keys[j]<0);
                    tokenID=start;assert(FMOpenBus(&rx,true));
                    ++opens;broken=false;opening=true;
                }
                assert(notify_set_state(rx.demand,CCPMDemand(nowMS,width,rec))==0);
                deadline=nowMS+350;
            }
            int w=-1; bool pace=false;
            assert(FMRequestedWithPace(&tx,nowMS,&w,&pace) && w==width && pace==rec);
            if(rec)++capture;
            uint64_t words[FMMixerWords]={0};
            if(i<300 || i>390)words[0]=1;
            uint64_t stamp=FMFrameID(nowMS)|((uint64_t)w<<56);
            assert(FMPublish(&tx,words,stamp));
            FMFrameSnapshot n={0};
            if (!FMReadNew(&rx,seq,n.frame.words,&n.frame.metadata)) {
                assert(broken);continue;
            }
            assert(!broken && n.frame.metadata==stamp);
            n.received=FMFrameTime(n.frame.metadata,base,nowMS);
            n.session=session;
            assert(n.received==nowMS && FMFrameUsable(session,&n,nowMS));
            if(opening)++restored;
            if(!n.frame.words[0])++quiet;
            ++ok;
            packet=n;seq=stamp&FMSequenceMask;seen=n.received;
            recovery=(CCPMRecovery){0};
        }
        assert(!notify_set_state(rx.demand,0));
        assert(!FMRequested(&tx,nowMS,NULL));
        assert(!CCPMReopen(&recovery,nowMS+5000,seen,false));
    }
    assert(opens==2000 && restored==opens && quiet==91*2000 && capture==600000);
    FMCloseBus(&tx);FMCloseBus(&rx);
    printf("PASS mock channels: 1200000 ticks, %u capture, %u token recoveries, %u accepted, %u silent, zero false reopens\n",capture,restored,ok,quiet);
}
