#include "../Common/Display93.h"
#include "../Common/ModuleBackground93.h"
#include "../Common/CCPMFramePolicy.h"
#include "../MusicPlus/AlbumMath.h"
#include <stdio.h>
#include <assert.h>

static void timing(void) {
    int rates[]={24,30,48,60,80,90,96,100,120};
    for (unsigned k=0;k<sizeof(rates)/sizeof(*rates);k++) {
        unsigned hz=rates[k];
        double time=0;
        for(unsigned i=0;i<hz*60;i++) {
            CCPMInterval93 step=CCPMIntervalFor93(1./hz);
            assert(step.count>=1 && step.count<=4 && step.fraction>0 && step.fraction<=1);
            time+=step.count*step.fraction/60.;
        }
        assert(fabs(time-60)<1e-8);
        assert(CCPMMinimum93(hz)<=hz);
    }
    for (int i=0;i<100000;i++) {
        double dt=.006+(i%5500)/100000.;
        CCPMInterval93 step=CCPMIntervalFor93(dt);
        assert(fabs(step.count*step.fraction-60*dt)<.000011);
        double speed=.2+.05*(i%97),start=.00001*i;
        double mid=CCPMSpinPhase93(start,dt,speed);
        double combined=CCPMSpinPhase93(mid,.0125,speed);
        double direct=CCPMAlbumAngle(start,dt+.0125,speed);
        assert(fabs(sin(combined)-sin(direct))<1e-11);
        unsigned n=1+i%96, index=(unsigned)(i*91)%n;
        double target=i%113/112.,base=2+(i%300)/10.;
        double one=CCPMBar93(base,target,index,n,CCPMIntervalFor93(1./60));
        double half=CCPMBar93(base,target,index,n,CCPMIntervalFor93(1./120));
        double both=CCPMBar93(half,target,index,n,CCPMIntervalFor93(1./120));
        assert(fabs(both-one)<1e-11 && one>=2 && one<=32);
    }
    assert(CCPMMinimum93(120)==80 && CCPDisplay84(120,false,false)==120);
    assert(CCPMIntervalFor93(NAN).count==1 && CCPMIntervalFor93(4.).count==4);
    puts("PASS 9 display rates and 100000 elapsed intervals, rotation phases and paired 120 Hz vs 60 Hz bars.");
}
static void video(void) {
    for(int fps=1;fps<=60;fps++) {
        CCPMFrameClock c={0};
        double now=100.;
        for(int i=0;i<6000;i++) {
            double due=CCPMPlanFrame(&c,now,(i%120)/(double)fps,1./fps,i%120==0);
            double submit=CCPMSubmitAt93(due,c.period);
            assert(submit<=due && due-submit<=.012001 && (i==0 || submit>=now-1e-8));
            assert(fabs(due-(100.+i/(double)fps))<1e-6);
            now=fmax(now,submit)+.003;
        }
    }
    assert(CCPMImportRate93(120,true,false)==60 && CCPMImportRate93(24,true,false)==24);
    assert(CCPMImportRate93(60,false,false)==30 && CCPMImportRate93(60,false,true)==20);
    assert(CCPMImportRate93(NAN,true,false)==30);
    puts("PASS 360000 model video deadlines including loops and 3 ms delivery delay. Music and shared tile import limits OK.");
}
static void plates(void) {
    for(unsigned i=0;i<32;i++)assert(CCPBackdropLeaf93(i&1,i&2,i&4,i&8,i&16)==(i==1));
    assert(CCPDarkPlate93(0,0,0,.19) && CCPDarkPlate93(.3,.29,.33,.9));
    assert(!CCPDarkPlate93(.1,.3,.1,1) && !CCPDarkPlate93(.1,.1,.4,1));
    assert(!CCPDarkPlate93(.9,.9,.9,1) && !CCPDarkPlate93(0,0,0,0));
    puts("PASS backdrop leaf protection and dark neutral colour policy.");
}
int main(void) {timing();video();plates();}
