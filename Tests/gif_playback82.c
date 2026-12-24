// Updated v82 regression suite for the uncapped v83 scheduler.
// This tests image boundaries, not real device rendering or energy use.
#include "../Common/ModuleGIFPlayback.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
static uint32_t seed=83;
static unsigned pick(void) { seed=seed*1664525u+1013904223u;return seed>>5; }
static void schedules(void) {
    uint32_t ms[CCPMArtSourceLimit]={0};
    CCGIFSchedule plan;
    assert(!CCGIFPlan(ms,2,&plan) && !CCGIFPlan(ms,0,&plan));
    assert(!CCGIFPlan(ms,2001,&plan) && !CCGIFPlan(NULL,20,&plan));
    ms[0]=1200001;ms[1]=20;
    assert(!CCGIFPlan(ms,2,&plan));
    assert(CCGIFDelayMS(NAN)==100 && CCGIFDelayMS(0)==100);
    assert(CCGIFDelayMS(.01)==10 && CCGIFDelayMS(.02)==20 && CCGIFDelayMS(655.35)==655350);
    for(unsigned i=1;i<=65535;i++)assert(CCGIFDelayMS(i/100.)==i*10);
    for (unsigned test=0;test<600000;test++) {
        unsigned n=test%50==0?2000:2+pick()%179;
        uint64_t sum=0;
        uint32_t shortest=UINT32_MAX;
        for(unsigned i=0;i<n;i++){
            unsigned delay;
            switch (test%8) {
                case 0: delay=10;break;
                case 1: delay=20;break;
                case 2: delay=1200000;break;
                case 3: delay=1+pick()%1200000;break;
                case 4: delay=10*(1+pick()%4);break;
                case 5: delay=i%3?20:10;break;
                case 6: delay=50;break;
                default: delay=i==0?1200000:1;break;
            }
            ms[i]=delay;sum+=delay;
            if (delay<shortest) shortest=delay;
        }
        assert(CCGIFPlan(ms,n,&plan));
        assert(plan.shortest==shortest && plan.n==n && plan.time[0]==0 && plan.time[n]==1);
        assert(plan.seconds==sum/1000.);
        uint64_t t=0;
        for(unsigned j=0;j<n;j++){
            assert(plan.time[j]==(double)t/sum && plan.time[j]<plan.time[j+1]);
            assert(llround((plan.time[j+1]-plan.time[j])*plan.seconds*1000.)==ms[j]);
            t+=ms[j];
        }
    }
    puts("PASS 600000 exact schedules, 65535 positive centisecond delays, all original boundaries including final 1.0.");
}
static void cells(void) {
    size_t maxBytes=0;
    assert(!CCGIFLength(CCGIFInput(1)) && !CCGIFLength(CCGIFInput(2001)));
    for(unsigned n=2;n<=2000;n++) {
        CCPMArtHeader h=CCGIFInput(n);
        size_t size=CCGIFLength(h);
        assert(h.count==n && size>0 && size<=CCGIFMaxBytes && CCGIFValid(h,size));
        assert(!CCGIFValid(h,size+1) && !CCGIFValid(h,size-1));
        if (size>maxBytes) maxBytes=size;
        if(n<=120) { assert(h.magic==CCPMArtMagic && size==CCPMArtLength(h));continue; }
        unsigned edge=CCGIFSheetEdge(h),columns=CCGIFColumns(n);
        assert(h.magic==CCGIFSheetMagic && edge<=CCGIFMaxEdge && h.side>=20);
        for (unsigned i=0;i<n;i++){
            CCGIFCell c=CCGIFCellAt(columns,h.side,i);
            assert(c.x>=1 && c.y>=1 && c.x+h.side<edge && c.y+h.side<edge);
            assert(((c.y-1)/(h.side+2))*columns+(c.x-1)/(h.side+2)==i);
        }
        assert(CCGIFSheetEdge((CCPMArtHeader){h.magic,h.side+1,n})==0);
        if (n!=121 && n!=122 && n!=240 && n!=512 && n!=600 && n!=1499 && n!=2000) continue;
        size_t step=4*h.side*h.side,bytes=4*edge*edge;
        uint8_t *sheet=calloc(1,bytes),*tile=malloc(step);
        assert(sheet && tile);
        assert(!CCGIFWriteCell(h,n,tile,step,sheet,bytes));
        assert(!CCGIFWriteCell(h,0,tile,step-1,sheet,bytes));
        assert(!CCGIFWriteCell(h,0,tile,step,sheet,bytes-1));
        for(unsigned i=0;i<n;i++){
            for(unsigned j=0;j<step;j++)tile[j]=(uint8_t)(i+17*j+3*(i/256));
            assert(CCGIFWriteCell(h,i,tile,step,sheet,bytes));
        }
        for(unsigned i=0;i<n;i++){
            CCGIFCell c=CCGIFCellAt(columns,h.side,i);
            int d=(int)h.side;
            for(int y=-1;y<=d;y++)for(int x=-1;x<=d;x++){
                int tx=x<0?0:(x==d?d-1:x),ty=y<0?0:(y==d?d-1:y);
                for (int k=0;k<4;k++) {
                    unsigned j=4*(ty*d+tx)+k;
                    assert(sheet[4*((c.y+y)*edge+c.x+x)+k]==(uint8_t)(i+17*j+3*(i/256)));
                }
            }
        }
        free(sheet);free(tile);
    }
    printf("PASS all 2..2000 frame layouts and seven full BGRA sheets including every padded edge, max input cache %zu bytes.\n",maxBytes);
}
static unsigned at(const CCGIFSchedule *s,double phase) {
    unsigned lo=0,hi=s->n;
    while(lo+1<hi){unsigned m=(lo+hi)/2;if(s->time[m]<=phase)lo=m;else hi=m;}
    return lo;
}
static void panel(unsigned hz,bool recording) {
    const unsigned counts[10]={2,40,100,120,121,240,512,900,2000,75};
    uint64_t totals[10]={0},samples=0,swaps=0;
    static CCGIFSchedule plan[10];
    static uint32_t delays[10][2000];
    for(unsigned k=0;k<10;k++){
        unsigned n=counts[k];
        for(unsigned i=0;i<n;i++){
            unsigned ms=k==0?10:k==1?50:k==2?20:k==3?(i%3?20:10):10*(1+(i*13+k)%7);
            delays[k][i]=ms;totals[k]+=ms;
        }
        assert(CCGIFPlan(delays[k],n,&plan[k]));
        assert(plan[k].n==n && plan[k].seconds==totals[k]/1000.);
        unsigned preferred=CCGIFPreferredHz(plan[k].shortest,hz);
        assert(preferred<=hz && preferred>=10);
        if(k==0)assert(preferred==hz);
        if(k==1)assert(preferred==20);
    }
    unsigned epoch=0;
    bool prior=recording;
    for(unsigned j=0;j<1200*hz;j++){
        unsigned sec=j/hz;
        bool capture=recording || (sec%23>=13);
        if (prior!=capture) {swaps++;prior=capture;}
        bool visible=sec%120<110;
        bool reduced=sec%197==73,hot=sec%313==19;
        CCGIFProfile mode=CCGIFChooseProfile(visible,reduced,hot);
        if(!visible || reduced || hot) {
            assert(mode==CCGIFStill);
            if(!visible)epoch=j+1;
            continue;
        }
        assert(mode==CCGIFNormal);
        for(unsigned k=0;k<10;k++){
            CCGIFSchedule *q=&plan[k];
            // Integer oracle for the loop position. Use sample centers
            // so binary rounding of exact frame edges cannot bias the test.
            uint64_t ticks=((uint64_t)(j-epoch)*1000+1)%(totals[k]*hz);
            double phase=(double)ticks/(totals[k]*hz);
            double start=100.+(double)epoch/hz,now=100.+(j+.001)/hz;
            double local=(now-CCGIFLoopStart(start,now,q->seconds))/q->seconds;
            assert(fabs(phase-local)<1e-8);
            unsigned f=at(q,local);
            uint64_t first=llround(q->time[f]*totals[k]);
            assert(f<q->n && first*hz<=ticks && ticks<(first+delays[k][f])*hz);
            samples++;
        }
    }
    assert(recording?!swaps:swaps>90);
    printf("PASS 1200 simulated seconds at %u Hz, %s, %llu samples with unmodified timeline.\n",hz,recording?"capture":"regular + capture toggles",(unsigned long long)samples);
}
int main(void){
    schedules();cells();
    for(int r=0;r<2;r++)for(unsigned hz=60;hz<=120;hz+=60)panel(hz,r);
    return 0;
}
