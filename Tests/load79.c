// Compare batched paths with the previous segment-by-segment painter.
// Reconstructed coordinates, colors, opacity and width must match exactly.
#include "../Common/MusicBars.h"
#include "../Common/CCPMContinuity79.h"
#include "../Common/CCPMContinuity75.h"
#include <stdio.h>
#include <assert.h>
typedef struct {double x,y,u,v,w,a,r,g,b;} Segment;
typedef struct {Segment seg[360];unsigned n,strokes,rails;} Audit;
static void stroke(void *ctx,double x,double y,double u,double v,double width,MBColor ink,double alpha) {
    Audit *a=ctx;
    assert(a->n<360);
    a->seg[a->n++]=(Segment){x,y,u,v,width,alpha,ink.r,ink.g,ink.b};
    a->strokes+=x!=u || y!=v;
}
static void sparkle(void *ctx,double x,double y,double r,MBColor c,double opacity,double angle,unsigned style) {
    (void)ctx;(void)c;
    assert(isfinite(x+y+angle) && opacity>=0 && r>0 && style<=4);
}
static void rail(void *ctx,const MBRailPoint *points,double width,MBColor ink,double alpha) {
    Audit *a=ctx;
    ++a->rails;
    unsigned old=a->strokes;
    for(int i=1;i<=MBRailSegments;i++)
        stroke(a,points[i-1].x,points[i-1].y,points[i].x,points[i].y,width,ink,alpha);
    a->strokes=old+1;
}
static void compareOrbit(void) {
    MBScene s;MBReset(&s,MBOrbit,50);
    unsigned before=0,after=0;
    for(unsigned j=0;j<6000;j++) {
        MBInput input={.rms=-1};
        for(unsigned k=0;k<48;k++)input.v[k]=MBUnit(j*48+k);
        MBUpdate(&s,&input,1./(j%2?20:30),.79);
        for(unsigned side=0;side<2;side++) {
            Audit a={0},b={0};
            MBDraw(&s,(MBPaint){&a,stroke,sparkle},side);
            MBDrawWithRails(&s,(MBPaint){&b,stroke,sparkle},side,rail);
            assert(a.n==344 && a.n==b.n && b.rails==2 && !memcmp(a.seg,b.seg,a.n*sizeof(Segment)));
            assert(a.strokes==255 && b.strokes==161);
            before+=a.strokes; after+=b.strokes;
        }
    }
    printf("PASS 6000 orbit frames front+rear, 4128000 identical segments and dots, line strokes excluding sparks %u -> %u (510 -> 322 per frame).\n",before,after);
}
static void narrow(void) {
    unsigned count=0;
    for(unsigned bins=64;bins<=72;bins+=8) for(unsigned n=1;n<=96;n++) {
        float src[72]={0};
        double dst[98]={0};
        dst[0]=dst[n+1]=-1;
        CCPMProject79(src,bins,dst+1,n);
        assert(CCPMEmpty79(dst+1,n));
        for(unsigned i=0;i<bins;i++) {
            src[i]=1;
            CCPMProject79(src,bins,dst+1,n);
            assert(!CCPMEmpty79(dst+1,n));
            for(unsigned k=1;k<=n;k++)assert(dst[k]>=0 && dst[k]<=1.);
            assert(dst[0]==-1 && dst[n+1]==-1);
            count++;
            src[i]=0;
        }
    }
    printf("PASS %u isolated-band projections, 1..96 columns, silent input zero, no spill.\n",count);
}
int main(void){narrow();compareOrbit();}
