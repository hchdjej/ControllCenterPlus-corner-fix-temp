#include "../../MusicPlus/AlbumMath.h"
#include "../../MusicPlus/AlbumSignal.h"
#include "../../Audio/FMLegacyDSP.h"
#include "../../Audio/FMDisplayDSP.h"
#include <stdio.h>
int main(void) {
    static FMLegacyDSP dsp;FMLegacyPrepare(&dsp);
    float pcm[800],bars[96],ring[72],shaped[72];
    double state[72]={0},input[72],rs[72],out[52]={0};
    FMLegacyFrame f={0};
    long i=0;double prev=0,last=-1;
    while (fread(pcm,sizeof(float),800,stdin)==800) {
        if(!FMLegacyAnalyze(&dsp,pcm,800,48,++i,&f))return 2;
        FMLegacyUnpack(&f,ring,bars);FMRingShape(ring,shaped);
        for(int j=0;j<72;j++)input[j]=shaped[j];
        double t=(i-1)/60.;
        for(int k=0;k<48;k++)out[k]=bars[k];
        out[48]=FMRingEnvelope(state,input,rs);
        out[49]=CCPMParticleLevel(out[48],CCPMPeak(input,72));
        out[50]=CCPMSparkBudget(32,out[49],prev,t-last,last<0);
        if(out[50]>0)last=t;
        prev=out[49];
        double sum=0;
        for(int j=0;j<800;j++)sum+=pcm[j]*pcm[j];
        out[51]=sqrt(sum/800.);
        fwrite(out,sizeof(double),52,stdout);
    }
}
