#include "../Common/GlowGeometry.h"
#include <stdio.h>
#include <assert.h>
static long checked;
static void point(CCGTrack p,CCGPoint v,double margin) {
    double r=p.radius;
    double dx=fmax(0,fabs(v.x-p.w/2)-(p.w/2-r)),dy=fmax(0,fabs(v.y-p.h/2)-(p.h/2-r));
    assert(isfinite(v.x)&&isfinite(v.y));
    assert(v.x>=0&&v.x<=p.w&&v.y>=0&&v.y<=p.h);
    double ax=fabs(v.x-p.w/2)-(p.w/2-r),ay=fabs(v.y-p.h/2)-(p.h/2-r);
    assert(r-hypot(dx,dy)-fmin(fmax(ax,ay),0)>=margin-1.e-7);
    checked++;
}
int main(void) {
    assert(CCGStyleCount==7 && CCGStyleID(1.25)==0 && CCGStyleID(NAN)==0);
    assert(CCGStyleID(-1)==0 && CCGStyleID(9)==0 && CCGStyleID(INFINITY)==0);
    int saved[]={0,1,2,3,5,6,8};
    for (int i=0;i<7;i++) {
        assert(CCGStoredStyle(i)==saved[i] && CCGDecodeStyle(saved[i])==i);
        assert(CCGDecodeStyle(CCGStoredStyle(i))==i);
    }
    assert(CCGDecodeStyle(4)==CCGWhite && CCGDecodeStyle(7)==CCGWhite);
    assert(!CCGDecodeStyle(-1)&&!CCGDecodeStyle(9)&&!CCGDecodeStyle(5.5)&&!CCGDecodeStyle(NAN));
    assert(!CCGDecodeStyle(INFINITY) && CCGStoredStyle(7)==0);
    assert(CCGTideFade(0)==0 && CCGTideFade(1)==0);
    int dims[][2]={{1,1},{2,1},{2,3},{4,1},{1,3},{3,1},{3,2},{3,3},{2,2},{1,2},{4,2},{4,3}};
    int cases=0;
    for(int d=0;d<12;d++)for(int radius=0;radius<=38;radius++)
    for(int level=1;level<=5;level++)for(int k=0;k<2;k++) {
        double unit=k?98.5:73;
        CCGTrack p=CCGFit(unit*dims[d][0]-13,unit*dims[d][1]-13,radius,level,k+2);
        assert(p.samples>=80&&p.samples<=CCGMaxFrames);
        double zero=CCGCenter(p),petal=CCGPetalRadius(p);
        for(int j=0;j<CCGStyleCount;j++) {
            assert(CCGStyleID(j)==j&&CCGLap(p,j)>2&&CCGLap(p,j)<11);cases++;
        }
        double last=-1;
        for(int n=0;n<=120;n++){
            double t=n/120.,drift=CCGDrift(t);
            assert(drift>last&&drift<=1.0001);last=drift;
            point(p,CCGOrnament(p,zero+t,CCGFlowerClearance(p)),petal+.2);
            point(p,CCGAt(p,zero+t),p.dot);
            CCGPoint a=CCGAt(p,zero+t*.5),b=CCGAt(p,zero-t*.5);
            assert(fabs(a.x+b.x-p.w)<1.e-6&&fabs(a.y-b.y)<1.e-6);
            for(int j=0;j<2;j++){
                assert(fabs(CCGWave(t,0,j)-CCGWave(t,1,j))<1.e-6);
                point(p,CCGShift(p,t,CCGWave(t,drift,j)),p.width*.39);
            }
            for(int j=0;j<2;j++) {
                double u=zero+t-CCGWakeLength(p,j);
                point(p,CCGAt(p,u),p.dot);
                assert(CCGTideFade(t)>=0 && CCGTideFade(t)<=1);
                point(p,CCGOrnament(p,u,CCGFlowerClearance(p)),petal+.20);
            }
            assert(CCGFlowers(p)>=3 && CCGFlowers(p)<=8);
            assert(CCGFoam(t)>=0 && CCGFoam(t)<=1);
            if (CCGCrest(t)>=1. || t==0) assert(CCGFoam(t)==0.);
            point(p,CCGAt(p,zero+CCGCrest(t)*.5),p.dot*.74);
            for(int h=0;h<2;h++){
                double halo=CCGWakeHalf(p,t,h,0),core=CCGWakeHalf(p,t,h,1);
                assert(halo<p.inset && halo>=core && core>=CCGWakeHalf(p,t,h,2));
                if(n==120) assert(halo==0 && core==0);
                CCGPoint x=CCGAt(p,zero+drift-t*CCGWakeLength(p,h));
                x.x+=halo*x.nx;x.y+=halo*x.ny;
                point(p,x,.14/p.scale);
            }
            double prev=0;
            for(int j=0;j<4;j++){
                double end=fmin(1,1.43*drift),trail=CCGTideTrail(j);
                double start=fmin(1,fmax(0,1.43*drift-trail));
                assert(start>=prev && start<=end);prev=start;
            }
        }
    }
    printf("PASS 7 styles, 12 footprints, 39 radii, 5 widths, 2 scales: %d combinations, %ld interior samples\n",cases,checked);
}
