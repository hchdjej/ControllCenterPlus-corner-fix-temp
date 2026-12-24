#include "../Common/ModuleGIFLeft.h"
#include <assert.h>
#include <stdio.h>

static int inside(CCGIFArea a,double x,double y) {
    return x>=a.x && x<a.x+a.width && y>=a.y && y<a.y+a.height;
}
int main(void) {
    // Local coordinates in representative 506 × 230 controls. Rectangles
    // bound the large symbol, the nearest label pixel and the small badge.
    const struct {int slot; CCGIFArea icon; int text; CCGIFArea badge;} controls[]={
        {10,{108,78,70,77},217,{318,129,76,44}},
        {13,{103,77,94,66},223,{316,123,78,46}},
        {16,{99,71,86,88},220,{345,128,44,43}},
        {15,{102,71,79,89},209,{351,129,44,44}}
    };
    int art=0,caption=0;
    for(int i=0;i<4;i++){
        double w=506,h=230;
        assert(CCGIFWideButton(controls[i].slot,w/3,h/3));
        CCGIFArea hole=CCGIFLeftHole(w,h);
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            if(inside(controls[i].icon,x,y)){assert(inside(hole,x,y));art++;}
            if(x>=controls[i].text || inside(controls[i].badge,x,y) || y<12 || y>218 || x<14) {
                assert(!inside(hole,x,y));caption++;
            }
        }
        assert(CCGIFSeparateLeft(w,h,controls[i].icon));
        assert(!CCGIFSeparateLeft(w,h,controls[i].badge));
        CCGIFBox def=CCGIFLeftFit(w/3,h/3,CCGIFLeftAnchor(w/3,h/3),100,0,0,3);
        assert(fabs((def.x+def.side*.5)*3-142)<=1 && fabs((def.y+def.side*.5)*3-115)<=1);
    }
    printf("PASS 4 wide controls, %d icon pixels inside the cutouts, %d protected column and edge pixels outside.\n",art,caption);
    unsigned count=0;
    for(int slot=0;slot<64;slot++){
        assert(!CCGIFWideButton(slot,76,76));
        assert(!CCGIFWideButton(slot,76,164));
        assert(!CCGIFWideButton(slot,330,200));
        assert(CCGIFWideButton(slot,164,76)==(slot>=8 && slot!=12 && slot!=18 && slot!=19));
    }
    for(int ph=42;ph<=110;ph+=4)for(int grid=16;grid<=30;grid+=2)for(int px=2;px<=3;px++) {
        double w=ph*grid/10.,h=ph;
        CCGIFBox a=CCGIFLeftAnchor(w,h);
        for(int scale=25;scale<=400;scale+=15)for(int x=-64;x<=64;x+=8)for(int y=-64;y<=64;y+=8){
            CCGIFBox gif=CCGIFLeftFit(w,h,a,scale,x,y,px);
            assert(gif.side>0 && gif.x>=0 && gif.y>=0 && gif.y+gif.side<h);
            assert(gif.x+gif.side<=w*.4+1e-6);
            assert(fabs(round(gif.side*px)-gif.side*px)<1e-6);
            assert(fabs(round(gif.x*px)-gif.x*px)<1e-6);
            assert(fabs(round(gif.y*px)-gif.y*px)<1e-6);
            count++;
        }
        CCGIFBox def=CCGIFLeftFit(w,h,a,NAN,NAN,NAN,NAN);
        assert(def.side>0 && isfinite(def.x+def.y+def.side));
        assert(CCGIFSpansLabel(w,h,(CCGIFArea){0,0,w,h}));
        assert(!CCGIFSpansLabel(w,h,(CCGIFArea){.45*w,.25*h,.15*w,.45*h}));
    }
    printf("PASS %u combinations of size, scale, offset and 2x/3x screens. No GIF entered the protected right column.\n",count);
}
