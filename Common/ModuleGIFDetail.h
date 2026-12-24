#pragma once
#include "ModuleGIFStorage.h"
// Import only. A bounded four-neighbour luminance adjustment on opaque
// downsampled BGRA pixels. Retain transparency, saturated colours and the
// local colour range. Do not generate bright/dark rims along cutouts.
static inline int CCGIFLightness(const uint8_t *p) {
    return (29*p[0]+150*p[1]+77*p[2]+128)>>8;
}
static inline void CCGIFDetail(uint8_t *pixels,uint8_t *copy,unsigned side) {
    if (!pixels || !copy || pixels==copy || side<3 || side>CCGIFSharpCell) return;
    unsigned stride=side*4;
    memcpy(copy,pixels,stride*side);
    for (unsigned y=1;y+1<side;y++) for (unsigned x=1;x+1<side;x++) {
        unsigned k=y*stride+4*x;
        const uint8_t *p=copy+k,*n[]={p-4,p+4,p-stride,p+stride};
        if (p[3]!=255 || n[0][3]!=255 || n[1][3]!=255 || n[2][3]!=255 || n[3][3]!=255) continue;
        int d=4*CCGIFLightness(p);
        for (int i=0;i<4;i++) d-=CCGIFLightness(n[i]);
        int step=d/8;
        if (!step) continue;
        if (step>10) step=10;
        if (step<-10) step=-10;
        for (int c=0;c<3;c++) {
            int lo=p[c],hi=p[c];
            for (int i=0;i<4;i++) {
                int v=n[i][c];
                if (v<lo) lo=v;
                if (v>hi) hi=v;
            }
            int v=p[c]+step;
            pixels[k+c]=(uint8_t)(v<lo?lo:v>hi?hi:v);
        }
    }
}
