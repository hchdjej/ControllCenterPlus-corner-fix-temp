// Compare the algebra and CPU cost on one host. Wall clocks and UIKit
// are intentionally excluded. One thread measures its own CPU time.
#define _POSIX_C_SOURCE 200809L
#include "../MusicPlus/AlbumMath.h"
#include "../Common/MusicBars.h"
#include "reference79.h"
#include <assert.h>
#include <time.h>
#include <stdio.h>
#include <stdlib.h>
#ifdef NDEBUG
#error Requires assertions
#endif
static double input80[256][72];
static double cpu80(void){
    struct timespec t;assert(!clock_gettime(CLOCK_THREAD_CPUTIME_ID,&t));
    return t.tv_sec+t.tv_nsec*.000000001;
}
static double baseline80(double *state,const double *input,double *out,unsigned steps,FMBeatState *beat) {
    double energy=0;
    for(unsigned i=0;i<steps;i++) {
        energy=FMRingEnvelope79(state,input,out);
        FMBeatStep(beat,energy,1.2);
    }
    return energy;
}
static void accuracy80(void) {
    double s[72]={0},a[72]={0},b[72]={0},x[72],y[72],energy;
    FMBeatState old={0,0,1},now=old,particles=old;
    for(unsigned j=0;j<100000;j++){
        unsigned n=(j%4)+1;
        const double *sample=input80[(j*31)%256];
        energy=baseline80(s,sample,x,n,&old);
        assert(FMRenderRing80(a,sample,y,n,&now,1.2)==energy);
        assert(FMRenderRing80(b,sample,NULL,n,&particles,1.2)==energy);
        assert(!memcmp(s,a,sizeof s) && !memcmp(s,b,sizeof s));
        assert(!memcmp(x,y,sizeof x) && !memcmp(&old,&now,sizeof old) && !memcmp(&now,&particles,sizeof old));
    }
    puts("PASS 100000 updates, 1..4 substeps, bitwise identical envelopes, 72 tips, energy, zoom, particles-only energy.");
}
static double measure80(unsigned mode,unsigned steps,unsigned rows,double *result) {
    double s[72]={0},out[72]={0},energy=0;
    FMBeatState beat={0,0,1};double t=cpu80();
    for(unsigned j=0;j<rows;j++) {
        const double *a=input80[j%256];
        double e=mode?FMRenderRing80(s,a,mode==1?out:NULL,steps,&beat,1.2):baseline80(s,a,out,steps,&beat);
        energy+=e+beat.scale+out[j%72];
    }
    *result=energy;
    return (cpu80()-t)*1.e9/rows;
}
static int compare80(const void *a,const void *b){
    double x=*(const double *)a,y=*(const double *)b;
    return (x>y)-(x<y);
}
int main(void){
    for(unsigned i=1;i<256;i++)for(unsigned k=0;k<72;k++)input80[i][k]=MBUnit(i*72+k);
    accuracy80();
    for(unsigned steps=2;steps<=3;steps++){
        double times[3][7],results[3];
        for(unsigned j=0;j<7;j++)for(unsigned k=0;k<3;k++){
            unsigned i=(k+j)%3;
            times[i][j]=measure80(i,steps,24000,results+i);
        }
        assert(results[0]==results[1] && results[2]>0);
        for(unsigned i=0;i<3;i++)qsort(times[i],7,sizeof(double),compare80);
        printf("Linux CPU %u Hz median ns/update, 7 x 24000: v79 %.2f, v80 %.2f (%+.1f%%), v80 particles only %.2f.\n",60/steps,times[0][3],times[1][3],100*(times[1][3]/times[0][3]-1),times[2][3]);
    }
}
