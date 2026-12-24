#pragma once
// Linux-only stand-in for the four Darwin Notify calls used by FMLevelBus.h.
// Never included in an iOS build. The test resets these arrays per session.
#include <stdint.h>
#include <string.h>
#define NOTIFY_STATUS_OK 0
#define CLOCK_UPTIME_RAW 88
static uint64_t testTime, sharedState[32];
static int registered, cancelled, failAfter, failWrite, failRead, replaceOnRead, changingMeta;
static uint64_t clock_gettime_nsec_np(int ident) { return ident==CLOCK_UPTIME_RAW ? testTime : 0; }
static int notify_register_check(const char *name, int *token) {
    if (registered==failAfter || registered>=32 || strncmp(name,"com.saoqiang.controllcenter.album.",sizeof("com.saoqiang.controllcenter.album.")-1)) return 1;
    *token=registered++;
    return 0;
}
static int notify_cancel(int token) {
    if (token<0 || token>=registered) return 1;
    cancelled++;
    return 0;
}
static int notify_get_state(int token,uint64_t *value) {
    if (token<0 || token>=registered || token==failRead) return 1;
    *value=sharedState[token];
    if (token==replaceOnRead) sharedState[changingMeta]++;
    return 0;
}
static int notify_set_state(int token,uint64_t value) {
    if (token<0 || token>=registered || token==failWrite) return 1;
    sharedState[token]=value;
    return 0;
}
