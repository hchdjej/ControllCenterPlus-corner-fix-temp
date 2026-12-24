#pragma once
// Linux test adapter ONLY. Names cross the process boundary; tokens do not.
#include <assert.h>
#include <stdatomic.h>
#include <stdint.h>
#include <string.h>
#define NOTIFY_STATUS_OK 0
#define CLOCK_UPTIME_RAW 88
typedef struct { char keys[64][100]; _Atomic uint64_t values[64]; } Model;
static Model *model;
static int keys[160],nkeys,tokenID,badToken=-1;
static int failRead69=-1;
static uint64_t nowMS;
static uint64_t clock_gettime_nsec_np(int c){assert(c==88);return nowMS*1000000;}
static int notify_register_check(const char *s,int *t) {
    int k=0;
    while(k<nkeys && strcmp(s,model->keys[k]))k++;
    if (k==nkeys) {
        assert(k<64 && strlen(s)<sizeof(model->keys[k]));
        strcpy(model->keys[k],s);nkeys++;
    }
    assert(tokenID<160);*t=tokenID++;keys[*t]=k;return 0;
}
static int notify_cancel(int t){assert(t>=0 && t<tokenID);keys[t]=-1;return 0;}
static int notify_get_state(int t,uint64_t *v){
    if(t==failRead69)return 1;
    assert(t>=0 && t<tokenID && keys[t]>=0);
    *v=atomic_load(&model->values[keys[t]]);return 0;
}
static int notify_set_state(int t,uint64_t v){
    assert(t>=0 && t<tokenID && keys[t]>=0);
    if(t==badToken)return 1;
    atomic_store(&model->values[keys[t]],v);return 0;
}
