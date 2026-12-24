#pragma once
#include <stdint.h>
#include <stdbool.h>
// Only a small, non-persistent status code is shared with the settings page.
// No module identifiers, recording state, or activity history are published.
typedef enum {
    CCPUnknown=0, CCPPanelMissing=1, CCPPanelReady=2, CCPGridOnly=3,
    CCPRowOneMissing=4, CCPRowTwoMissing=5, CCPRowThreeMissing=6, CCPAllMissing=7,
    CCPRowOneLarge=8, CCPRowTwoLarge=9, CCPRowThreeLarge=10
} CCPStackHealth;
static inline CCPStackHealth CCPStackResult(bool mounted,bool separate,unsigned available) {
    if (!mounted) return CCPPanelMissing;
    available&=7u;
    if (!available) return CCPAllMissing;
    if (available!=7u) {
        for (int i=0;i<3;i++) if (!(available&(1u<<i))) return (CCPStackHealth)(CCPRowOneMissing+i);
    }
    return separate?CCPGridOnly:CCPPanelReady;
}
#ifdef __OBJC__
#import <notify.h>
#define CCPHealthChannel "com.saoqiang.controllcenter.stack-health.v17"
static inline int CCPHealthToken(void) {
    static dispatch_once_t once;
    static int token=-1;
    dispatch_once(&once,^{
        if (notify_register_check(CCPHealthChannel,&token)!=NOTIFY_STATUS_OK) token=-1;
    });
    return token;
}
static inline CCPStackHealth CCPReadHealth(void) {
    int token=CCPHealthToken();
    uint64_t status=0;
    return token>=0 && notify_get_state(token,&status)==NOTIFY_STATUS_OK &&
        status<=CCPRowThreeLarge?(CCPStackHealth)status:CCPUnknown;
}
static inline void CCPReportHealth(CCPStackHealth status) {
    int token=CCPHealthToken();
    if (token>=0 && CCPReadHealth()!=status && notify_set_state(token,status)==NOTIFY_STATUS_OK)
        notify_post(CCPHealthChannel);
}
#endif
