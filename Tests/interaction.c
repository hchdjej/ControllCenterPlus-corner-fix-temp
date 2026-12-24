#include "../Common/SliderLayout.h"
#include "../Common/ModuleIDs.h"
#include <assert.h>
#include <stdio.h>
static int closeEnough(double x,double y) {return fabs(x-y)<1e-6;}
int main(void) {
    int count=0;
    for (int mode=0;mode<CCConnectivityModeCount;mode++) {
        CCSize normal={2,2};
        CCSize zero={0,0}, sentinel={SIZE_MAX,1};
        CCSize grid=CCSizeForTarget(CCModuleConnectivity,normal,1,mode);
        assert(CCSizeForTarget(CCModuleConnectivity,zero,1,mode).width==0);
        assert(CCSizeForTarget(CCModuleConnectivity,sentinel,1,mode).width==SIZE_MAX);
        CCSize cells=CCConnectivityButtonGrid(mode,6);
        int cols=cells.width,rows=cells.height;
        for(int step=48;step<=112;step++) for(int gap=0;gap<=20;gap+=4) {
            double w=step*grid.width+gap*(grid.width-1);
            double h=step*grid.height+gap*(grid.height-1);
            CCRect prior[9];
            for (int i=0;i<rows*cols;i++) {
                CCRect b=CCCompressedButton(w,h,60,60,cols,rows,i);
                assert(closeEnough(b.width,b.height));
                assert(b.x>=-1e-5 && b.y>=-1e-5 && b.x+b.width<=w+1e-5 && b.y+b.height<=h+1e-5);
                if(i%cols) assert(b.x>=prior[i-1].x+prior[i-1].width-1e-5);
                if(i>=cols) assert(b.y>=prior[i-cols].y+prior[i-cols].height-1e-5);
                prior[i]=b;
            }
            assert(!CCCompressedButton(w,h,60,60,cols,rows,cols*rows).width);
            count++;
        }
    }
    printf("%d layout cases passed\n",count);
    assert(CCMatchModule("com.apple.mediaremote.controlcenter.audio").kind==CCModuleVolume);
    assert(CCMatchModule("DisplayModule.bundle").kind==CCModuleBrightness);
    assert(CCMatchModule("com.example.audio").kind==CCModuleOther);
    assert(CCWideShouldBegin(9,-2) && !CCWideShouldBegin(2,9));
    CCWideDrag drag=CCWideStart(.5,150);
    assert(closeEnough(CCWidePosition(&drag,120),1));
    assert(closeEnough(CCWidePosition(&drag,105),.9));
    assert(closeEnough(CCWidePosition(&drag,-120),0));
    assert(closeEnough(CCWidePosition(&drag,-105),.1));
    assert(CCSliderPercent(-1)==0 && CCSliderPercent(.501)==50 && CCSliderPercent(2)==100);
    assert(!CCUseWideSlider(true,true,true,false,false,242,115));
    assert(CCUseWideSlider(true,true,true,true,false,242,115));
    assert(!CCUseWideSlider(true,true,true,true,true,242,115));
    assert(!CCLevelShowsReadout(true,true,false,250,110));
    count=0;
    for(int horizontal=0; horizontal<2;horizontal++) for(int px=48;px<=112;px++)
    for(int font=4;font<=80;font+=4) for(int shift=-200;shift<=200;shift+=20) {
        double w=horizontal?px*2+10:px, h=horizontal?px:px*2+10;
        CCSliderLayout l=CCSliderContents(w,h,horizontal,true,true,font,shift);
        CCRect boxes[]={l.number,l.caption,l.glyph};
        for (int j=0;j<3;j++){
            CCRect b=boxes[j];
            assert(b.x>=-1e-5 && b.y>=-1e-5 && b.width>=0 && b.height>=0);
            assert(b.x+b.width<=w+1e-5 && b.y+b.height<=h+1e-5);
        }
        assert(l.caption.y>=l.number.y+l.number.height-1e-5);
        count++;
    }
    printf("%d slider cases passed\n",count);
}
