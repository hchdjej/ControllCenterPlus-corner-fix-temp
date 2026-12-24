// Microbenchmark of a steady, legacy mixer plus ring and ordinary spectrum.
// Measures the arithmetic only, without iOS IPC, rendering, or thermal control.
// cc -O3 -march=native -std=c11 Tests/bench79.c -lm -o /tmp/ccpm-bench79
#define _POSIX_C_SOURCE 200809L
#include "../Audio/FMLegacyDSP.h"
#include "../Audio/FMDisplayDSP.h"
#include "../Common/CCPMContinuity79.h"
#include <assert.h>
#include <stdio.h>
#include <time.h>
#include <stdlib.h>
enum {frames=8192,runs=9,rows=128};
static float pcm[rows][512];
static double cpu(void) {
    struct timespec t;
    if(clock_gettime(CLOCK_THREAD_CPUTIME_ID,&t))abort();
    return t.tv_sec+1.e-9*t.tv_nsec;
}
static double run(unsigned version,unsigned n,double *ringSum,double *barSum) {
    FMLegacyDSP dsp;
    FMLegacyPrepare(&dsp);
    CCPMVariation change={0};
    uint64_t tail=0;
    double sum=0,b=0;
    double start=cpu();
    for (unsigned j=0;j<frames;j++) {
        FMLegacyFrame packet;
        float raw[72],bars[96],out[72],old[96];
        double columns[96];
        unsigned width=version==78?n:0;
        uint64_t ms=10000+j*1000u/30;
        if(!FMLegacyAnalyze(&dsp,pcm[j%rows],512,width,ms,&packet))abort();
        FMLegacyUnpack(&packet,raw,bars);
        FMRingShape(raw,out);
        if(version==78) {
            FMBarShape(bars,old,n);
            for(unsigned i=0;i<n;i++)columns[i]=old[i];
        } else {
            CCPMObserveMixer79(&change,&tail,packet.words,ms);
            if(CCPMFlatBands(&change,ms,true))abort();
            CCPMProject79(raw,72,columns,n);
        }
        for (unsigned i=0;i<72;i++)sum+=out[i];
        for (unsigned i=0;i<n;i++)b+=columns[i];
    }
    double elapsed=cpu()-start;
    *ringSum=sum;*barSum=b;
    return elapsed*1.e6/frames;
}
static int cmp(const void *a,const void *b) {
    double x=*(const double*)a,y=*(const double*)b;
    return (x>y)-(x<y);
}
int main(void) {
    for (unsigned j=0;j<rows;j++)for (unsigned k=0;k<512;k++)
        pcm[j][k]=.27*sin(.017*(j%23+1)*k)+.20*cos(.179*k+j*.81)+.09*sin(.56*k+.01*k*j);
    for(unsigned n=24;n<=51;n+=27){
        double times[2][runs],ring[2],bars[2];
        for(unsigned j=0;j<=runs;j++){
            for(unsigned pos=0;pos<2;pos++){
                unsigned i=pos^(j&1u);
                double result=run(78+i,n,&ring[i],&bars[i]);
                if (j)times[i][j-1]=result;
            }
            assert(ring[0]==ring[1] && ring[0]>0 && bars[0]>0 && bars[1]>0);
        }
        for(unsigned i=0;i<2;i++)qsort(times[i],runs,sizeof(double),cmp);
        printf("Linux CPU arithmetic, %u columns, %u x %u packets, median usec/packet v78 %.3f, v79 %.3f, change %+.1f%%, identical ring sums %.0f, bar sums %.0f and %.0f.\n",
               n,runs,frames,times[0][runs/2],times[1][runs/2],100*(times[1][runs/2]/times[0][runs/2]-1),ring[0],bars[0],bars[1]);
    }
}
