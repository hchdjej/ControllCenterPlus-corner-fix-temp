// Feed decoded H.264 frame identities and presentation timestamps from
// replay31.py into the production policy. No UIKit or AVFoundation emulation.
#include "../Common/VideoPlan.h"
#include "../Common/VideoStatus.h"
#include <assert.h>
#include <inttypes.h>
#include <stdio.h>

typedef struct {
    unsigned frames,rate;
    double time[60],last;
    CCVLoopClock114 admission;
    uint64_t hash[60];
    int cursor,opens;
    bool compact;
} Clip;
static Clip clips[CCVCount];
static void checkStatus(void) {
    uint64_t codes=0;
    for (int i=0;i<16;i++) codes=CCVSetCode(codes,i,(CCVSlotState)(1+i%10));
    for (int i=0;i<16;i++) {
        for (int state=0;state<=CCVSourceLimit114;state++) {
            uint64_t current=CCVSetCode(codes,i,(CCVSlotState)state);
            for(int j=0;j<16;j++) assert((int)CCVGetCode(current,j)==(j==i?state:1+j%10));
        }
    }
    assert(CCVSetCode(codes,-1,CCVWaiting)==codes && CCVSetCode(codes,CCVCount,CCVWaiting)==codes);
}
int main(void) {
    checkStatus();
    CCVMask tiny=0;
    for (int i=0;i<CCVCount;i++) {
        Clip *v=&clips[i];
        unsigned w,h;
        assert(scanf("%u%u%u%u",&w,&h,&v->rate,&v->frames)==4);
        assert(v->frames==2*v->rate && v->frames>0 && v->frames<=60);
        v->compact=CCVCompactTrack(w,h,v->rate);
        if(v->compact) tiny|=CCVBit(i);
        for(unsigned j=0;j<v->frames;j++) {
            assert(scanf("%lf%"SCNx64,&v->time[j],&v->hash[j])==2);
            assert(!j || v->time[j]>v->time[j-1]);
            assert(!j || v->hash[j]!=v->hash[j-1]);
        }
        for(int j=0;j<i;j++) assert(clips[j].hash[0]!=v->hash[0]);
    }
    assert(tiny==(UINT64_MAX-1));
    CCVMask prev=0;
    // Two seconds each, including mid-clip removal during capture (1.5s).
    const CCVMask visible[]={15,15,7,15,15,15,32767,32759,32767,32767,32767,15,15,UINT64_C(63)<<51,CCVBit(63)|CCVBit(48),0};
    unsigned delivered=0,duplicates=0;
    for (unsigned stage=0;stage<sizeof visible/sizeof *visible;stage++) {
        CCVEnvironment env={visible[stage]!=0,stage>=1 && stage<=8,stage==8,stage==9,stage==10};
        CCVRequest r={.settled=true,.movie=visible[stage],.ready=visible[stage],.compact=tiny,.running=prev};
        for (int i=0;i<CCVCount;i++) r.sources[i]=CCVBit(i);
        if (stage==4) r.sources[3]=CCVBit(1);
        CCVPlan p=CCVAllocate(env,&r);
        assert(p.live==((env.hot || env.reduce)?0:visible[stage]));
        if (stage==4) assert(p.total==3);
        unsigned duration=stage==1?90:120;
        unsigned hits[CCVCount]={0};
        uint64_t last[CCVCount]={0};
        for(int key=0;key<CCVCount;key++) {
            if(!(p.keys&CCVBit(key))) continue;
            Clip *v=&clips[key];
            if (!CCVKeepReader(true,true,(prev&CCVBit(key))!=0)) {
                v->opens++;v->cursor=0;v->admission=(CCVLoopClock114){0};
            }
            if(stage<9 && key<3) assert(v->opens==1);
            unsigned target=CCVDeliveryRate(env,key,false,p.total);
            assert(target>0);
            for(unsigned n=0;n<duration*v->rate/60;n++) {
                int j=v->cursor++;
                if(v->cursor==(int)v->frames) v->cursor=0;
                bool accepted=CCVSubmitLoop114(&v->admission,v->time[j],v->last,1./v->rate,v->rate,target,j==0);
                v->last=v->time[j];
                if(!accepted) continue;
                for(int i=0;i<CCVCount;i++) if((p.live&CCVBit(i)) && r.sources[i]==CCVBit(key)) {
                    if(last[i]==v->hash[j]) duplicates++;
                    last[i]=v->hash[j];hits[i]++;delivered++;
                }
            }
        }
        for(int i=0;i<CCVCount;i++) {
            if(p.live&CCVBit(i)) {
                assert(hits[i]>=duration*9/60);
                if(i>0 && i<=3 && !env.saving) assert(hits[i]==duration*20/60);
            }
            else assert(!hits[i]);
        }
        if (stage==4) assert(last[3]==last[1] && hits[3]==hits[1]);
        printf("stage=%u ticks=%u capture=%u saving=%u hot=%u reduce=%u live=0x%04" PRIx64 " readers=%u frames=%u,%u,%u,%u\n",
                stage,duration,env.recording,env.saving,env.hot,env.reduce,p.live,p.total,hits[0],hits[1],hits[2],hits[3]);
        prev=p.keys;
    }
    assert(!duplicates && !prev);
    printf("PASS 64 decoded test streams, 16 modeled stages, %u selected frame submissions, %u identical adjacent images, status isolation OK\n",delivered,duplicates);
    return 0;
}
