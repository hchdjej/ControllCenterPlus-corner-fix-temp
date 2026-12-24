#pragma once
#include <stddef.h>
typedef struct { size_t width, height; } CCSize;
// Indices are saved preferences. Append new sizes in Settings.json order.
static const CCSize CCConnectivitySizes[]={{2,3},{4,1},{1,3},{3,1},{3,2},{3,3}};
enum { CCConnectivityModeCount=sizeof(CCConnectivitySizes)/sizeof(CCConnectivitySizes[0]) };
static inline CCSize CCConnectivitySize(int mode) {
    return CCConnectivitySizes[mode>=0 && mode<CCConnectivityModeCount ? mode : 1];
}
static inline CCSize CCConnectivityButtonGrid(int mode,size_t count) {
    CCSize grid=CCConnectivitySize(mode);
    // Preserve the five compressed buttons in the original 4x1 layout.
    if (mode==1) grid.width=5;
    // The 3x3 module stays square. Distribute only the rows iOS supplies
    // across its full height, so six buttons don't leave an empty bottom row.
    if (grid.width==3 && grid.height>1 && count<=6)
        grid.height=count<=3 ? 1 : 2;
    if (count<grid.width) grid.width=count;
    return grid;
}
static inline CCSize CCModuleSize(CCSize stock,int wide,int slider,int connectivity,int mode) {
    if (connectivity) return CCConnectivitySize(mode);
    if (slider || (wide && stock.width>0 && stock.height>0)) return (CCSize){2,1};
    return stock;
}

// Logical orientation. Never pass these values as a private UIKit enum.
static inline int CCSliderAxis(int enabled,int expanded,int expandHorizontally,int stock) {
    return enabled ? (!expanded || expandHorizontally) : stock;
}
typedef struct { double x,y,width,height; } CCRect;
static inline CCRect CCCompressedButton(double w,double h,double bw,double bh,
                                       size_t columns,size_t rows,size_t i) {
    if (!columns || !rows || i/columns>=rows || !(w>0 && h>0)) return (CCRect){0};
    double cellW=w/columns,cellH=h/rows;
    if (!(bw>0)) bw=(cellW<cellH?cellW:cellH)*0.8;
    if (!(bh>0)) bh=bw;
    // Keep round controls round in a narrow column or a short row.
    double scale=cellW/bw;
    if (cellH/bh<scale) scale=cellH/bh;
    if (scale<1) { bw*=scale; bh*=scale; }
    // Preserve the outer gaps used by the compressed layout.
    double gx=(w-bw*columns)/(columns+1),gy=(h-bh*rows)/(rows+1);
    return (CCRect){gx+(i%columns)*(bw+gx),gy+(i/columns)*(bh+gy),bw,bh};
}
static inline CCRect CCSliderFill(double width,double height,int horizontal,double level) {
    if (!(level>0)) level=0;
    if (level>1) level=1;
    if (horizontal) return (CCRect){0,0,width*level,height};
    return (CCRect){0,height-height*level,width,height*level};
}
static inline CCRect CCExpandedTrack(double cx,double cy,double availableWidth,double availableHeight) {
    double w=availableWidth-24,h=availableHeight-24;
    if (w<220) w=220;
    if (w>300) w=300;
    if (h<110) h=110;
    if (h>120) h=120;
    return (CCRect){cx-w*.5,cy-h*.5,w,h};
}
