#pragma once
#include <math.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdatomic.h>
#include <stdint.h>
#include <string.h>

// Only complete, short NV12 loops qualify. Reserve the full expected cost
// before copying frame zero so simultaneous readers cannot overcommit.
enum { CCVLoopMax119=40, CCVLoopOverhead119=4096 };
typedef struct {
    size_t width,height,pixelsPerFrame,bytes;
    unsigned frames;
    double duration;
} CCVLoopPlan119;

static inline size_t CCVLoopLimit119(bool spacious) {
    return (spacious?12u:6u)<<20;
}
static inline CCVLoopPlan119 CCVLoopEstimate119(double width,double height,double rate,
                                              double duration,bool spacious) {
    CCVLoopPlan119 none={0};
    if (!(width>=2 && width<=512 && height>=2 && height<=512 && width*height<=512*256 &&
          width==floor(width) && height==floor(height) && rate>=1 && rate<=20.0001 &&
          duration>0 && duration<=2)) return none;
    size_t w=(size_t)width,h=(size_t)height;
    if ((w|h)&1) return none;
    double samples=duration*rate;
    if (samples<.99 || samples>CCVLoopMax119+.01) return none;
    unsigned frames=(unsigned)round(samples);
    // Allow for row alignment and a 16 KiB page boundary per IOSurface.
    size_t stride=(w+63u)&~(size_t)63u;
    size_t pixels=(stride*(h+h/2)+16383u)&~(size_t)16383u;
    size_t bytes=frames*(pixels+CCVLoopOverhead119);
    if (bytes>((spacious?8u:4u)<<20)) return none;
    return (CCVLoopPlan119){w,h,pixels,bytes,frames,duration};
}
static inline bool CCVLoopReserve119(atomic_size_t *used,size_t bytes,size_t limit) {
    if (!bytes || bytes>limit) return false;
    size_t n=atomic_load_explicit(used,memory_order_relaxed);
    while (n<=limit-bytes) {
        if (atomic_compare_exchange_weak_explicit(used,&n,n+bytes,
                memory_order_relaxed,memory_order_relaxed)) return true;
    }
    return false;
}
static inline void CCVLoopRelease119(atomic_size_t *used,size_t bytes) {
    atomic_fetch_sub_explicit(used,bytes,memory_order_relaxed);
}
static inline bool CCVLoopInOrder119(CCVLoopPlan119 plan,unsigned count,double end,
                                    double pts,double duration) {
    return count<plan.frames && duration>0 && pts>=0 &&
        (count?fabs(pts-end)<=.002:pts==0) && pts+duration<=plan.duration+.002;
}
static inline bool CCVLoopComplete119(CCVLoopPlan119 plan,unsigned count,double end) {
    return count && count==plan.frames && fabs(end-plan.duration)<=.002;
}
// Y and interleaved CbCr both have width active bytes per NV12 row.
// The reader and display allocations need not use the same row stride.
static inline bool CCVLoopCopyPlane119(uint8_t *dst,size_t pitch,const uint8_t *src,
                                      size_t stride,size_t width,size_t rows) {
    if (!dst || !src || !width || !rows || width>pitch || width>stride ||
        pitch>SIZE_MAX/rows || stride>SIZE_MAX/rows) return false;
    if (pitch==width && stride==width) memcpy(dst,src,width*rows);
    else for (size_t i=0;i<rows;i++) memcpy(dst+i*pitch,src+i*stride,width);
    return true;
}
