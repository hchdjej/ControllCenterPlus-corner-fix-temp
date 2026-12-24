#pragma once
#include "StackModel.h"
#include "ModuleIDs.h"

// Only integer grid coordinates are accepted, never a CGRect or a scalar size.
typedef struct { size_t x,y; } CCPGridPoint;
typedef struct { CCPGridPoint origin; CCSize size; } CCPGridRect;
static inline bool CCPGridRectEncoding(const char *s) {
    if (!s || strncmp(s,"{CCUILayoutRect=",16)) return false;
    unsigned fields=0,depth=0,parts=0;
    for (const char *p=s;*p;p++) {
        if (*p=='{') {
            if (++depth>2) return false;
            if (depth==2) parts++;
            while (*p && *p!='=') ++p;
            if (!*p) return false;
        } else if (*p=='"') {
            do { ++p; } while (*p && *p!='"');
            if (!*p) return false;
        } else if (*p=='}') {
            if (!depth || (depth==2 && fields!=2*parts)) return false;
            if (--depth==0 && p[1]) return false;
        } else if ((*p=='Q'||*p=='q') && depth==2) fields++;
        else return false;
    }
    return !depth && fields==4 && parts==2;
}
static inline int CCPStackMatch(CCModuleMatch match) {
    if (match.kind==CCModuleWide && match.key && !strcmp(match.key,"ccb2x1_AudioModule"))
        return CCPStackIndex("HearingAidsModule");
    return match.kind==CCModuleWide && match.key ?
        CCPStackIndex(match.key+sizeof("ccb2x1_")-1) : -1;
}
typedef struct {
    size_t slot[3];
    size_t insertion;
    unsigned mask;
    bool invalid;
} CCPGroupPlan;
static inline CCPGroupPlan CCPEmptyGroup(void) {
    return (CCPGroupPlan){{SIZE_MAX,SIZE_MAX,SIZE_MAX},0,0,false};
}
static inline void CCPSelectRow(CCPGroupPlan *p,int row,size_t index,CCSize size) {
    if (row<0 || row>=CCPStackRows) return;
    if ((p->mask & (1u<<row)) || size.height!=1 || size.width<1 || size.width>2) {
        p->invalid=true; return;
    }
    p->slot[row]=index;
    p->mask|=1u<<row;
}
static inline bool CCPCompleteGroup(CCPGroupPlan *p,bool enabled,bool firstConnections,size_t n) {
    if (!enabled || n<3 || p->invalid || p->mask!=7) return false;
    for (int i=0;i<3;i++) {
        if (p->slot[i]>=n) return false;
        for(int j=0;j<i;j++) if(p->slot[i]==p->slot[j]) return false;
    }
    p->insertion=firstConnections && n>3?1:0;
    return true;
}
static inline bool CCPIsMember(CCPGroupPlan p,size_t index) {
    return index==p.slot[0] || index==p.slot[1] || index==p.slot[2];
}
static inline bool CCPGroupFits(CCPGridRect block) {
    return block.size.width==2 && block.size.height==3 &&
           block.origin.x<4096 && block.origin.y<4096;
}
static inline bool CCPGroupOverlap(CCPGridRect a,CCPGridRect b) {
    // A missing result cannot establish separation. Preserve the native grid.
    if (!b.size.width || !b.size.height || b.origin.x>=4096 || b.origin.y>=4096) return true;
    if (b.size.width>4096 || b.size.height>4096) return true;
    return b.origin.x<a.origin.x+2 && b.origin.y<a.origin.y+3 &&
           a.origin.x<b.origin.x+b.size.width && a.origin.y<b.origin.y+b.size.height;
}
static inline CCPGridRect CCPRowRect(CCPGridRect block,int row) {
    if (!CCPGroupFits(block)||row<0||row>=3) return (CCPGridRect){0};
    block.origin.y+=(size_t)row;
    block.size.height=1;
    return block;
}
// Expand into just the two inter-row gaps. The exterior footprint and
// each module's independent hit region remain owned by Control Center.
static inline bool CCPCanJoinRow(CCRect whole,CCRect ordinary,int row,double scale) {
    if (row<0 || row>=3 || !isfinite(whole.x) || !isfinite(whole.y) ||
        !isfinite(whole.width) || !isfinite(whole.height) || !isfinite(scale) || scale<=0 ||
        whole.width<88 || whole.height<132 || whole.height>2048 || whole.width>2048 ||
        !isfinite(ordinary.x) || !isfinite(ordinary.y) || !isfinite(ordinary.width) ||
        !isfinite(ordinary.height) || ordinary.height<40 || fabs(ordinary.width-whole.width)>1.01 ||
        fabs(ordinary.x-whole.x)>1.01) return false;
    double gap=(whole.height-ordinary.height*3)*.5;
    if (gap<-.75 || gap>ordinary.height*.65 ||
        fabs(ordinary.y-(whole.y+row*(ordinary.height+gap)))>1.51) return false;
    return true;
}
static inline CCRect CCPJoinRow(CCRect whole,CCRect ordinary,int row,double scale) {
    if (!CCPCanJoinRow(whole,ordinary,row,scale)) return ordinary;
    CCRect local=CCPStackFrame(whole.width,whole.height,row,scale);
    local.x+=whole.x; local.y+=whole.y;
    return local;
}
static inline unsigned CCPGroupCornerBits(int row) { return row==0?3u:row==1?0u:row==2?12u:15u; }
