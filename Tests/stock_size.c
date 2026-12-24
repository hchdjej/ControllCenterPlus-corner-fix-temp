#include "../Common/SplitGeometry.h"
#include <assert.h>
#include <stdio.h>

static size_t count,odd,grids;
static void near(double a,double b) {
    assert(isfinite(a+b) && fabs(a-b)<1e-6);
}
static void same(CCRect a,CCRect b) {
    near(a.x,b.x); near(a.y,b.y); near(a.width,b.width); near(a.height,b.height);
}
static void target(void) {
    CCPGrid g=CCPArrange(NULL,63);
    CCPReference none={0};
    CCPReference square=CCPConsiderReference(none,g,356,263,77,77,false,3);
    CCPReference wide=CCPConsiderReference(square,g,356,263,170,77,false,3);
    CCPReference focus=CCPConsiderReference(wide,g,356,263,170,77,true,3);
    assert(square.priority==1 && wide.priority==2 && focus.priority==3);
    // An earlier neighbor may have been rounded independently. The order
    // of siblings must not win over a better source on the same grid.
    CCPReference almost=CCPConsiderReference(none,g,356,263,170-1./3,77,false,3);
    assert(almost.priority==2);
    near(CCPConsiderReference(almost,g,356,263,170,77,false,3).width,170);
    near(CCPConsiderReference(wide,g,356,263,170-1./3,77,false,3).width,170);
    near(CCPConsiderReference(focus,g,356,263,170-1./3,77,false,3).width,170);
    // A 2x1 in its transient zoom state, a 1x2, an expanded grid and the
    // enlarged mockups are not the measured system cell.
    const double wrong[][2]={{136,61.6},{77,170},{356,263},{172,79},{174,81},
                             {NAN,77},{170,INFINITY},{0,0},{5,5},{-170,77}};
    for(size_t j=0;j<sizeof(wrong)/sizeof(*wrong);j++)
        assert(!CCPConsiderReference(none,g,356,263,wrong[j][0],wrong[j][1],false,3).priority);
    assert(CCPCompatibleSurface(356,263,356+1./3,263-1./3,3));
    assert(!CCPCompatibleSurface(356,263,356+2./3,263,3));
    assert(!CCPCompatibleSurface(356,263,284.8,210.4,3));
    assert(!CCPCompatibleSurface(356,263,NAN,263,3));
    near(CCPPreviewGap(356),16); near(CCPPreviewHeight(356,3),263);
    CCPGrid mixed=CCPArrange(NULL,3);
    CCPCompactLayout m=CCPResolveLayout(mixed,356,170,none,3);
    same(m.boxes[0],(CCRect){0,0,172,79});
    same(m.boxes[1],(CCRect){184,0,172,79});
    for(int k=2;k<6;k++) same(m.boxes[k],(CCRect){93*(k-2),93,77,77});
    CCRect normal={0,0,170,77};
    same(CCPCompactBFrame(g,0,normal,345,263),normal);
    same(CCPCompactBFrame(g,0,normal,356,240),normal);
    same(CCPCompactBFrame(g,-1,normal,356,263),normal);
    const CCPReference choices[]={none,square,wide,focus};
    for(unsigned i=0;i<4;i++){
        CCPCompactLayout l=CCPResolveLayout(g,356,263,choices[i],3);
        for(int k=0;k<6;k++){
            CCRect b=l.boxes[k];
            same(b,(CCRect){184*(k%2),92*(k/2),172,79});
            same(b,CCPPreviewBFrame(g,k,CCPAlignedBox(g,k,356,263,CCPPreviewGap(356),3)));
            CCRect d=CCPIconBox(b.width,b.height,true,l.scale);
            same(d,(CCRect){35./3,35./3,56,56});
            for(int a=0;a<=1;a++) {
                CCPTextLayout text=CCPWideText(172,79,d,19,a,3);
                near(text.name.x,223./3);near(text.status.x,(a?253.:223.)/3);
                near(text.name.x+text.name.width,text.status.x+text.status.width);
                assert(text.name.y+text.name.height<text.status.y && text.status.width>=79);
            }
            const CCRect shortDisc={0,0,44,44},bigDisc={0,0,60,60};
            near(CCPFitIcon(d,shortDisc,22,22,true).scale*44,56);
            near(CCPFitIcon(d,bigDisc,30,30,true).scale*60,56);
            near(CCPFitIcon(d,shortDisc,22,22,false).scale,1);
            near(CCPFitIcon(d,(CCRect){0,0,44,39},22,22,true).scale,1);
            near(CCPFitIcon(d,(CCRect){0,0,24,24},12,12,true).scale,1);
        }
    }
}
// Independent pixel-space oracle. Cover both row counts, every width mask
// and all +/-1 physical pixel discrepancies in host width and height.
static void devices(void){
    for(int s=2;s<=3;s++) for(int unit=48*s;unit<=91*s;unit++)
    for(int gap=10*s;gap<=20*s;gap+=3) for(int mask=0;mask<64;mask++){
        CCPGrid g=CCPArrange("hwapbc",mask);
        for(int dx=-1;dx<=1;dx++)for(int dy=-1;dy<=1;dy++){
            int W=4*unit+3*gap+dx,H=g.rows*unit+(g.rows-1)*gap+dy;
            double w=W/(double)s,h=H/(double)s;
            double u=unit/(double)s,rw=(2*unit+gap)/(double)s;
            CCPReference ref=CCPConsiderReference((CCPReference){0},g,w,h,rw,u,true,s);
            assert(ref.priority==3);
            CCPCompactLayout l=CCPResolveLayout(g,w,h,ref,s);
            CCPReference small=CCPConsiderReference((CCPReference){0},g,w,h,u,u,false,s);
            assert(small.priority==1);
            CCPCompactLayout backup=CCPResolveLayout(g,w,h,small,s);
            for(int k=0;k<6;k++){
                CCRect a=l.boxes[k];
                assert(a.x>=0 && a.y>=0 && a.x+a.width<=w+1e-6 && a.y+a.height<=h+1e-6);
                double edges[]={a.x,a.y,a.x+a.width,a.y+a.height};
                for(int z=0;z<4;z++) near(edges[z]*s,round(edges[z]*s));
                near(a.height*s,unit+(g.cell[k].w==2?2*s:0));
                if(g.cell[k].w==2) near(a.width*s,2*unit+gap+2*s);
                else assert(fabs(a.width*s-unit)<=1.00001);
                same(backup.boxes[k],a);
                if(!dx && !dy) {
                    CCRect base=CCPCompactBox(g,k,w,h,0,0,s);
                    same(CCPPreviewBFrame(g,k,base),a);
                    if(g.cell[k].w==1) same(a,base);
                    else {
                        near(a.x,base.x-g.cell[k].x);
                        near(a.y,base.y-2.*g.cell[k].y/(g.rows-1));
                    }
                }
                for(int j=0;j<k;j++) {
                    CCRect b=l.boxes[j];
                    assert(a.x+a.width<b.x || b.x+b.width<a.x || a.y+a.height<b.y || b.y+b.height<a.y);
                }
                if(W%2 || H%2) odd++;
                count++;
            }
            grids++;
        }
    }
}
int main(void) {
    target(); devices();
    printf("PASS option B sizing, %zu grids, %zu tiles (%zu with an odd grid dimension)\n",grids,count,odd);
}
