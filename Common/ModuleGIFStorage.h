#pragma once
#include "MusicMisc.h"
#include <string.h>

// v85 adds a larger bounded atlas with its own validation. Old short files use the
// original v81/v82 layout, and v83 long files use a smaller atlas.
// Each file still starts with the header and one uint32 delay per frame.
enum { CCGIFSheetMagic=0x33464343, CCGIFMaxEdge=1024, CCGIFHDMagic=0x34464343, CCGIFHDEdge=1536, CCGIFHDCell=240,
       CCGIFSharpMagic=0x35464343, CCGIFSharpEdge=2048, CCGIFSharpCell=384, CCGIFCompactEdge=1664,
       CCGIFMaxBytes=sizeof(CCPMArtHeader)+4*CCPMArtSourceLimit+4*CCGIFSharpEdge*CCGIFSharpEdge };
static inline unsigned CCGIFColumns(unsigned count) {
    return count && count<=CCPMArtSourceLimit ? (unsigned)ceil(sqrt((double)count)) : 0;
}
static inline CCPMArtHeader CCGIFInput(size_t count) {
    if (count<2 || count>CCPMArtSourceLimit) return (CCPMArtHeader){0};
    if (count<=CCPMArtFrameLimit) return CCPMPlanArt(count);
    unsigned grid=CCGIFColumns((unsigned)count);
    return (CCPMArtHeader){CCGIFSheetMagic,CCGIFMaxEdge/grid-2,(uint32_t)count};
}
// A bounded atlas for new imports. Retain both previous decoders. Never
// allocate extra pixels to enlarge a small source. No frame decimation.
static inline CCPMArtHeader CCGIFHDInput(size_t count,unsigned sourceSide) {
    unsigned grid=count>=2 && count<=CCPMArtSourceLimit ? CCGIFColumns((unsigned)count):0;
    if (!grid || !sourceSide) return (CCPMArtHeader){0};
    unsigned side=CCGIFHDEdge/grid-2;
    if (side>CCGIFHDCell) side=CCGIFHDCell;
    if (side>sourceSide) side=sourceSide;
    return (CCPMArtHeader){CCGIFHDMagic,side,(uint32_t)count};
}
// Imported v85 textures are still valid. Compact and high detail textures use
// the same playback path and never upscale a source during import.
static inline CCPMArtHeader CCGIFSharpInput(size_t count,unsigned sourceSide,bool spacious) {
    if (count<2 || count>CCPMArtSourceLimit || !sourceSide) return (CCPMArtHeader){0};
    unsigned grid=CCGIFColumns((unsigned)count);
    unsigned side=(spacious?CCGIFSharpEdge:CCGIFCompactEdge)/grid-2;
    if (side>CCGIFSharpCell) side=CCGIFSharpCell;
    if (side>sourceSide) side=sourceSide;
    return (CCPMArtHeader){CCGIFSharpMagic,side,(uint32_t)count};
}
static inline unsigned CCGIFSheetEdge(CCPMArtHeader h) {
    if (h.magic==CCGIFSharpMagic) {
        if (!h.side || h.side!=CCGIFSharpInput(h.count,h.side,true).side) return 0;
        return CCGIFColumns(h.count)*(h.side+2);
    }
    if (h.magic==CCGIFHDMagic) {
        if (!h.side || h.side!=CCGIFHDInput(h.count,h.side).side) return 0;
        return CCGIFColumns(h.count)*(h.side+2);
    }
    if (h.magic!=CCGIFSheetMagic || h.count<=CCPMArtFrameLimit ||
        h.count>CCPMArtSourceLimit || !h.side || h.side>CCPMArtMaxEdge) return 0;
    unsigned grid=CCGIFColumns(h.count);
    return h.side==CCGIFMaxEdge/grid-2 ? grid*(h.side+2) : 0;
}
static inline size_t CCGIFLength(CCPMArtHeader h) {
    if (h.count<2) return 0;
    if (h.magic==CCPMArtMagic) return CCPMArtLength(h);
    size_t edge=CCGIFSheetEdge(h);
    return edge ? sizeof(h)+4*h.count+4*edge*edge : 0;
}
static inline bool CCGIFValid(CCPMArtHeader h,size_t size) {
    return size>sizeof(h) && size<=CCGIFMaxBytes && size==CCGIFLength(h);
}
typedef struct {unsigned x,y;} CCGIFCell;
static inline CCGIFCell CCGIFCellAt(unsigned columns,unsigned side,unsigned i) {
    return (CCGIFCell){1+(i%columns)*(side+2),1+(i/columns)*(side+2)};
}
// Called only during import, with one reusable scratch frame. The outer
// pixels prevent bilinear interpolation from sampling an adjacent frame.
static inline bool CCGIFWriteCell(CCPMArtHeader h,unsigned i,const uint8_t *image,size_t imageSize,
                                  uint8_t *sheet,size_t sheetSize) {
    unsigned edge=CCGIFSheetEdge(h);
    if (!edge || i>=h.count || !image || !sheet || imageSize!=4*h.side*h.side ||
        sheetSize!=4*edge*edge) return false;
    CCGIFCell c=CCGIFCellAt(edge/(h.side+2),h.side,i);
    size_t stride=4*edge, row=4*h.side;
    uint8_t *top=sheet+c.y*stride+4*c.x;
    for (unsigned y=0;y<h.side;y++) {
        uint8_t *p=top+y*stride;
        memcpy(p,image+y*row,row);
        memcpy(p-4,p,4);
        memcpy(p+row,p+row-4,4);
    }
    memcpy(top-stride-4,top-4,row+8);
    memcpy(top+h.side*stride-4,top+(h.side-1)*stride-4,row+8);
    return true;
}
// GIF timing is in centiseconds. Preserve even the 1-centisecond case.
// Only absent/invalid delays use the default.
static inline uint32_t CCGIFDelayMS(double seconds) {
    if (!isfinite(seconds) || seconds<=0 || seconds>655.350001) return 100;
    uint32_t ms=(uint32_t)llround(seconds*1000.);
    return ms?ms:100;
}
