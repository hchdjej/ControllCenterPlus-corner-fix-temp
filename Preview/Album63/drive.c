#include "../../MusicPlus/AlbumMath.h"
#include "../../MusicPlus/FMArtworkMath.h"
#include "../../Audio/FMLegacyDSP.h"
#include "../../Audio/FMDisplayDSP.h"
#include "../../Common/MusicGeometry.h"
#include <stdio.h>
int main(void) {
    static FMLegacyDSP dsp;
    FMLegacyPrepare(&dsp);
    float pcm[800],bars[96],ring[72],shaped[72];
    double state[72]={0}, input[72],values[76]={0};
    FMBeatState beat={0,0,1};
    FMLegacyFrame f={0};
    long i=0;
    while (fread(pcm,sizeof(float),800,stdin)==800) {
        if (!FMLegacyAnalyze(&dsp,pcm,800,0,++i,&f)) return 2;
        FMLegacyUnpack(&f,ring,bars); FMRingShape(ring,shaped);
        for(int j=0;j<72;j++)input[j]=shaped[j];
        double t=(i-1)/60.;
        double strength=t<20?1.:t<24?2.50:1.65;
        values[72]=FMRingEnvelope(state,input,values);
        values[73]=FMBeatStep(&beat,values[72],strength);
        values[74]=CCPMAlbumAngle(values[74],1./60.,t<36?1.:t<37?.2:t<38?1.:t<40?5.:1.);
        values[75]=FMAlbumGeometry(true,3.).start;
        fwrite(values,sizeof(double),76,stdout);
    }
}
