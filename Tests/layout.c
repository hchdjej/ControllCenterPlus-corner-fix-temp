#include "../Common/ModuleIDs.h"
#include "../Common/Options.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>

static void same(CCSize a,CCSize b) {
    assert(a.width==b.width && a.height==b.height);
}
int main(void) {
    CCSize stock={2,2}, expected[]={{2,3},{4,1},{1,3},{3,1},{3,2},{3,3}};
    CCSize six[]={{2,3},{5,1},{1,3},{3,1},{3,2},{3,2}};
    _Static_assert(CCConnectivityModeCount==sizeof(expected)/sizeof(*expected),"check all sizes");
    CCModuleMatch m=CCMatchModule("ConnectivityModule.bundle");
    assert(m.kind==CCModuleConnectivity);
    assert(CCKeyIsOption("ccbConnectivityLayoutMode"));
    same(CCConnectivitySize(-1),expected[1]);
    same(CCConnectivitySize(CCConnectivityModeCount),expected[1]);
    for (int mode=0;mode<CCConnectivityModeCount;++mode) {
        CCSize s=CCSizeForTarget(m.kind,stock,1,mode);
        same(s,expected[mode]);
        same(CCSizeForTarget(m.kind,stock,0,mode),stock);
        for (int next=0;next<CCConnectivityModeCount;next++)
            same(CCSizeForTarget(m.kind,s,1,next),expected[next]);
        CCSize cells=CCConnectivityButtonGrid(mode,6);
        same(cells,six[mode]);
        for(int unit=48;unit<=112;unit++){
            double w=s.width*unit,h=s.height*unit;
            size_t n=cells.width*cells.height;
            CCRect a=CCCompressedButton(w,h,60,60,cells.width,cells.height,0);
            CCRect z=CCCompressedButton(w,h,60,60,cells.width,cells.height,n-1);
            assert(fabs(a.x+z.x+z.width-w)<1e-6);
            assert(fabs(a.y+z.y+z.height-h)<1e-6);
            for(size_t i=0;i<n;i++){
                CCRect b=CCCompressedButton(w,h,60,60,cells.width,cells.height,i);
                assert(b.x>=-1e-6 && b.y>=-1e-6 && b.width>0 && b.height>0);
                assert(b.x+b.width<=w+0.001 && b.y+b.height<=h+0.001);
            }
        }
    }
    for(size_t n=1;n<=12;n++) {
        CCSize c=CCConnectivityButtonGrid(5,n);
        assert(c.width==(n<3?n:3));
        assert(c.height==(n<=3?1:n<=6?2:3));
    }
    puts("PASS Connectivity: 6 module sizes, 36 cached size transitions, 390 centered layouts with six supplied controls, 1-12 supplied controls");
}
