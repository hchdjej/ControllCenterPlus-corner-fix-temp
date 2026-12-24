#include "../Common/ModuleGIFDetail.h"
#include "../Common/VideoPlan.h"
#include "../Common/VideoTargets.h"
#include <assert.h>
#include <stdlib.h>
#include <stdio.h>

static void formats(void) {
    size_t peak=0;
    for(unsigned n=2;n<=CCPMArtSourceLimit;n++) {
        CCPMArtHeader old=CCGIFHDInput(n,512),h=CCGIFSharpInput(n,512,true),small=CCGIFSharpInput(n,512,false);
        assert(CCGIFValid(old,CCGIFLength(old)) && CCGIFValid(h,CCGIFLength(h)));
        assert(CCGIFValid(small,CCGIFLength(small)));
        assert(CCGIFSheetEdge(small)<=1664 && CCGIFSheetEdge(h)<=2048 && h.side<=384);
        assert(h.side>=small.side && small.side>=old.side);
        assert(CCGIFSharpInput(n,9,true).side==9 && h.count==n);
        assert(!CCGIFValid(h,CCGIFLength(h)-1) && !CCGIFValid(h,CCGIFLength(h)+1));
        CCPMArtHeader bad=h;bad.side++;assert(!CCGIFLength(bad));
        if(CCGIFLength(h)>peak)peak=CCGIFLength(h);
        if(n!=2 && n!=30 && n!=60 && n!=120 && n!=240 && n!=512 && n!=2000) continue;
        unsigned prior=1920/CCGIFColumns(n)-2;
        if(prior>320) prior=320;
        assert(h.side>=prior);
        printf("%u GIF frames: v84 %u, v85 large %u, v86 compact %u, v86 large %u px\n",n,old.side,prior,small.side,h.side);
        unsigned edge=CCGIFSheetEdge(h),width=h.side;
        size_t len=4*edge*edge,bytes=4*width*width;
        uint8_t *sheet=calloc(len,1),*frame=malloc(bytes);
        assert(sheet && frame);
        for(unsigned i=0;i<n;i++) {
            memset(frame,(i+1)%251,bytes);
            assert(CCGIFWriteCell(h,i,frame,bytes,sheet,len));
        }
        assert(!CCGIFWriteCell(h,n,frame,bytes,sheet,len));
        for(unsigned i=0;i<n;i++) {
            CCGIFCell cell=CCGIFCellAt(CCGIFColumns(n),width,i);
            for(unsigned y=cell.y-1;y<=cell.y+width;y++)
                for(unsigned x=cell.x-1;x<=cell.x+width;x++)
                    assert(sheet[4*(edge*y+x)]==(i+1)%251);
        }
        free(frame);free(sheet);
    }
    assert(!CCGIFSharpInput(0,1,true).side && !CCGIFSharpInput(2001,1,true).side);
    assert(!CCGIFSharpInput(SIZE_MAX,1,true).side && !CCGIFSharpInput(2,0,true).side);
    printf("PASS 1999 frame counts, both memory budgets, seven padded atlases. Peak %zu bytes.\n",peak);
}
static void pixels(void) {
    uint8_t a[100],original[100],copy[100];
    const uint8_t line[]={30,75,165,210,210};
    for(int k=0;k<25;k++){memset(a+4*k,line[k%5],3);a[4*k+3]=255;}
    memcpy(original,a,100);
    CCGIFDetail(a,copy,5);
    assert(a[4*11]<75 && a[4*12]>165 && a[4*13]==210);
    printf("PASS test edge contrast %d to %d, no overshoot.\n",165-75,a[48]-a[44]);
    original[4*12+3]=0;
    memset(original+4*12,0,3);
    memcpy(a,original,100);
    CCGIFDetail(a,copy,5);
    assert(!memcmp(a+4*11,original+4*11,12));
    for(int i=0;i<256;i++){
        memset(original,i,100);memcpy(a,original,100);CCGIFDetail(a,copy,5);
        assert(!memcmp(original,a,100));
    }
    for(int i=0;i<50000;i++){
        for(int k=0;k<25;k++){
            int alpha=rand()%5 ? 255 : rand()%256;
            a[k*4+3]=alpha;
            for(int j=0;j<3;j++)a[k*4+j]=rand()%(alpha+1);
        }
        memcpy(original,a,100);CCGIFDetail(a,copy,5);
        for(int k=0;k<25;k++){
            assert(a[k*4+3]==original[k*4+3]);
            for(int j=0;j<3;j++){
                int index=k*4+j;
                assert(a[index]<=a[k*4+3] && abs(a[index]-original[index])<=10);
                if(a[k*4+3]!=255)assert(a[index]==original[index]);
            }
        }
    }
    puts("PASS flat colours, transparent boundaries, 1.25 million randomized BGRA pixels.");
}
static void video(void) {
    assert(CCVModule("com.apple.control-center.QRCode")==12);
    assert(CCVModule("com.apple.control-center.QRCodeScannerModule")==12);
    assert(CCVModule("CodeScannerModule")==12 && CCVModule("com.apple.control-center.Flashlight")==11);
    for(unsigned w=2;w<=4096;w+=7)for(unsigned h=2;h<=4096;h+=7)for(int k=0;k<2;k++){
        CCVTilePixels p=CCVTileDimensions(w,h,k);
        assert(p.width<=w && p.height<=h && !(p.width&1) && !(p.height&1));
        assert(CCVCompactTrack(p.width,p.height,20) && !CCVCompactTrack(p.width,p.height,30));
        if (!k) assert(fmax(p.width,p.height)<=768 && fmin(p.width,p.height)<=432);
    }
    assert(!CCVTileDimensions(NAN,1,true).width && !CCVTileDimensions(1,INFINITY,true).height);
    CCVTilePixels p=CCVTileDimensions(1280,720,true);
    assert(p.width==960 && p.height==540);
    p=CCVTileDimensions(720,1280,false);
    assert(p.width==432 && p.height==768);
    for (int m=0;m<16;m++) assert(CCVConnectionOriginal(m&1,m&2,m&4,m&8)==(m==1));
    puts("PASS QR and flashlight IDs, 685000+ video geometry checks, even dimensions, no enlargement.");
}
int main(void) {formats();pixels();video();}
