// Exactly 1 billion simulated decisions at the default setting.
// Build with assertions. This is a host model, not an iPhone benchmark.
#include "../Common/CCPMFramePolicy.h"
#include "../Common/CCPMRecovery74.h"
#include "../Common/CCPMMotion.h"
#include "../Common/MusicBackgroundPolicy.h"
#include "../Common/CCPMContinuity.h"
#include "../MusicPlus/AlbumSignal.h"
#include "Recording74.h"
#include <assert.h>
#include <inttypes.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#ifdef NDEBUG
#error Assertions required
#endif
enum { Workers=4 };
typedef struct {
    uint64_t rounds,seed,mode[4],stream[5],sink[4],missing,recorded,restarts,tight,clock,check;
} Job;
static uint64_t randomStep(uint64_t *s) {
    uint64_t x=*s;
    x^=x<<13; x^=x>>7; x^=x<<17; return *s=x;
}
static void *test(void *data) {
    Job *job=data; Job j=*job;
    CCPMSinkState sink={0}; CCPMFrameClock line={0};
    CCPMRenderBudget budget={0}; CCPMRecovery recovery={0};
    uint64_t ticks=600,opened=0,direct=0,wave=0;
    unsigned gap=0,f=0;
    bool alive=false,record=false,attached=true,playing=true,hot=false,low=false,hide=false,enabled=true,silent=false;
    bool movie=true,light=true,reduced=false,hasSong=true,changed=false;
    double pp=0,wp=0,prev=0;
    CCPMBGMode prior=CCPMBGOff;
    for (uint64_t i=0;i<j.rounds;i++) {
        const uint64_t r=randomStep(&j.seed);
        switch (r&1023) {
        case 0:case 1:case 2:case 3:case 4:case 5:case 6:case 7: alive=!alive; break;
        case 8:case 9:case 10:case 11:record=!record;break;
        case 12:case 13:case 14:case 15:attached=false;break;
        case 16:case 17:low=!low;break;
        case 18:hot=!hot;break;
        case 19:hide=!hide;break;
        case 20:case 21:playing=!playing;break;
        case 22:hasSong=!hasSong;break;
        case 23:enabled=!enabled;break;
        case 24:case 25:light=(r>>34)&1;movie=((r>>41)&7)!=0;break;
        case 26:reduced=!reduced;break;
        case 27:case 28:case 29:case 30:changed=!changed;break;
        case 31:silent=!silent;break;
        default:if (!attached && r%4==0) attached=true;
        }
        if ((r&127)==0) hot=reduced=false;
        if ((r&255)==0) enabled=movie=hasSong=playing=true;
        if ((r&63)==0) silent=false;
        unsigned interval=record?gaps74[gap]:(low?20:10);
        if (record && ++gap==sizeof(gaps74)) gap=0;
        if ((r&4095)==328) interval+=1200;
        ticks+=interval;
        uint64_t now=ticks*5/3;
        double t=ticks/600.;
        j.recorded+=record;
        CCPMBGInput x={enabled,alive,attached,hasSong,hide,movie,light,record,low,hot,reduced};
        CCPMBGMode m=CCPMBGChoose(x);
        bool visible=alive && attached;
        bool shown=visible && enabled && (!hasSong || !hide);
        assert((m!=CCPMBGOff)==shown);
        assert((m>=CCPMBGFull)==(shown && movie && !hot && !reduced));
        assert((m==CCPMBGLight)==(shown && movie && !hot && !reduced && light && (record || low)));
        j.mode[m]++;
        if (m!=prior) {
            if (m>=CCPMBGFull) ++j.restarts;
            line=(CCPMFrameClock){0};sink=(CCPMSinkState){0};
            prior=m;
        }
        if (m>=CCPMBGFull) {
            if (t>=line.due) {
                double d=CCPMPlanFrame(&line,t,f/30.,1./30,f==0);
                assert(d>=t && d<=t+.034);
                if (++f==360) f=0;
                bool fault=((r>>23)&31)==0,ready=((r>>14)&15)!=0;
                CCPMSinkAction action=CCPMSinkPlan(&sink,t,fault,ready);
                assert((action==CCPMEnqueue)==(!fault && ready));
                if (action==CCPMReplace) sink=(CCPMSinkState){0};
                j.sink[action]++;
                j.clock++;
            }
        }
        bool active=visible && playing && hasSong && !reduced;
        if (!active) {
            opened=direct=wave=0;pp=wp=0;prev=0;
            budget=(CCPMRenderBudget){0};
        } else {
            if (!opened) opened=now;
            if (!changed && (r&7)!=1) {direct=now;pp=silent?0:.63;}
            if (changed && ((r>>20)&7)==1 && (r&65536)) {wave=now;wp=silent?0:.3;}
            unsigned rate=CCPMFrameRate(record,low,hot);
            if (CCPMTightFrame(&budget,t-prev,rate,(r&1)?.0008:.005))j.tight++;
            prev=t;
        }
        // Independent packet validity oracle. Real zero packets suppress
        // all effects that depend on the audio signal. Only silence/missing-data states use timeouts.
        double bpm=(r&1024)?0:98;
        enum CCPMSource src=CCPMSelectSource(active,now,opened,direct,pp,wave,wp,bpm);
        uint64_t last=direct>wave?direct:wave;
        bool fresh=last && now-last<=800;
        if (!active) assert(src==CCPMWaiting);
        else if (direct && now-direct<=120 && pp>0) assert(src==CCPMDirect);
        else if (wave && now-wave<=120 && wp>0) assert(src==CCPMWave);
        else if (fresh) assert(src==CCPMSilence);
        else assert(src==CCPMWaiting);
        assert(src!=CCPMTempo);
        j.stream[src]++;
        bool gapOnly=active && src==CCPMWaiting;
        if (gapOnly) ++j.missing;
        bool reopen=CCPMReopen(&recovery,now,direct?direct:opened,active);
        if (reopen) assert(active && now-(direct?direct:opened)>=1200);
        j.check^=r+(i+1)*(m+7*src+31*gapOnly+97*reopen);
    }
    *job=j;return NULL;
}
int main(int argc,char **argv) {
    uint64_t n=argc>1?strtoull(argv[1],NULL,10):1000000000;
    assert(n>0 && n%Workers==0);
    Job j[Workers]={0}; pthread_t th[Workers];uint64_t total=0,streams=0,clocks=0;
    for (unsigned i=0;i<Workers;i++) {
        j[i].rounds=n/Workers;j[i].seed=UINT64_C(0x74ab12dcde932a1)+i*UINT64_C(0xaba124);
        assert(pthread_create(&th[i],NULL,test,&j[i])==0);
    }
    for (unsigned i=0;i<Workers;i++) {
        assert(!pthread_join(th[i],NULL));
        Job a=j[i];
        for(int k=0;k<4;k++){total+=a.mode[k];clocks+=a.sink[k];}
        for(int k=0;k<5;k++)streams+=a.stream[k];
        printf("worker %u decisions %llu capture %llu video %llu light %llu switches %llu frame_plans %llu missing %llu tight %llu checksum %016llx\n",
            i,(unsigned long long)a.rounds,(unsigned long long)a.recorded,(unsigned long long)a.mode[2],
            (unsigned long long)a.mode[3],(unsigned long long)a.restarts,(unsigned long long)a.clock,
            (unsigned long long)a.missing,(unsigned long long)a.tight,(unsigned long long)a.check);
    }
    assert(total==n && streams==n && clocks==j[0].clock+j[1].clock+j[2].clock+j[3].clock);
    printf("PASS %"PRIu64" modeled state transitions, %"PRIu64" frame plans, %zu real timestamp intervals. Not iOS runs.\n",total,clocks,sizeof(gaps74));
}
