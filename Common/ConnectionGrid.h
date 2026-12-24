#pragma once
#include "Geometry.h"
#include <math.h>
#include <stdbool.h>
#include <string.h>

enum { CCPPlane, CCPData, CCPBluetooth, CCPWifi, CCPDrop, CCPHotspot, CCPCount };
#define CCP_DEFAULT_ORDER "pcbwah"
typedef struct { unsigned char x,y,w; } CCPCell;
typedef struct { CCPCell cell[CCPCount]; int rows, columns; } CCPGrid;

static inline bool CCPOrderOK(const char *order) {
    if (!order || strlen(order)!=CCPCount) return false;
    const char *alphabet=CCP_DEFAULT_ORDER;
    unsigned used=0;
    for (int i=0;i<CCPCount;i++) {
        const char *id=strchr(alphabet,order[i]);
        if (!id) return false;
        unsigned bit=1u<<(id-alphabet);
        if (used&bit) return false;
        used|=bit;
    }
    return used==(1u<<CCPCount)-1;
}
// Place each tile in the first available run. A single can fill a gap skipped
// by a wide tile, but a wide tile can never straddle two rows.
// Low six bits are wide flags. The upper six are independently hidden.
static inline unsigned CCPSizeBits(int k,int value) {
    return value<0 ? 1u<<(k+CCPCount) : value>0 ? 1u<<k : 0;
}
static inline bool CCPHidden(unsigned bits,int k) {
    return (bits & (1u<<(k+CCPCount)))!=0;
}
static inline CCPGrid CCPArrange(const char *order,unsigned wide) {
    const char *alphabet=CCP_DEFAULT_ORDER;
    if (!CCPOrderOK(order)) order=alphabet;
    CCPGrid layout={.rows=1,.columns=4};
    unsigned used=0;
    for (int i=0;i<CCPCount;i++) {
        int k=(int)(strchr(alphabet,order[i])-alphabet);
        if (CCPHidden(wide,k)) continue;
        int w=1+((wide>>k)&1);
        for (int n=0;n<12;n++){
            unsigned mask=((1u<<w)-1)<<n;
            if (n%4+w>4 || (used&mask)) continue;
            used|=mask;
            layout.cell[k]=(CCPCell){n%4,n/4,w};
            if (layout.rows<n/4+1) layout.rows=n/4+1;
            break;
        }
    }
    return layout;
}
static inline bool CCPGridEmpty114(CCPGrid grid) {
    for (int i=0;i<CCPCount;i++) if (grid.cell[i].w) return false;
    return true;
}
static inline double CCPGap(double width,double height,int rows) {
    double gap=(rows*width-4*height)/(4-rows);
    if (gap<3 || gap>28) gap=width*14./334.;
    return fmax(0,fmin(gap,fmin(width/12,height/(3*rows))));
}
static inline CCRect CCPBox(CCPGrid layout,int k,double width,double height,double spacing) {
    if (k<0 || k>=CCPCount || layout.rows<1 || layout.rows>3 || layout.columns!=4 ||
        !isfinite(width) || !isfinite(height) || !(width>0 && height>0)) return (CCRect){0};
    CCPCell item=layout.cell[k];
    if (!item.w) return (CCRect){0};
    double gap=spacing>0?fmin(spacing,fmin(width/12,height/(3*layout.rows))):CCPGap(width,height,layout.rows);
    double dx=(width+gap)/4,dy=(height+gap)/layout.rows;
    return (CCRect){item.x*dx,item.y*dy,item.w*dx-gap,dy-gap};
}
// The editor is a scaled model of the 4-column layout. On the reference
// capture, four 77 pt cells plus three 16 pt gutters span 356 pt.
static inline double CCPPreviewGap(double width) {
    return width*16./356.;
}
static inline double CCPPreviewHeight(double width,int rows) {
    double gap=CCPPreviewGap(width);
    return (width+gap)*rows/4-gap;
}


// The packing pass can backfill a skipped single. Swapping two stored
// characters of unequal width can therefore leave the dragged cell in its
// old slot. Prefer a direct swap, then the nearest stable insertion.
static inline int CCPDistance(CCPCell a,CCPCell b) {
    int dx=a.x-b.x,dy=a.y-b.y;
    if (dx<0) dx=-dx;
    if (dy<0) dy=-dy;
    return dx+4*dy;
}
static inline void CCPDropOrder(const char *order,unsigned widths,int from,int to,char result[CCPCount+1]){
    const char *keys=CCP_DEFAULT_ORDER;
    if (!CCPOrderOK(order)) order=keys;
    memcpy(result,order,CCPCount+1);
    if (from==to || from<0 || to<0 || from>=CCPCount || to>=CCPCount) return;
    if (CCPHidden(widths,from) || CCPHidden(widths,to)) return;
    int i=(int)(strchr(order,keys[from])-order),j=(int)(strchr(order,keys[to])-order);
    result[i]=keys[to];result[j]=keys[from];
    if (((widths>>from)&1)==((widths>>to)&1)) return;
    CCPGrid start=CCPArrange(order,widths);
    char exchanged[CCPCount+1];
    memcpy(exchanged,result,sizeof exchanged);
    int best=10000000;
    for(int n=-1;n<2*CCPCount;n++){
        char candidate[CCPCount+1];
        memcpy(candidate,n<0 || n>=CCPCount?exchanged:order,sizeof candidate);
        if (n>=0) {
            int pos=n%CCPCount;
            char moving=candidate[i];
            if (pos>i) memmove(candidate+i,candidate+i+1,pos-i);
            if (pos<i) memmove(candidate+pos+1,candidate+pos,i-pos);
            candidate[pos]=moving;
        }
        CCPGrid g=CCPArrange(candidate,widths);
        CCPCell a=g.cell[from],goal=start.cell[to];
        int missed=(a.y!=goal.y || a.x>=goal.x+goal.w || goal.x>=a.x+a.w);
        int score=missed*100000 + CCPDistance(a,goal)*1000 +
            CCPDistance(g.cell[to],start.cell[from])*40;
        if (!CCPDistance(a,start.cell[from])) score+=500000;
        for(int k=0;k<CCPCount;k++) if (k!=from && k!=to)
            score+=CCPDistance(g.cell[k],start.cell[k]);
        if (score<best) {
            best=score;
            memcpy(result,candidate,sizeof candidate);
            if (!score) return;
        }
    }
}

