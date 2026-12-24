// Host-only property test, no UIKit, AV decoding or phone telemetry.
// Pairs differ only by screen capture. Each executes the shipped functions.
#include "../Common/VideoPresentation.h"
#include "../Common/Options.h"
#include <assert.h>
#include <inttypes.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#ifdef NDEBUG
#error This test requires assertions
#endif
enum {workers=8};
typedef struct {
    uint64_t start,end,normal,recording,routes[4],fast,covered,early,movies,hash;
} Run;
static uint64_t scramble(uint64_t x) {
    x=(x^(x>>30))*UINT64_C(0xbf58476d1ce4e5b9);
    x=(x^(x>>27))*UINT64_C(0x94d049bb133111eb);
    return x^(x>>31);
}
static void *exercise(void *input) {
    Run p=*(Run*)input;
    for(uint64_t k=p.start;k<p.end;k++) {
        uint64_t r=scramble((k>>1)+UINT64_C(0x27001657480201ab));
        CCVEnvironment e={true,k&1,(r&15)==0,((r>>4)&31)==0,((r>>9)&31)==0};
        if(e.recording)p.recording++;else p.normal++;
        unsigned limit=e.hot||e.reduce?0:4;
        assert(CCVLimit(e)==limit);
        double w=r&16384?932:430,h=1362-w;
        int dx=(int)((r>>15)&15)-7,dy=(int)((r>>19)&15)-7;
        int dw=(int)((r>>23)&31)-16,dh=(int)((r>>28)&31)-16;
        bool spans=CCVCoversPanel(0,0,w+dw,h+dh,-dx,-dy,w,h);
        assert(spans==(dx<=0 && dy<=0 && dw+dx>=0 && dh+dy>=0));
        p.covered+=spans;
        CCVTrackInfo candidate={
            !!(r&(UINT64_C(1)<<33)),!!(r&(UINT64_C(1)<<34)),
            (r>>35)&1,(r>>36)&1,(r>>37)&1,(r>>38)&1,(r>>39)&1,(r>>40)&1,
            (double)((r>>41)&255),(double)((r>>49)&255)};
        int score=CCVTrackScore(candidate);
        bool visible=((r>>33)&3)==1 && ((r>>35)&31)!=0 &&
            candidate.width>=26 && candidate.height>=26 &&
            (candidate.width>=56 || candidate.height>=56);
        assert((score>0)==visible);
        CCVTrackInfo old=candidate;
        old.visible=false;old.expanded=true;old.wide=true;
        assert(!CCVTrackScore(old));
        bool on=((r>>57)&7)!=0,blocked=(r>>61)==0,peer=(r>>59)&1,tile=(r>>60)&1;
        bool sharedPanel=(r>>7)&1,readable=(r>>8)&1;
        unsigned response=peer?(((r>>9)&1)?CCVRemoteMovie:CCVRemotePoster):CCVRemoteOff;
        bool remote=CCVUseService(tile,!tile,false,response,readable,sharedPanel);
        if (tile && readable && (sharedPanel || response==CCVRemotePoster)) assert(!remote);
        else assert(remote==peer);
        bool manual=(r>>10)&1,sheet=(r>>11)&1;
        CCVRoute route=CCVResolveVolume(on,blocked,score>0,remote,tile,manual,sheet);
        CCVRoute expected=CCVNoTrack;
        if(on&&!blocked){
            if(tile)expected=CCVTileTrack;
            if(remote)expected=CCVServiceTrack;
            if(visible)expected=CCVLocalTrack;
            if(tile && manual && !sheet)expected=CCVTileTrack;
        }
        assert(route==expected);p.routes[route]++;
        CCVTransition f={0};CCVMoveTo(&f,CCVOpening);
        uint64_t opening=f.generation;
        bool wallpaper=(r>>28)&1,loading=(r>>21)&1;
        bool early=CCVLeadingMovie(f,e,wallpaper?0:3,wallpaper,loading);
        assert(early==(limit>0 && !loading));
        assert(!CCVLeadingMovie(f,e,3,true,0));
        assert(!CCVLeadingMovie(f,e,0,false,1));p.early+=early;
        double pct=(int)((r>>15)&255)/200.;
        assert(CCVCoverStart(f.phase,false,true,pct)==(pct>=1?1:pct));
        CCVMoveTo(&f,CCVPresented);
        assert(!CCVCurrentWork(f,opening));
        unsigned used=(r>>25)&3;
        bool same=(r>>24)&1;
        unsigned grant=CCVGrant(true,on,route==CCVServiceTrack,true,used,limit);
        if(route==CCVServiceTrack)assert(grant==(used<limit?CCVRemoteMovie:CCVRemotePoster));
        else assert(grant==CCVRemoteOff);
        CCVAction action=CCVDecide(e,3,on,route==CCVLocalTrack || route==CCVTileTrack,
                                   true,true,same && used>0 && used<=limit,used);
        if(route==CCVServiceTrack || route==CCVNoTrack)assert(action==CCVHide);
        else if(used>0 && used<=limit && same)assert(action==CCVShare);
        else assert(action==(used<limit?CCVPlay:CCVStill));
        if(action==CCVPlay || grant==CCVRemoteMovie){assert(used+1<=limit);p.movies++;}
        double dyEnd=-(double)((r>>45)&127),vel=(int)((r>>30)&2047)-1350;
        bool ended=(r>>17)&1;
        bool close=CCVEndDismiss(ended,dyEnd,vel,h);
        assert(close==(ended && vel<250 && (-dyEnd*100>=8*h || (-dyEnd>=8 && vel< -550))));
        if(close && -dyEnd*100<8*h)p.fast++;
        CCVMoveTo(&f,CCVClosing);
        assert(!CCVLeadingMovie(f,e,0,true,0));
        double wait=CCVWaitForFrame(1.+dyEnd/100.,.5);
        assert(wait>=0 && wait<=.5);
        CCVMoveTo(&f,close?CCVHidden:CCVPresented);
        assert(!CCVCurrentWork(f,opening));
        p.hash=scramble(p.hash^r^((unsigned)score<<8)^route^(action<<12)^f.phase);
    }
    *(Run*)input=p;return NULL;
}
int main(int argc,char **argv) {
    uint64_t n=argc>1?strtoull(argv[1],NULL,10):100000;
    if(!n||n>1500000000 || n%2)return 2;
    assert(!CCVCoversPanel(0,0,INFINITY,932,0,0,430,932));
    assert(CCVCoversPanel(0,0,932,430,0,0,932,430));
    assert(!CCVCoversPanel(6,8,418,916,0,0,430,932));
    assert(!CCVCoversPanel(0,10,430,912,0,0,430,932));
    assert(!CCVCoversPanel(5,0,430,932,0,0,430,932));
    assert(!CCVEndDismiss(true,0,-2000,932));
    assert(!CCVEndDismiss(false,-120,-1000,932));
    assert(CCVEndDismiss(true,-12,-800,932));
    assert(CCVWaitForFrame(NAN,0)==0);
    assert(CCKeyIsOption("ccbVideoVolumePreferTile"));
    assert(!CCKeyIsOption("ccbVideoVolumePreferTileOther"));
    for(unsigned mask=0;mask<128;mask++){
        bool on=mask&1,blocked=mask&2,local=mask&4,service=mask&8,tile=mask&16,manual=mask&32,sheet=mask&64;
        CCVRoute result=CCVResolveVolume(on,blocked,local,service,tile,manual,sheet);
        if(!on || blocked)assert(result==CCVNoTrack);
        else if(manual && tile && !sheet)assert(result==CCVTileTrack);
        else assert(result==CCVVolumeRoute(on,blocked,local,service,tile));
    }
    assert(!CCVUseService(false,false,false,CCVRemoteMovie,true,false));
    assert(CCVUseService(false,false,true,CCVRemoteMovie,true,false));
    assert(!CCVUseService(true,false,false,CCVRemoteMovie,true,true));
    assert(CCVUseService(false,true,false,CCVRemoteMovie,true,true));
    for (int i=0;i<4;i++) for(int j=0;j<4;j++)
        assert(CCVRestorePanel((CCVPhase)i,(CCVPhase)j)==(j==2 && (i==1 || i==3)));
    assert(CCVCoverStart(CCVOpening,false,false,0)==0);
    assert(CCVCoverStart(CCVHidden,false,true,1)==0);
    assert(CCVCoverStart(CCVOpening,true,false,0)==1);
    pthread_t threads[workers];Run parts[workers]={0},s={0};
    for(int i=0;i<workers;i++){
        parts[i].start=n*i/workers;parts[i].end=n*(i+1)/workers;
        assert(!pthread_create(threads+i,NULL,exercise,parts+i));
    }
    for(int i=0;i<workers;i++){
        assert(!pthread_join(threads[i],NULL));Run p=parts[i];
        s.recording+=p.recording;s.normal+=p.normal;s.fast+=p.fast;s.covered+=p.covered;
        s.movies+=p.movies;s.early+=p.early;s.hash^=p.hash;
        for(int j=0;j<4;j++)s.routes[j]+=p.routes[j];
    }
    assert(s.recording==n/2 && s.normal==n/2);
    assert(s.routes[0]+s.routes[1]+s.routes[2]+s.routes[3]==n);
    printf("PASS video route models=%"PRIu64" normal=%"PRIu64" recording=%"PRIu64
           " noTrack=%"PRIu64" local=%"PRIu64" service=%"PRIu64" fallback=%"PRIu64
           " shortFlicks=%"PRIu64" fullHosts=%"PRIu64" earlyAllowed=%"PRIu64
           " newVolumeReaders=%"PRIu64" hash=%016"PRIx64"\n",
           n,s.normal,s.recording,s.routes[0],s.routes[1],s.routes[2],s.routes[3],
           s.fast,s.covered,s.early,s.movies,s.hash);
}
