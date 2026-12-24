// Portable storage and timebase regression. No UIKit or GPU measurements.
#include "../Common/ModuleGIFPlayback.h"
#include "../MusicPlus/AlbumMath.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
static void storage(void) {
    size_t largest=0;
    for(unsigned n=2;n<=2000;n++) {
        CCPMArtHeader old=CCGIFInput(n),h=CCGIFHDInput(n,512);
        assert(CCGIFValid(old,CCGIFLength(old)));
        assert(h.side>=old.side && h.count==n && h.side<=240);
        assert(CCGIFHDInput(n,9).side==9);
        size_t total=CCGIFLength(h);
        unsigned edge=CCGIFSheetEdge(h);
        assert(edge<=1536 && CCGIFValid(h,total));
        if (total>largest) largest=total;
        assert(!CCGIFValid(h,total+1) && !CCGIFValid(h,total-1));
        CCPMArtHeader bad=h;bad.side++;
        assert(!CCGIFLength(bad));
        if (n!=2 && n!=30 && n!=60 && n!=120 && n!=121 && n!=240 && n!=512 && n!=2000) continue;
        printf("GIF %u frames, v83 %u px, v84 %u px, %zu bytes.\n",n,old.side,h.side,total);
        unsigned step=h.side*h.side*4,bytes=4*edge*edge;
        uint8_t *bitmap=calloc(1,bytes),*pixels=malloc(step);
        assert(bitmap && pixels);
        for (unsigned i=0;i<n;i++) {
            for (unsigned k=0;k<step;k++) pixels[k]=(uint8_t)(i*11+k*17);
            assert(CCGIFWriteCell(h,i,pixels,step,bitmap,bytes));
        }
        assert(!CCGIFWriteCell(h,n,pixels,step,bitmap,bytes));
        for (unsigned i=0;i<n;i++) {
            CCGIFCell cell=CCGIFCellAt(CCGIFColumns(n),h.side,i);
            int d=(int)h.side;
            for (int y=-1;y<=d;y++)for(int x=-1;x<=d;x++)for(int c=0;c<4;c++) {
                int a=x<0?0:x>=d?d-1:x,b=y<0?0:y>=d?d-1:y;
                assert(bitmap[4*((cell.y+y)*edge+cell.x+x)+c]==(uint8_t)(i*11+(4*(b*d+a)+c)*17));
            }
        }
        free(pixels);free(bitmap);
    }
    assert(!CCGIFHDInput(2001,50).side && !CCGIFHDInput(1,50).side);
    assert(!CCGIFHDInput(2000,0).side && !CCGIFHDInput(SIZE_MAX,50).side);
    assert(!CCGIFSheetEdge((CCPMArtHeader){CCGIFHDMagic,UINT32_MAX,55}));
    printf("PASS 1999 old and new layouts, 8 complete HD atlases. Largest %zu bytes.\n",largest);
}
int main(void) {
    storage();
    for (int i=1;i<=240;i++)for (int j=0;j<4;j++) {
        unsigned rate=CCPDisplay84(i,j&1,j&2);
        assert(rate>0 && rate<=120 && rate<=(unsigned)i);
        if (j&1) assert(rate<=60);
        if (j&2) assert(rate<=30);
    }
    assert(CCPDisplay84(120,0,0)==120 && CCPDisplay84(120,1,0)==60);
    assert(!CCPPrime84(0,1,100,90,90) && !CCPPrime84(1,0,100,90,90));
    assert(!CCPPrime84(1,1,1000,100,959) && CCPPrime84(1,1,1000,100,958));
    double a[72]={0},b[72]={0},input[72],out[72],ref[72];
    for (unsigned i=0;i<100000;i++) {
        for(unsigned k=0;k<72;k++) input[k]=(i*71+k*11)%251/250.;
        FMRingEnvelope(a,input,ref);
        for(int k=0;k<2;k++) FMRingEnvelope84(b,input,out,CCPFraction84(1./120));
        for(int k=0;k<72;k++)assert(fabs(a[k]-b[k])<1e-11 && fabs(out[k]-ref[k])<1e-11);
    }
    puts("PASS 960 display caps, 100000 paired ring updates at 60 vs 120 Hz.");
}
