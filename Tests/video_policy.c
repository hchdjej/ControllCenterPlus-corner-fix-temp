#include "../Common/VideoPolicy.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <inttypes.h>
#include <pthread.h>
enum { Workers=8 };
typedef struct {uint64_t start,n,c[4],rec;} Worker;
static void *check(void *arg) {
    Worker *w=arg;
    for(uint64_t k=w->start;k<w->start+w->n;k++) {
        uint64_t x=(k+1)*UINT64_C(0x9e3779b97f4a7c15);
        x=(x^(x>>32))*UINT64_C(0xd6e8feb86659fd93);
        unsigned slot=(x>>10)&127, used=(x>>14)%6;
        CCVEnvironment e={!!(x&3),!!(x&4),(x&24)==24,(x&96)==96,(x&896)==896};
        bool enabled=x&0x70000,visible=x&0x380000,ready=x&0xc00000,movie=x&0x3000000;
        bool reuse=used>0 && (x&0xc000000)==0;
        CCVAction a=CCVDecide(e,(int)slot,enabled,visible,ready,movie,reuse,used);
        bool valid=e.presented&&enabled&&visible&&ready&&slot<CCVCount;
        unsigned cap=4;
        CCVAction oracle=CCVHide;
        if(valid) {
            oracle=CCVStill;
            if(movie&&!e.hot&&!e.reduce&&(reuse||used<cap)) oracle=reuse?CCVShare:CCVPlay;
        }
        assert(a==oracle);
        w->c[a]++;w->rec+=e.recording;
    }
    return NULL;
}
int main(int argc,char **argv) {
    const uint64_t n=argc>1?strtoull(argv[1],NULL,10):100000;
    Worker work[Workers]={0};pthread_t threads[Workers];
    uint64_t counts[4]={0},rec=0;
    for(int i=0;i<Workers;i++) {
        work[i].start=i*n/Workers;
        work[i].n=(i+1)*n/Workers-work[i].start;
        int rc=pthread_create(&threads[i],NULL,check,&work[i]);assert(!rc);
    }
    for(int i=0;i<Workers;i++) {
        int rc=pthread_join(threads[i],NULL);assert(!rc);
        for(int j=0;j<4;j++) counts[j]+=work[i].c[j];
        rec+=work[i].rec;
    }
    assert(n==counts[0]+counts[1]+counts[2]+counts[3]);
    printf("PASS video policy cases=%"PRIu64" normal=%"PRIu64" capture=%"PRIu64" hide=%"PRIu64" poster=%"PRIu64" shared=%"PRIu64" play=%"PRIu64"\n",n,n-rec,rec,counts[0],counts[1],counts[2],counts[3]);
}
