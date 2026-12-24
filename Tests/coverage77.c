#include <stdlib.h>
#include <stdio.h>
#include <assert.h>
#include "../Audio/CCPMMeasured.h"
#include "../Common/CCPMVisualHealth77.h"
#include "../Common/CCPMHandoff77.h"

static void remoteRows(void) {
    CCPMMeasured old={0},m={0};
    CCPMWaveRow rows[2]={0};
    FMProfile packet;
    float x[2][72]={{0}};
    x[0][0]=.8f;x[1][16]=.2f;
    unsigned before=0,after=0,live=0;
    for(unsigned j=0;j<18000;j++) {
        uint64_t ms=10000+j*1000/30;
        unsigned sender=j%2;
        before+=CCPMMeasure(&old,x[sender],72,0,false,true,ms*.001,ms,&packet);
        after+=CCPMMeasureRow(&m,&rows[sender],x[sender],72,true,ms*.001,ms,&packet);
    }
    assert(before==18000 && after==2);
    for(unsigned j=0;j<18000;j++){
        uint64_t ms=610000+j*1000/30;
        x[0][1]=.1f+(j%7)*.04f;
        live+=CCPMMeasureRow(&m,&rows[0],x[0],72,true,ms*.001,ms,&packet);
    }
    assert(live==18000);
    for(unsigned j=0;j<3000;j++) {
        uint64_t ms=1210000+j*1000/30;
        assert(CCPMMeasure(&m,x[1],72,48000,true,true,ms*.001,ms,&packet));
    }
    uint64_t wait=0;
    for(unsigned i=0;i<4000;i++) {
        uint64_t t=5000+i*5000;
        assert(!CCPMAllowOwnWave(&wait,t,0,true));
        assert(!CCPMAllowOwnWave(&wait,t+1199,0,true));
        assert(CCPMAllowOwnWave(&wait,t+1200,0,true));
        assert(!CCPMAllowOwnWave(&wait,t+1201,t+1200,true));
        assert(!wait);
    }
    printf("PASS two unchanged setter rows, 18000 deliveries. Accepted v76=%u, v77=%u initial snapshots, %u/18000 changing rows. 3000 measured FFT frames retained.\n",before,after,live);
}
static void visibility(void){
    unsigned held=0,valid=0,park=0;
    for(unsigned j=0;j<200000;j++){
        bool resize=j&1,record=j&2,dismiss=j&4,attached=j&8,hosted=j&16,show=j&32;
        unsigned ms=j%601;
        bool keep=!dismiss && ms<CCPMMoveGraceMS(record,resize);
        assert(keep==(!dismiss && ms<(resize||record?450:100)));
        held+=keep;
        enum CCPMVisibility77 action=CCPMVisibilityAfterMove(resize,show,attached,hosted,dismiss);
        assert(action==(dismiss?CCPMDismiss:show?CCPMUnchanged:resize?CCPMWaitForLayout:
            (attached&&hosted?CCPMPark:CCPMDismiss)));
        park+=action==CCPMPark;
        bool retained=CCPMKeepLayout(true,false,resize,true,true,true,!show);
        valid+=retained;
        assert(retained==(resize && !show));
        assert(!CCPMKeepLayout(!dismiss,dismiss,resize,true,false,true,true));
        assert(!CCPMKeepLayout(true,true,resize,true,true,true,true));
    }
    printf("PASS 200000 transition cases, %u short leases, %u provisional layouts retained, %u parked states. Real close wins.\n",held,valid,park);
}
static void report(void) {
    CCPMVariation progress={0};
    uint64_t bins[8]={7};
    for(unsigned j=0;j<36000;j++) {
        if (j%60==0)++bins[j%8];
        CCPMObserveBands(&progress,bins,10000+j*34);
        assert(CCPMFlatBands(&progress,10000+j*34,false)==(j%60>=15));
        assert(CCPMFlatBands(&progress,10000+j*34,true)==(j%60>=6));
    }
    CCPMDrawing d={0};
    unsigned total=0;
    for(unsigned k=0;k<500;k++) for(unsigned mode=0;mode<4;mode++)
    for(unsigned want=1;want<=7;want++)for(unsigned drawn=0;drawn<8;drawn++){
        uint64_t t=1000+2000ULL*total;
        assert(mode==CCPMDrawMode(mode&2,mode&1));
        CCPMDrawTick(&d,t,mode,want,drawn);
        assert(!CCPMDrawWord(&d));
        CCPMDrawTick(&d,t+300,mode,want,0);
        uint64_t word=CCPMDrawWord(&d);
        assert((word>>8)==t+300 && (word&7)==(drawn&want) && ((word>>3)&7)==want);
        CCPMDrawTick(&d,t+600,mode,want,0);
        assert((CCPMDrawWord(&d)&7)==(drawn&want));
        CCPMDrawTick(&d,t+601,mode,want,0);
        assert(!(CCPMDrawWord(&d)&7));
        CCPMDrawTick(&d,t+602,mode^1,want,0);
        assert(!CCPMDrawWord(&d));
        ++total;
    }
    printf("PASS updated payload vs repeated timestamp in 36000 reads, %u display reports over four modes. No stale flags after resize.\n",total);
}
int main(void){remoteRows();visibility();report();}
