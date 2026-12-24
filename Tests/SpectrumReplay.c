// Replays mono 48 kHz signed PCM from stdin. One output row per 60 Hz frame.
#include "../Common/CCPMSpectrum.h"
#include "../Audio/CCPMPCM.h"
#include "../Audio/FMDisplayDSP.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
int main(int argc,char **argv) {
    assert(argc==2);
    int n=atoi(argv[1]); assert(n>0 && n<=96);
    static FMLegacyDSP dsp;
    FMLegacyPrepare(&dsp);
    int16_t raw[800];
    float window[512],ring[72],bars[96],shaped[96],out[96];
    double state[96]={0};
    uint64_t seq=0;
    while (fread(raw,2,800,stdin)==800) {
        size_t samples=CCPMWindow(raw,800,sizeof(raw),1,CCPMSigned16,window);
        FMLegacyFrame f;
        assert(FMLegacyAnalyze(&dsp,window,samples,n,++seq,&f));
        FMLegacyUnpack(&f,ring,bars);
        FMBarShape(bars,shaped,n);
        for(int i=0;i<n;i++) out[i]=state[i]=FMBarHeight(state[i],shaped[i],i,n);
        assert(fwrite(out,4,n,stdout)==(size_t)n);
    }
    return 0;
}
