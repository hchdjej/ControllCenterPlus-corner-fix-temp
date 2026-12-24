#pragma once
#include "ModuleGIFStorage.h"

// The first several distinct GIFs retain full resolution. Additional large
// imports have an optional compact copy to keep peak texture use in check.
static inline size_t CCGIFLiveBudget(bool spacious) {
    return (size_t)(spacious?112:72)*1024*1024;
}
static inline bool CCGIFPreferCompact(size_t loaded,bool spacious) {
    return loaded >= CCGIFLiveBudget(spacious);
}
// Speculative reads must fit in existing headroom, leaving one maximum
// atlas available for a new visible selection. Never rescale a spare.
static inline size_t CCGIFSpareRoom(size_t loaded,bool spacious) {
    size_t ceiling=CCGIFLiveBudget(spacious)-CCGIFMaxBytes;
    return loaded<ceiling ? ceiling-loaded : 0;
}
static inline CCPMArtHeader CCGIFCompactPlan(CCPMArtHeader full) {
    if (full.magic!=CCGIFSharpMagic || CCGIFSheetEdge(full)<1400)
        return (CCPMArtHeader){0};
    unsigned grid=CCGIFColumns(full.count);
    if (!grid) return (CCPMArtHeader){0};
    unsigned side=1152/grid-2;
    return CCGIFSharpInput(full.count,side,false);
}
// Reserve a share for each distinct, uncached visible request in this batch.
// One MiB is a quality floor during swaps. Old atlas versions stay readable.
static inline size_t CCGIFShare114(size_t used,size_t pending,bool spacious,bool pressure) {
    size_t cap=CCGIFLiveBudget(spacious);
    size_t room=used<cap?(cap-used)/(pending?pending:1):0;
    if (pressure && room>(2u<<20)) room=2u<<20;
    if (room<(1u<<20)) room=1u<<20;
    return room<CCGIFMaxBytes?room:CCGIFMaxBytes;
}
static inline CCPMArtHeader CCGIFFit114(CCPMArtHeader src,size_t limit) {
    unsigned edge=CCGIFSheetEdge(src);
    size_t base=sizeof(src)+4u*src.count;
    if (!edge || limit<=base || CCGIFLength(src)<=limit) return (CCPMArtHeader){0};
    unsigned grid=CCGIFColumns(src.count);
    unsigned cell=(unsigned)sqrt((double)((limit-base)/4))/grid;
    if (cell<3 || cell-2>=src.side) return (CCPMArtHeader){0};
    return CCGIFSharpInput(src.count,cell-2,true);
}
// Work on each premultiplied BGRA cell independently, off the main thread.
// Resizing the entire texture would mix adjacent frames at the borders.
static inline bool CCGIFScale114(CCPMArtHeader dst,const uint8_t *data,size_t size,uint8_t *out,
                                     size_t length,uint8_t *scratch,size_t capacity) {
    CCPMArtHeader src;
    if (!data || !out || !scratch || size<sizeof(src)) return false;
    memcpy(&src,data,sizeof(src));
    if (!CCGIFValid(src,size)) return false;
    if (dst.magic!=CCGIFSharpMagic || dst.count!=src.count || dst.side>=src.side ||
        !CCGIFSheetEdge(dst) || dst.side>CCGIFSharpCell) return false;
    if (!dst.side || length!=CCGIFLength(dst) || capacity<4u*dst.side*dst.side) return false;
    size_t base=sizeof(src)+4*src.count;
    memcpy(out,&dst,sizeof(dst));
    memcpy(out+sizeof(dst),data+sizeof(src),base-sizeof(src));
    unsigned edge=CCGIFSheetEdge(src),grid=CCGIFColumns(src.count);
    if (!edge || !grid) return false;
    unsigned pos[CCGIFSharpCell],weight[CCGIFSharpCell];
    for(unsigned x=0;x<dst.side;x++) {
        unsigned f=((2*x+1)*src.side*128)/dst.side-128;
        pos[x]=f>>8;
        weight[x]=f&255u;
        if (pos[x]+1>=src.side) return false;
    }
    for (unsigned frame=0;frame<src.count;frame++) {
        CCGIFCell cell=CCGIFCellAt(grid,src.side,frame);
        const uint8_t *start=data+base+4*(cell.y*edge+cell.x);
        for (unsigned y=0;y<dst.side;y++) {
            const uint8_t *row=start+4*pos[y]*edge;
            unsigned ty=weight[y];
            for (unsigned x=0;x<dst.side;x++) {
                const uint8_t *a=row+4*pos[x],*b=a+4*edge;
                unsigned tx=weight[x];
                for (unsigned c=0;c<4;c++) {
                    unsigned top=a[c]*(256-tx)+a[c+4]*tx;
                    unsigned bottom=b[c]*(256-tx)+b[c+4]*tx;
                    scratch[(y*dst.side+x)*4+c]=(top*(256-ty)+bottom*ty+32768)>>16;
                }
            }
        }
        if (!CCGIFWriteCell(dst,frame,scratch,4u*dst.side*dst.side,out+base,length-base)) return false;
    }
    return true;
}

static inline bool CCGIFCompactCopy(const uint8_t *data,size_t size,uint8_t *out,
                                     size_t length,uint8_t *scratch,size_t capacity) {
    CCPMArtHeader src;
    if (!data || size<sizeof(src)) return false;
    memcpy(&src,data,sizeof(src));
    return CCGIFScale114(CCGIFCompactPlan(src),data,size,out,length,scratch,capacity);
}
