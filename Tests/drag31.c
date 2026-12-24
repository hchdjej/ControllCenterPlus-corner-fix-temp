// This is a native model of independent input, routing, and reader start
// decisions. It cannot deliver a UIControl event to a real iPhone.
#include "../Common/SliderLayout.h"
#include "../Common/VideoPlan.h"
#include <stdio.h>
#include <assert.h>
static int closeEnough(double a,double b) {return fabs(a-b)<1.e-7;}
int main(void) {
    unsigned drags=0,ticks=0,off=0,flips=0,opens=0,remote=0,reversals=0;
    for(unsigned hz=60;hz<=120;hz+=60)
    for(unsigned config=0;config<256;config++)
    for(unsigned width=104;width<=296;width+=16) {
        CCVTransition tx={.phase=CCVPresented,.generation=19};
        CCVEnvironment env={.presented=true,.saving=config&1};
        CCVRequest r={.settled=true,.wantsMovie=true,.compact=(config&16)?32766:0};
        int keys=4;
        if(config&8) keys=15;
        for(int k=0;k<keys;k++) r.sources[k]=CCVBit(k);
        if(config&4) r.sources[3]=r.sources[1];
        if(config&64) r.sources[2]=r.sources[0];
        if(config&32) r.sources[2]=r.sources[1];
        for(int k=0;k<keys;k++) if(r.sources[k]==1) r.compact&=~CCVBit(k);
        CCWideDrag a=CCWideStart(.65,width),b=CCWideStart(.35,width);
        double va=.65,vb=.35;
        uint16_t readers=0;
        bool oldVol=true;
        drags+=2;
        // Includes overshoot and immediate reversal at both ends.
        for(unsigned tick=0;tick<3*hz;tick++) {
            double dx=tick<hz?(double)tick/hz:tick<2*hz?1.-1.6*(tick-hz)/hz:-.6+(double)(tick-2*hz)/hz;
            double previous=tick?(tick-1<hz?(double)(tick-1)/hz:tick-1<2*hz?1.-1.6*(tick-1-hz)/hz:-.6+(double)(tick-1-2*hz)/hz):0.;
            double d=dx-previous;
            bool capture=((tick*4/hz+(config>>7))&1)!=0;
            flips+=env.recording!=capture;env.recording=capture;
            bool vol=(tick<hz/2 || tick>=hz*2);
            r.ready=r.movie=(1u<<keys)-1;
            if(!vol) r.ready=r.movie=r.ready&~CCVBit(3);
            r.service=vol && (config&2) && !(config&4);
            r.running=0;
            for(int k=0;k<keys;k++) if(readers&r.sources[k]) r.running|=CCVBit(k);
            CCVPlan p=CCVAllocate(env,&r);
            if(!vol && oldVol) {
                off++;
                assert(!(r.running & ~CCVBit(3) & ~p.live));
            }
            oldVol=vol;
            assert((p.live&7)==7);
            if(r.service) {remote++;assert(p.grant==CCVRemoteMovie);}
            assert(p.full<=4);
            readers&=p.keys;
            uint64_t now=(uint64_t)tick*1000000000ULL/hz;
            if(tx.wakePending && now>=tx.nextStartNS) assert(CCVConsumeWake(&tx,19));
            for(int k=0;k<keys;k++) {
                unsigned i=CCVSlotAt(k,vol?3:0,keys);
                if(!(p.leaders&CCVBit(i)) || (readers&r.sources[i])) continue;
                if(CCVAdmitPlayer(&tx,env,now,__builtin_popcount(readers),__builtin_popcount(p.keys))==CCVStart) {
                    readers|=r.sources[i];opens++;
                }
            }
            if(tick>hz/3) {
                assert((readers&r.sources[0]) && (readers&r.sources[1]) && (readers&r.sources[2]));
                if(vol && !r.service && (tick<hz || tick>2*hz+hz/4)) assert(readers&r.sources[3]);
            }
            if(tick==hz+1 || tick==2*hz+1) reversals++;
            va=fmax(0.,fmin(1.,va+d));vb=fmax(0.,fmin(1.,vb-d));
            double xa=CCWidePosition(&a,width*dx),xb=CCWidePosition(&b,-dx*width);
            assert(closeEnough(xa,va) && closeEnough(xb,vb));
            CCRect x=CCSliderFill(width,50,1,xa),y=CCSliderFill(50,width,0,xb);
            assert(closeEnough(x.width,width*va) && closeEnough(y.height,width*vb));
            assert(closeEnough(y.y,width-y.height));
            ticks++;
        }
        CCVMoveTo(&tx,CCVHidden);
        assert(!CCVConsumeWake(&tx,19));
    }
    printf("PASS C model at 60/120 Hz, %u horizontal drag paths, %u paired samples and vertical fills, %u reversals, %u Volume off, %u capture changes, %u model starts, %u remote grants\n",
        drags,ticks,reversals,off,flips,opens,remote);
}
