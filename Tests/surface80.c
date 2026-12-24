// Test the shipped fit functions on the same seed, input and bounds.
#define main sparkTestsMain
#include "sparks79.c"
#undef main
#include "reference79.h"
int main(void) {
    const unsigned sizes[][2]={{218,225},{240,244},{260,266},{280,295},{320,292},{335,345},{350,345},{350,272},{310,320},{360,341},{390,380},{430,450},{110,110},{120,130},{140,144},{158,150},{180,120},{200,148},{255,175},{325,192},{155,260},{161,168}};
    unsigned total=0,miss[2]={0},faint[2]={0};
    for (unsigned k=0;k<sizeof(sizes)/sizeof(*sizes);k++) {
        unsigned lost[2]={0};
        for(unsigned j=1;j<=16384;j++) {
            double level=.05+.95*MBUnit(j+31);
            double ring[72];for(unsigned i=0;i<72;i++)ring[i]=level*(.55+.45*MBUnit(i+j));
            bool zoom=j&8;
            Box79 b=box79(k<12,sizes[k][0],sizes[k][1],j&2,(j&4)?2.5:1,zoom);
            unsigned serial=j*17+1;
            double dt=(j&16)?.05:1./30.,scale=b.diameter/64.*(zoom?1+.095*level:1.);
            for(unsigned rev=0;rev<2;rev++) {
                FMRingParticle p={0};
                CCPMNewSpark(&p,serial,level,MBUnit(serial),MBUnit(serial+10),MBUnit(serial+20),serial%4);
                double a=(rev?CCPMStartFit79:CCPMBaselineFit79)(&p,dt,b.area,scale,b.badgeSide,b.corner,b.extra,ring,b.start,b.strength,b.reach,j&1);
                assert(isfinite(a) && a>=0 && a<=1);
                lost[rev]+=a<=0;miss[rev]+=a<=0;faint[rev]+=a>0 && a<.03;
            }
            total++;
        }
        printf("%3ux%3u v79 clipped %u, v80 clipped %u / 16384.\n",sizes[k][0],sizes[k][1],lost[0],lost[1]);
    }
    printf("PASS %u pairs. v79 clipped %u faint %u. v80 clipped %u faint %u.\n",total,miss[0],faint[0],miss[1],faint[1]);
    assert(total==360448 && miss[0]>0 && !miss[1] && !faint[1]);
    return 0;
}
