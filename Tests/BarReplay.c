// Pass the preview PCM through the production mixer, RMS sideband and
// display filter instead of playing the precomputed demo drive.
#include "../Audio/FMLevelBus.h"
#include "../Common/MusicBars.h"
#include <stdio.h>
#include <assert.h>
int main(void){
    static FMLegacyDSP dsp;
    FMLegacyPrepare(&dsp);
    MBScene s;
    MBReset(&s,MBOrbit,32);
    int16_t raw[800];
    float in[800],ring[72],bars[96],out[50];
    unsigned j=0;
    while(fread(raw,2,800,stdin)==800) {
        ++j;
        for(int i=0;i<800;i++)in[i]=raw[i]/32768.f;
        FMLegacyFrame f;
        assert(FMLegacyAnalyze(&dsp,in,800,MBBands,FMFrameID(j*17),&f));
        FMLegacyUnpack(&f,ring,bars);
        uint64_t rms=CCPMEncodeRMS(in,800,f.metadata);
        MBInput src={.rms=CCPMDecodeRMS(rms,f.metadata)};
        assert(src.rms>=0 && src.rms<=1);
        assert(CCPMDecodeRMS(rms,f.metadata+17)<0);
        memcpy(src.v,bars,sizeof(src.v));
        MBUpdate(&s,&src,1./60.,0);
        for(int k=0;k<48;k++)out[k]=fmin(1,s.v[k]);
        out[48]=s.bass;out[49]=s.energy;
        assert(fwrite(out,4,50,stdout)==50);
    }
    return j!=2160;
}
