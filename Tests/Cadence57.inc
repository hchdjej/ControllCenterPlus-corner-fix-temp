    // Only the time intervals come from the supplied clip. Gestures are synthetic.
    const double pts[]={
#include "src/Tests/times57.inc"
    };
    assert(sizeof(pts)/sizeof(double)==859);
    int samples=0,loops=0,frozen=0;
    for(style=0;style<7;style++)for(width=1;width<=5;width++)
    for(int recording=0;recording<2;recording++){
        int last=-1,built=0;
        BOOL opened=NO,leaving=NO,sealed=NO;
        for(int i=0;i<859;i++){
            double time=pts[i];
            int cycle=(int)floor(time/1.20);
            double t=time-1.20*cycle;
            if(last!=cycle){
                if(last!=-1){CCPGlowClosing(o);hide57();}
                last=cycle;loops++;opened=leaving=sealed=NO;
                alive=YES;begin57(YES,YES);will57();did57(NO);CCPGlowCapture(recording);
                built=builds;
            }
            ++samples;
            if(i%7==0) {CCPGlowLayout();CCPGlowLayout();flush();}
            if(i%37==0)CCPGlowCapture(!recording);
            if(i%37==5)CCPGlowCapture(recording);
#if NEW
            if(i%103==23) {CCPGlowThermal(YES);frozen++;}
            if(i%103==47) CCPGlowThermal(NO);
#endif
            if(t<.27) {
                double p=t/.27;readState(p,YES);
                if(p<=.26)expect57(0);
            }else if(t<.42){
                if(!opened){opened=YES;readState(1,NO);finish57();}
                expect57(4);
            }else if(t<.70){
                if(!leaving){leaving=YES;begin57(NO,YES);}
                double p=1-(t-.42)/.28; readState(p,YES);
                if(p<=.31)expect57(1);
            }else{
                if(!sealed){sealed=YES;readState(0,NO);expire();}
                if(i%10==0)CCPGlowProgress(o,1);
                if(i%13==0){CCPGlowEdge(o,0,NO);CCPGlowRecoverEdge(o);}
                if(i%9==0)CCPGlowGridVisibility(o,1);
                expect57(1);
            }
            assert(builds==built);
        }
        CCPGlowClosing(o);hide57();
#if NEW
        CCPGlowThermal(NO);
#endif
    }
    printf("input 859 PTS, %d time points in %d synthetic pulls including partials, %d heat signals, extra mounts 0.\n",samples,loops,frozen);
    printf("outside-content points lit %d/%d; missing tiles at rest %d/%d.\n",leaks[0]+leaks[1],attempts[0]+attempts[1],missing,checks);
    assert(!missing && !count && !later && !depth && calls==received);
#if NEW
    assert(!offState);
#endif
    return 0;
