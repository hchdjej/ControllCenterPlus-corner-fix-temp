#include "../Common/GlowFit50.h"
#include "../Common/GlowTransition.h"
#include <assert.h>
#include <stdio.h>
int main(void) {
    int checks=0;
    for (int unit=44;unit<=180;unit++) for(int x=1;x<=4;x++) for(int y=1;y<=4;y++)
        for(int scale=2;scale<=3;scale++) for(int rounding=-2;rounding<=2;rounding++){
            double delta=(double)rounding/scale;
            double w=x*unit+(x-1)*12+delta,h=y*unit+(y-1)*12-delta;
            assert(CCGSingleCell(w,h,unit,unit)==(x==1 && y==1));
            checks++;
        }
    assert(!CCGSingleCell(160,160,80,80));
    assert(!CCGSingleCell(126,126,57,57));
    assert(CCGSingleCell(145,145,145,145));
    assert(CCGSingleCell(80,80,0,0) && !CCGSingleCell(170,170,0,0));
    assert(!CCGSingleCell(0,0,0,0) && !CCGSingleCell(NAN,80,0,0));
    assert(!CCGAligned(80,80,0,0,40,40));
    assert(!CCGAligned(80,80,-.5,-.5,80,80));
    assert(CCGAligned(80,80,.25,.25,79.5,79.5));
    assert(!CCGAligned(80,80,0,0,80,INFINITY));
    assert(!CCGAligned(80,80,0,NAN,80,80));
    int layouts=0;
    for(int scale=2;scale<=3;scale++)for(int level=1;level<=5;level++)for(int style=0;style<7;style++){
        CCGShapeID a={80,80,80,80,0,19,scale,.245,level,style,true};
        assert(!CCGNeedsSlice(a) && CCGSameShape(a,a));
        #define TEST(v) {CCGShapeID b=a;b.v+=1;assert(!CCGSameShape(a,b));}
        TEST(width);TEST(height);TEST(clipWidth);TEST(clipHeight);TEST(top);
        TEST(radius);TEST(scale);TEST(phase);TEST(level);TEST(style);
        CCGShapeID b=a;b.continuous=false;assert(!CCGSameShape(a,b));
        for(int i=0;i<3;i++){
            b=(CCGShapeID){172,264,172,88,88*i,19,scale,.34,level,style,true};
            assert(CCGNeedsSlice(b));
        }
        layouts++;
    }
    printf("PASS %d grid classifications, fractional button alignment, %d shape and slice configurations\n",checks,layouts);
}
