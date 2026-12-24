#include "../Common/SplitGeometry.h"
#include <assert.h>
#include <stdio.h>
#include <stddef.h>

static void same(double a,double b) { assert(isfinite(a+b) && fabs(a-b)<1e-6); }
static unsigned motions, fits, comparisons;
static void checkDisc(CCRect slot,CCRect disc,double mx,double my,bool measuredWide) {
    CCPIconPlacement p=CCPFitIcon(slot,disc,mx,my,measuredWide);
    double x=p.cx+(disc.x-mx)*p.scale,y=p.cy+(disc.y-my)*p.scale;
    double w=disc.width*p.scale,h=disc.height*p.scale;
    same(x+w/2,slot.x+slot.width/2);same(y+h/2,slot.y+slot.height/2);
    assert(p.scale>0 && p.scale<=(measuredWide?4./3.:1.) && x>=slot.x-1e-6 && y>=slot.y-1e-6);
    if (measuredWide && disc.width>=36 && slot.width<=disc.width*4./3.) same(w,slot.width);
    assert(x+w<=slot.x+slot.width+1e-6 && y+h<=slot.y+slot.height+1e-6);
    same(w/h,disc.width/disc.height);
    fits++;
}
int main(void){
    const CCPGrid wide=CCPArrange(NULL,63);
    // Reported 1290-pixel iPhone captures. The grid is 1068 x 789 at 3x.
    for(int k=0;k<CCPCount;k++) {
        CCRect r=CCPCompactBox(wide,k,356,263,170,77,3);
        same(111+3*r.x,k%2?669:111);same(95+3*r.y,95+279*(k/2));
        same(3*r.width,510);same(3*r.height,231);
        CCRect fallback=CCPCompactBox(wide,k,356,263,0,0,3);
        same(fallback.x,r.x);same(fallback.y,r.y);
        same(fallback.width,r.width);same(fallback.height,r.height);
        r=CCPCompactBFrame(wide,k,r,356,263);
        same(111+3*r.x,k%2?663:111);same(95+3*r.y,95+276*(k/2));
        same(3*r.width,516);same(3*r.height,237);
        CCRect slot=CCPIconBox(r.width,r.height,true,3);
        same(slot.width*3,168);same(slot.height*3,168);
        same(slot.x*3,35);same(slot.y*3,35);
        checkDisc(slot,(CCRect){-3.204,0,60,60},26.796,26.796,true);
        // Changing only the parent transform must not shrink the stored
        // model geometry. Compare the composited edges to the B grid.
        for (int frame=0;frame<=240;frame++) {
            double z=.8+.22*(1-cos(frame*3.141592653589793/120))/2;
            double tx=178*(1-z),ty=131.5*(1-z);
            CCRect local=CCPCompactBox(wide,k,356,263,170,77,3);
            local=CCPCompactBFrame(wide,k,local,356,263);
            same(local.x*z+tx,(k%2)*184*z+tx);
            same(local.y*z+ty,(k/2)*92*z+ty);
            same(local.width*z,172*z); same(local.height*z,79*z);
            same(local.width,172);same(local.height,79);
            motions++;
        }
    }
    assert(!CCPMatchesWide(wide,356,263,136,61.6));
    assert(!CCPMatchesWide(wide,356,263,77,170));
    assert(!CCPMatchesWide(wide,356,263,NAN,77));
    assert(!CCPMatchesWide(wide,356,263,356,263));
    assert(!CCPCompactBox(wide,-1,356,263,170,77,3).width);
    assert(!CCPIconBox(NAN,77,true,3).width);
    // No neighbor yet: a short, two-row grid with a large gap must agree
    // with the geometry obtained once iOS attaches the reference module.
    CCPGrid small=CCPArrange("hwapbc",0);
    for(int k=0;k<6;k++) {
        CCRect before=CCPCompactBox(small,k,252,116,0,0,3);
        CCRect after=CCPCompactBox(small,k,252,116,116,48,3);
        same(before.width,48);same(before.height,48);
        same(before.x,after.x);same(before.y,after.y);
        same(before.width,after.width);same(before.height,after.height);
        CCRect fractional=CCPCompactBox(wide,k,356,263,170.16,77.16,3);
        same(fractional.width,170);same(fractional.height,77);
    }
    for (unsigned sizes=0;sizes<64;sizes++) {
        CCPGrid g=CCPArrange("abwphc",sizes);
        for (int s=2;s<=3;s++) for(int unit=50;unit<=96;unit+=2)
        for (int gap=10;gap<=20;gap+=2) for (int off=-1;off<=1;off++) {
            double rw=2*unit+gap,w=2*rw+gap,h=unit*g.rows+gap*(g.rows-1)+off/(double)s;
            assert(CCPMatchesWide(g,w,h,rw,unit));
            CCRect row[6];
            for(int k=0;k<6;k++){
                CCPCell cell=g.cell[k];
                CCRect b=CCPCompactBox(g,k,w,h,rw,unit,s);
                same(b.width,cell.w==2?rw:unit);same(b.height,unit);
                b=CCPCompactBFrame(g,k,b,w,h);
                assert(b.x>=0 && b.y>=0 && b.x+b.width<=w+1e-5 && b.y+b.height<=h+1e-5);
                for(int j=0;j<k;j++) {
                    CCRect a=row[j];
                    assert(a.x+a.width<b.x || a.y+a.height<b.y || b.x+b.width<a.x || b.y+b.height<a.y);
                }
                row[k]=b;
                CCRect icon=CCPIconBox(b.width,b.height,cell.w==2,s);
                same(icon.width,icon.height);
                assert(fabs(icon.y+icon.height/2-b.height/2)<=.500001/s);
                if (cell.w==2) {
                    same(icon.width*s,round(icon.width*s));
                    same(icon.x*s,round(icon.x*s));
                    same(icon.y*s,round(icon.y*s));
                } else {
                    same(icon.y+icon.height/2,b.height/2);
                    same(icon.width,fmin(68,fmin(b.width,b.height)*.696));
                }
                assert(icon.x>0 && icon.y>0 && icon.x+icon.width<b.width);
                double diameters[]={42,50,60,68,72};
                for (size_t j=0;j<5;j++){
                    double d=diameters[j];
                    checkDisc(icon,(CCRect){-3.2,1.5,d,d},unit/2.,unit/2.,cell.w==2);
                }
                if (cell.w==2) {
                    for(int radius=0;radius<=38;radius++) {
                        CCPTextLayout t=CCPWideText(b.width,b.height,icon,radius,true,s);
                        assert(t.name.x>icon.x+icon.width && t.name.width>10);
                        assert(t.name.y>=0 && t.status.y+t.status.height<=b.height);
                        assert(t.name.y+t.name.height<t.status.y);
                        assert(t.status.x>t.dot.x+t.dot.width && t.status.width>10);
                        assert(t.status.x+t.status.width<=b.width-5+.0001);
                    }
                }
                comparisons++;
            }
        }
    }
    printf("%u transformed edges, %u calibrated frames, %u icon placements passed\n",motions,comparisons,fits);
}
