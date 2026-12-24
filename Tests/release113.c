#include "../Common/VideoSplit113.h"
#include <assert.h>
#include <stdio.h>

static void admission(CCVEnvironment e,bool scarce,unsigned turn) {
    CCVTransition flow={0};
    assert(CCVSplitStart113(&flow,e,0,0,6,scarce)==CCVDefer);
    CCVMoveTo(&flow,CCVOpening);
    uint64_t ticket=flow.generation;
    uint64_t now=0;
    for(unsigned i=0;i<6;i++) {
        if(i==turn){
            CCVMoveTo(&flow,CCVPresented);
            assert(!CCVSplitWake113(&flow,ticket));
            ticket=flow.generation;
        }
        assert(CCVSplitStart113(&flow,e,now,i,6,scarce)==CCVStart);
        if(i==5)break;
        assert(CCVSplitStart113(&flow,e,now,i+1,6,scarce)==CCVSchedule);
        assert(CCVSplitStart113(&flow,e,now,i+1,6,scarce)==CCVDefer);
        assert(CCVSplitWake113(&flow,ticket) && !CCVSplitWake113(&flow,ticket));
        now=flow.nextStartNS;
    }
    assert(now==5ULL*((e.saving||e.recording||scarce)?16666667:8333334));
    assert(CCVSplitStart113(&flow,e,now,6,6,scarce)==CCVDefer);
    CCVMoveTo(&flow,CCVPresented);
    CCVMoveTo(&flow,CCVClosing);
    assert(!CCVSplitWake113(&flow,ticket));
    assert(CCVSplitStart113(&flow,e,now,2,6,scarce)==CCVDefer);
    ticket=flow.generation;
    CCVMoveTo(&flow,CCVCompletionPhase(flow,ticket,true));
    assert(CCVCanLayout(flow) && CCVCompletionPhase(flow,ticket,false)==CCVPresented);
    CCVMoveTo(&flow,CCVHidden);
    assert(!flow.nextStartNS && !flow.wakePending);
}
int main(void) {
    CCVMask six=CCVSplitMask113();
    assert(CCVFirst(six)==51 && __builtin_popcountll(six)==6);
    for (unsigned mode=0;mode<8;mode++) {
        CCVEnvironment e={true,mode&1,mode&2,false,false};
        for(unsigned i=0;i<=6;i++) admission(e,mode&4,i);
        unsigned rate=CCVSplitRate113(e,6,mode&4);
        assert(rate==(e.saving?12:(mode&4)?(e.recording?12:15):20));
        for (int i=0;i<6;i++){
            CCVTransition flow={0};
            CCVMoveTo(&flow,CCVOpening);
            assert(CCVSplitStart113(&flow,e,0,i,6,false)==CCVStart);
            assert(CCVSplitStart113(&flow,e,1,i,6,false)==CCVSchedule);
            uint64_t old=flow.generation;
            CCVMoveTo(&flow,CCVClosing);
            CCVMoveTo(&flow,CCVOpening);
            assert(!CCVSplitWake113(&flow,old));
        }
    }
    for(unsigned bits=0;bits<64;bits++) for(unsigned mask=0;mask<64;mask++) {
        CCVMask active=((CCVMask)bits<<51)|15;
        CCVMask visible=(CCVMask)mask<<51;
        assert(CCVExitMask113(active,visible,false)==(active&visible));
        assert(CCVExitMask113(active,visible,true)==((active&visible)|1));
    }
    unsigned scenarios=0;
    for(unsigned mode=0;mode<16;mode++)for(unsigned light=0;light<64;light++)for(unsigned count=0;count<=15;count++) {
        CCVEnvironment e={true,mode&1,mode&2,mode&4,mode&8};
        CCVMask extras=CCVBit(count)-1;
        CCVRequest r={.ready=six|extras,.movie=six|extras,.running=extras,
            .compact=((CCVMask)light<<51)|(extras&~UINT64_C(15))};
        for (int i=0;i<CCVCount;i++) r.sources[i]=CCVBit(i);
        CCVPlan p=CCVAllocate(e,&r);
        assert(p.total<=15 && p.full<=4);
        if(e.hot||e.reduce) assert(!p.live);
        else {
            unsigned freeFull=count>=4?0:4-count;
            unsigned possible=__builtin_popcount(light)+freeFull;
            assert((unsigned)__builtin_popcountll(p.live&six)==(possible>6?6:possible));
            assert((p.live&15)==(extras&15));
        }
        scenarios++;
    }
    for(int w=2;w<4096;w+=13)for(int h=2;h<2160;h+=11)for(unsigned n=1;n<=2;n++) {
        CCVTilePixels size=CCVSplitPixels113(w,h,n);
        assert(!(size.width%2) && !(size.height%2) && size.height<=256 && size.width==n*size.height);
        assert(size.width<=(unsigned)w && size.height<=(unsigned)h);
    }
    assert(!CCVSplitPixels113(NAN,400,1).width && !CCVSplitPixels113(640,480,3).width);
    printf("PASS 113: %u source/thermal combinations, 4096 exit masks, early starts, reversals, stale wakes and crop sizes\n",scenarios);
}
