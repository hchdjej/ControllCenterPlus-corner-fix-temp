#include "../Common/ModuleGIFLeft.h"
#include <assert.h>
#include <stdio.h>
static int covers(CCGIFArea r,double x,double y){
    return x>=r.x && x<r.x+r.width && y>=r.y && y<r.y+r.height;
}
int main(void) {
    // Representative local coordinates for two titles, two status
    // captions and the badge area in each of the four wide controls.
    const struct {double w,h;CCGIFArea badge;double endText,endTitle;} cases[]={
        {504,229,{316,130,77,45},293,102},
        {504,229,{323,122,78,47},299,100},
        {504,222,{344,123,45,45},313,102},
        {504,222,{349,125,45,46},298,102}
    };
    for(unsigned i=0;i<4;i++){
        CCGIFArea r=CCGIFRightHole(cases[i].w,cases[i].h),art=cases[i].badge;
        assert(covers(r,art.x,art.y) && covers(r,art.x+art.width-1,art.y+art.height-1));
        assert(r.x>cases[i].endText && r.y>cases[i].endTitle);
        assert(CCGIFSeparateRight(cases[i].w,cases[i].h,art));
        assert(!CCGIFSeparateLeft(cases[i].w,cases[i].h,art));
    }
    int tests=0;
    for(int h=38;h<=110;h+=4) for(int ratio=16;ratio<=30;ratio+=2)
    for (int p=2;p<=3;p++)for(int z=25;z<=400;z+=15)
    for(int dx=-64;dx<=64;dx+=8)for(int dy=-64;dy<=64;dy+=8) {
        double w=h*ratio/10.;
        CCGIFBox a=CCGIFRightFit(w,h,CCGIFRightAnchor(w,h),z,dx,dy,p);
        CCGIFBox b=CCGIFLeftFit(w,h,CCGIFLeftAnchor(w,h),z,-dx,-dy,p);
        assert(a.side>0 && a.x>=.63*w-1e-6 && a.y>=.512*h-1e-6);
        assert(a.x+a.side<=.899*w+1e-6 && a.y+a.side<=.858*h+1e-6);
        assert(b.x+b.side<=w*.4+1e-6 && a.x>b.x+b.side);
        assert(fabs(a.x*p-round(a.x*p))<1e-6 && fabs(a.side*p-round(a.side*p))<1e-6);
        tests++;
    }
    int selected=0;
    for(int i=0;i<64;i++){
        assert(!CCGIFValidMode(i,-1) && !CCGIFValidMode(i,6));
        for(int active=0;active<=1;active++)for(int bits=0;bits<16;bits++){
            int l=CCGIFMode(i,active,bits&1,bits&2);
            int r=CCGIFRightMode(i,active,bits&4,bits&8);
            int expected=CCGIFStateful(i)?(active?((bits&4)?4:3):((bits&8)?5:3)):3;
            assert(r==expected && CCGIFValidMode(i,r)==CCGIFHasRight(i));
            assert(l<3 && CCGIFValidMode(i,l));selected++;
        }
    }
    printf("PASS %d two-sided layouts, %d independent variant combinations, four badge regions and caption boundaries.\n",tests,selected);
}
