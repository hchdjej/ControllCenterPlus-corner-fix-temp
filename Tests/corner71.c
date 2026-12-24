#include "../Common/CornerGIF.h"
#include "../Prefs/MusicGesture.h"
#include <assert.h>
#include <stdio.h>

static unsigned plans, variants, positions;
static void verify(uint32_t *ms,unsigned n,unsigned edge) {
    CCPMCornerPlan p;
    assert(CCPMPlanCorner(ms,n,edge,&p));
    ++plans;
    unsigned count=p.header.count;
    assert(count>=2 && count<=120 && count<=n && !p.first[0]);
    assert(p.header.side<=edge && p.header.side<=900 && !CCPMArtLength(p.header));
    assert(CCPMCornerLength(p.header)>0 && CCPMCornerLength(p.header)<=CCPMCornerBytes);
    uint64_t sum=0;
    for (unsigned j=0;j<count;j++) {
        unsigned a=p.first[j], b=j+1==count?n:p.first[j+1];
        assert(a<b && b<=n);
        unsigned elapsed=0;
        for (unsigned k=a;k<b;k++) elapsed+=ms[k];
        assert(elapsed==p.delay[j]);
        sum+=elapsed;
    }
    double keys[120],duration;
    assert(CCPMArtTimes(p.delay,count,keys,&duration));
    assert(fabs(duration*1000.-sum)<1.e-5);
    for (unsigned flag=0;flag<16;flag++) {
        unsigned rate=CCPMCornerPace(flag&1,flag&2,flag&4,flag&8);
        assert(rate==((flag&1)?0:(flag&8)?8:(flag&6)?12:25));
        unsigned index[120];
        unsigned kept=CCPMCornerKeys(keys,count,duration,rate,index);
        ++variants;
        if (!rate) { assert(!kept); continue; }
        assert(kept>=2 && kept<=count && index[0]==0);
        assert(kept<=fmax(duration*rate,2)+1.e-7);
        for(unsigned j=1;j<kept;j++) assert(index[j-1]<index[j] && index[j]<count);
    }
}
int main(void) {
    CCPMCornerPlan p;
    uint32_t ms[2000]={0};
    assert(!CCPMPlanCorner(ms,2,10,&p) && !CCPMPlanCorner(NULL,4,10,&p));
    ms[0]=20; ms[1]=60001;
    assert(!CCPMPlanCorner(ms,2,10,&p));
    ms[1]=20;
    assert(!CCPMPlanCorner(ms,1,10,&p) && !CCPMPlanCorner(ms,2001,10,&p));
    assert(!CCPMPlanCorner(ms,2,0,&p) && !CCPMPlanCorner(ms,2,10,NULL));
    assert(!CCPMCornerLength(CCPMPlanArt(2)));
    assert(!CCPMCornerLength((CCPMArtHeader){CCPMCornerMagic,512,120}));
    assert(!CCPMCornerLength((CCPMArtHeader){CCPMCornerMagic,15,1}));
    assert(!CCPMCornerLength((CCPMArtHeader){CCPMCornerMagic,UINT32_MAX,2}));
    const unsigned patterns[]={11,20,40,100,60000,0};
    for (unsigned j=0;j<6;j++) {
        for (unsigned i=0;i<2000;i++) ms[i]=patterns[j]?patterns[j]:11+(i*47)%186;
        for (unsigned n=2;n<=2000;n++) verify(ms,n,n%2?4096:100);
    }
    for (int state=0;state<16;state++)
        assert(CCPMCornerVisible(state&1,state&2,state&4,state&8,170,170)==(state==3));
    assert(!CCPMCornerVisible(1,1,0,0,0,30) && !CCPMCornerVisible(1,1,0,0,20,NAN));
    assert(!CCPMCornerFrame(INFINITY,40,50,0,0).side);
    const int canvas[][2]={{168,259},{350,168},{259,168},{168,168},{350,345}};
    for (unsigned i=0;i<5;i++) {
        double w=canvas[i][0],h=canvas[i][1];
        CCPMCornerRect r=CCPMCornerFrame(w,h,NAN,NAN,INFINITY);
        assert(r.side==50 && r.x==w-58 && r.y==8);
        assert(CCPMCornerFrame(w,h,50,-1,1).x==r.x-1 && CCPMCornerFrame(w,h,50,-1,1).y==9);
        assert(CCPMCornerFrame(w,h,50,1,-1).x==r.x+1 && CCPMCornerFrame(w,h,50,1,-1).y==7);
        for(int size=0;size<=301;size++) for(int offset=-405;offset<=405;offset++) {
            r=CCPMCornerFrame(w,h,size,offset,-offset);
            assert(r.side==fmax(1,fmin(300,size)));
            assert(r.x>=fmin(w-r.side,0) && r.x<=fmax(w-r.side,0));
            assert(r.y>=fmin(h-r.side,0) && r.y<=fmax(h-r.side,0));
            ++positions;
        }
    }
    CCPMSettingGesture g={0};
    assert(!CCPMSettingUpdate(&g,50,false,0).persist);
    for(int s=51;s<=300;s++) assert(!CCPMSettingUpdate(&g,s,true,s*.01).persist);
    assert(CCPMSettingUpdate(&g,300,false,4).persist);
    assert(!CCPMSettingUpdate(&g,300,false,5).persist);
    printf("PASS corner GIF: %u delay plans, %u power/capture variants, %u positions, one slider write\n",plans,variants,positions);
}
