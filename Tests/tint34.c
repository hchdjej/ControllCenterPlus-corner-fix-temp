#include <assert.h>
#include <math.h>
#include <stdio.h>
#include "../Common/VideoTint.h"
#include "../Common/VolumeVisual.h"
#include "../Common/VideoGeometry.h"

static int equal(double a,double b) {return fabs(a-b)<1e-8;}
int main(void) {
    unsigned cases=0,levels=0;
    assert(CCVCount==64);
    for(int i=-1;i<=CCVCount;i++) for(int movie=0;movie<2;movie++) {
        CCVTintKind type=CCVTintFor(i,movie);
        assert(type==((!movie || i<1 || i>=CCVCount)?CCVTintOff:
                     i==1?CCVTintConnection:(i==2||i==3)?CCVTintLevel:CCVTintToggle));
    }
    for(unsigned mask=0;mask<32768;mask++) for(int i=0;i<15;i++)
        for(int on=0;on<2;on++) for(int expanded=0;expanded<2;expanded++){
            bool movie=(mask&(1u<<i))!=0;
            double opacity=CCVTintSelection(i,movie,on,expanded);
            bool tint=i>=4 && movie && on;
            assert(equal(opacity,tint?(expanded?.22:.34):0));
            if (i==2 || i==3) {
                assert(equal(CCVTintWide(false,movie,expanded),1));
                assert(equal(CCVTintWide(true,movie,expanded)*.82,movie?(expanded?.22:.34):.4592));
            }
            cases++;
        }
    for(int wide=0;wide<2;wide++) for(int expanded=0;expanded<2;expanded++)
        for(int scale=1;scale<=3;scale++) for(int n=0;n<=10000;n++){
            double value=n*.0001, width=wide?182:84, height=wide?84:182;
            CCVolumeMeter m=CCVVolumeMeter(width,height,scale,value,wide,expanded);
            assert(m.valid && equal(m.alpha,expanded?.22:.34));
            double length=wide?m.fill.width:m.fill.height;
            assert(fabs(length-value*182)<=.50001/scale);
            assert(wide?m.fill.x==0:equal(m.fill.y+m.fill.height,height));
            assert(equal(m.alpha,CCVTintWide(true,true,expanded)*.82));
            levels++;
        }
    for(int i=0;i<=1000;i++){
        double saved=i/1000., applied=CCVTintDim(saved,.34);
        assert(applied<=saved && applied<=.34);
        assert(CCVCanRestore(applied,applied));
        assert(!CCVCanRestore(applied+.05,applied));
        assert(equal(CCVTintDim(saved,.22),fmin(.22,saved)));
        assert(equal(CCVTintDim(saved,.34),applied));
    }
    printf("PASS 34: %u video/selection/expansion cases, %u slider samples, 1001 native alpha cases\n",cases,levels);
}
