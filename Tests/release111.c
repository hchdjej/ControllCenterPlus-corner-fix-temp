#include "../Common/GlowSync111.h"
#include <assert.h>
#include <stdio.h>

int main(void) {
    unsigned checks=0;
    for(int rate=30;rate<=120;rate+=30) {
        for(int end=1;end<=rate;end++) {
            G58Pull pull={.finger=true,.descending=true};
            G57Motion opening=G57Begin(true,true);
            double previous=0;
            for(int frame=0;frame<=end;frame++) {
                double p=(double)frame/rate;
                opening=G111Read(opening,&pull,p,true);
                assert(opening.limit>=previous && opening.limit<=1);
                if (p<=.26) assert(opening.limit==0);
                previous=opening.limit;
                for(int button=0;button<16;button++) {
                    double alpha=fmax(0,fmin(1,(p-.19-.025*button)*5));
                    double measured=G111Local(alpha,1);
                    double output=G111Target(opening.limit,measured,true);
                    assert(output<=alpha && output<=opening.limit && output>=0);
                    if (alpha==0) assert(output==0);
                    if (p>.8) assert(output==1);
                    assert(G111Target(opening.limit,0,false)==opening.limit);
                    checks++;
                }
            }
            double hold=opening.limit;
            for(int i=0;i<2*rate;i++){
                opening=G111Read(opening,&pull,(double)end/rate,true);
                assert(opening.limit==hold);
            }
            for(int frame=end-1;frame>=0;frame--) {
                double p=(double)frame/rate;
                opening=G111Read(opening,&pull,p,true);
                assert(opening.limit<=previous);
                previous=opening.limit;
                assert(opening.limit==G111Ramp(p));
            }
            opening=G111Read(opening,&pull,0,false);
            assert(opening.phase==G57Sealed);
            assert(G111Read(opening,&pull,1,true).limit==0);
            assert(G111Read(opening,&pull,.9,true).limit==0);
        }
        G58Pull close={0};
        G57Motion out=G57Begin(false,true);
        for(int f=rate;f>=0;f--) {
            double p=(double)f/rate;
            out=G111Read(out,&close,p,true);
            assert(out.limit==G111Ramp(p));
            for(int j=0;j<=25;j++) {
                double a=j/25.;
                double y=G111Target(out.limit,G111Local(a,1),true);
                assert(y<=a && y<=out.limit);
                checks++;
            }
        }
        assert(G111Read(out,&close,1,false).limit==0);
        out=G111Read(out,&close,.57,true);
        assert(out.limit==G111Ramp(.57));
        out=G111Read(out,&close,.2,true);
        assert(out.limit==0);
        out=G111Read(out,&close,0,false);
        assert(out.phase==G57Sealed && !out.limit);
    }
    G58Pull d={.finger=true,.descending=true};
    G57Motion s=G57Begin(true,true);
    for(int i=0;i<100;i++) {
        s=G111Read(s,&d,.15,true);
        assert(!s.limit);
    }
    for(int repeat=0;repeat<10;repeat++) {
        s=G111Read(s,&d,1,true);
        assert(!s.limit);
    }
    assert(G111Legacy(1,false)==0 && G111Legacy(.15,true)==0);
    assert(G111Legacy(.5,true)==G111Ramp(.5));
    assert(G111Read(s,&d,1,false).limit==0);
    assert(G111Read(s,&d,NAN,true).limit==0);
    assert(!G111Local(1,0) && !G111Local(0,1) && !G111Local(NAN,1));
    assert(G111Target(1,.35,true)==.35 && G111Target(1,0,true)==0);
    assert(G111Target(1,0,false)==1 && G111Target(0,1,true)==0);
    // Staggered four-button replay: direction alone, blank hold, then
    // alternating real marks, reversal, cancellation and stale progress.
    G58Pull hand={.finger=true,.descending=true};
    G57Motion m=G57Begin(true,true);
    assert(m.limit==0);
    for (unsigned cycle=0;cycle<1000;cycle++) {
        for (unsigned frame=0;frame<100;frame++) {
            double f=(frame<50?frame:100-frame)/50.;
            double p=.08+.83*f;
            m=G111Read(m,&hand,p,true);
            assert(fabs(m.limit-G111Ramp(p))<1e-12);
            for(unsigned idx=0;idx<4;idx++) {
                double normal=fmin(1,fmax(0,(p-.27-.12*idx)*8));
                double selected=idx%2?normal:0;
                double local=fmax(G111Local(idx%2?0:normal,1),G111Local(selected,1));
                double y=G111Target(m.limit,local,true);
                assert(y<=normal && y<=m.limit && y>=0);
                if(p<.26 || !normal) assert(y==0);
                checks++;
            }
        }
    }
    m=G111Read(m,&hand,0,false);
    assert(m.phase==G57Sealed && !G111Read(m,&hand,.87,true).limit);
    printf("PASS 111: %u per-button samples, 30–120 Hz, partial pulls, holds, reversals, dismissal and stale callbacks\n",checks);
    return 0;
}
