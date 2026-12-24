#pragma once
#include <stdbool.h>
#include <stdint.h>
#include <math.h>

// This one transient value describes the latest pull. No file name or history.
typedef enum {
    CCPanelUnknown, CCPanelPreparing, CCPanelPoster, CCPanelStatic, CCPanelHot,
    CCPanelReduced, CCPanelMovie, CCPanelFailed, CCPanelFile, CCPanelHost, CCPanelMissingMovie
} CCPanelState;
typedef struct {
    CCPanelState state;
    unsigned ms;
    bool removed;
} CCPanelStatus;
static inline uint64_t CCPanelEncode(CCPanelStatus v) {
    return (uint64_t)v.state | ((uint64_t)v.removed<<8) |
           ((uint64_t)(v.ms>60000?60000:v.ms)<<9);
}
static inline CCPanelStatus CCPanelDecode(uint64_t n) {
    if ((n&255)>CCPanelMissingMovie || (n>>9)>60000) return (CCPanelStatus){0};
    return (CCPanelStatus){(CCPanelState)(n&255),(unsigned)(n>>9),!!(n&256)};
}
static inline unsigned CCPanelMilliseconds(double seconds) {
    if (!isfinite(seconds) || seconds<=0) return 0;
    return (unsigned)lround(fmin(60.,seconds)*1000.);
}
static inline CCPanelState CCPanelCondition(bool ready,bool image,bool movie,bool expected,
        bool failed,bool reduced,bool hot,bool submitted) {
    if (!ready) return CCPanelPreparing;
    if (!image) return CCPanelFile;
    if (!movie) return expected?CCPanelMissingMovie:CCPanelStatic;
    if (failed) return CCPanelFailed;
    if (reduced) return CCPanelReduced;
    if (hot) return CCPanelHot;
    return submitted?CCPanelMovie:CCPanelPoster;
}
#ifdef __OBJC__
#import <notify.h>
static inline int CCPanelToken(void) {
    static dispatch_once_t once;static int t=-1;
    dispatch_once(&once,^{
        if (notify_register_check("com.saoqiang.controllcenter.panel-health.v30",&t)!=NOTIFY_STATUS_OK) t=-1;
    });
    return t;
}
static inline CCPanelStatus CCPanelRead(void) {
    int t=CCPanelToken();
    uint64_t v=0;
    if (t<0 || notify_get_state(t,&v)!=NOTIFY_STATUS_OK) return (CCPanelStatus){0};
    return CCPanelDecode(v);
}
static inline void CCPanelWrite(CCPanelStatus status) {
    int t=CCPanelToken();
    if (t>=0) (void)notify_set_state(t,CCPanelEncode(status));
}
#endif
