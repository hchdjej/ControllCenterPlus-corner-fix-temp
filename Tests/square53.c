#include "../Common/SquareSlider.h"
#include "../Common/StackSurface.h"
#include "../Common/SliderThemePolicy.h"
#include "../Common/GlowFit50.h"
#include "../Common/VolumeVisual.h"
#include <assert.h>
#include <stdio.h>

static void grid(void) {
    CCSize stock[]={{1,1},{1,2},{2,1},{0,2},{1,0},{1,SIZE_MAX},{SIZE_MAX,1}};
    for(unsigned i=0;i<sizeof stock/sizeof stock[0];i++) for(int wide=0;wide<=1;wide++) {
        CCSize saved=CCLevelModuleSize(stock[i],wide);
        CCSize s=CCPSquareGrid(saved,true);
        CCSize back=CCPSquareGrid(CCLevelModuleSize(s,wide),false);
        assert(back.width==saved.width && back.height==saved.height);
        if(i<3) {
            assert(s.width==1 && s.height==1);
            assert(back.width==(wide?2:1) && back.height==(wide?1:2));
        } else assert(s.width==stock[i].width && s.height==stock[i].height);
    }
    CCPGroupPlan p=CCPEmptyGroup();
    for(int i=0;i<3;i++) CCPSelectRow(&p,i,i,(CCSize){1,1});
    assert(CCPCompleteGroup(&p,true,false,3));
    for(int i=0;i<3;i++) {
        CCPGridRect r=CCPRowRect((CCPGridRect){{0,0},{2,3}},i);
        assert(r.size.width==2 && r.size.height==1 && r.origin.y==(size_t)i);
    }
    for(int f=0;f<64;f++) {
        bool on=f&1,wide=f&2,grouped=f&4,expanded=f&8,openWide=f&16,split=f&32;
        assert(CCPSquareVisible(on,expanded,grouped,split,78,78)==(on&&!expanded&&!grouped&&!split));
        bool axis=CCPSquareHorizontal(on,wide,grouped,expanded,openWide);
        bool horizontal=CCUseWideSlider(true,axis,expanded,openWide,split,240,88);
        if(expanded) assert(horizontal==(!split && (on || wide) && openWide));
        else assert(horizontal==(!split && (grouped || (!on && wide))));
        assert(!CCUseWideSlider(true,axis,expanded,openWide,split,80,80));
        assert(!CCUseWideSlider(true,axis,expanded,openWide,split,80,210));
        assert(!CCPSquareVisible(on,expanded,grouped,split,80,170));
        assert(!CCPSquareVisible(on,expanded,grouped,split,170,80));
    }
    assert(!CCPSquareFits(NAN,78) && !CCPSquareFits(78,INFINITY));
    assert(!CCPSquareFits(0,0) && !CCPSquareFits(256,256));
    assert(CCPSquareFits(72.5,73) && CCPSquareFits(82,82.5));
}

static void inside(CCRect r,double w,double h) {
    assert(r.width>0 && r.height>0);
    for(int i=0;i<4;i++) {
        double x=r.x+(i&1?r.width:0),y=r.y+(i&2?r.height:0);
        assert(hypot(x-w*.5,y-h*.5)<.49*fmin(w,h));
    }
}
static void geometry(void) {
    double fonts[]={0,4,13,20,80,NAN},offsets[]={-200,-8,0,8,200,NAN};
    int count=0;
    for(int edge=32;edge<=168;edge++) for(int dim=-1;dim<=1;dim++) for(int mask=0;mask<4;mask++)
    for(int i=0;i<6;i++) for(int j=0;j<6;j++) {
        double w=edge+(dim<0 && edge<168?.5:0),h=edge+(dim>0 && edge<168?.5:0);
        bool num=mask&1,caption=mask&2;
        CCSliderLayout l=CCPSquareContents(w,h,num,caption,fonts[i],offsets[j]);
        inside(l.glyph,w,h);
        assert(fabs(l.glyph.x+l.glyph.width/2-w*.5)<1e-8);
        if (num) {
            inside(l.number,w,h);
            assert(l.number.y+l.number.height<(caption?l.caption.y:l.glyph.y));
        } else assert(!l.number.height);
        if (caption) {
            inside(l.caption,w,h);
            assert(l.caption.y+l.caption.height<l.glyph.y);
        } else assert(!l.caption.height);
        if(!mask)assert(fabs(l.glyph.y+l.glyph.height/2-h*.5)<1e-8);
        if(!dim)assert(CCGSingleCell(w,h,w,h) && CCGAligned(w,h,0,0,w,h));
        count++;
    }
    printf("PASS %d 1x1 layouts, 32..168 pt, circular clipping, stable glyph and optional labels\n",count);
}
static void fill(void) {
    int count=0;
    for(int e=32;e<=168;e++) for(int scale=1;scale<=3;scale++) for(int i=0;i<=100;i++){
        double level=i/100.;
        CCRect r=CCSliderFill(e,e,false,level);
        assert(!r.x && r.width==e && fabs(r.y+r.height-e)<1e-7 && fabs(r.height-e*level)<1e-7);
        CCVolumeMeter m=CCVVolumeMeter(e,e,scale,level,false,false);
        assert(m.valid && m.alpha>0 && m.fill.width==e);
        assert(fabs(m.fill.height-r.height)<=.5/scale+1e-7 && fabs(m.fill.y+m.fill.height-e)<1e-7);
        count++;
    }
    printf("PASS %d native and video fill geometries, 0..100%%, bottom anchored, 1x to 3x\n",count);
}
int main(void) {
    grid();geometry();fill();
    assert(CCPChooseLevel(true,false,true,true)==CCPKeepNative);
    assert(CCPChooseLevel(true,false,false,true)==CCPShowPNG);
    assert(CCPChooseLevel(true,false,false,false)==CCPKeepNative);
    assert(CCPChooseLevel(true,true,true,true)==CCPMirrorCA);
    puts("PASS 1x1, saved layout, expansion direction, grouping, split and theme policies");
}
