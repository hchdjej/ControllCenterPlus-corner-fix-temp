#pragma once
#include <math.h>
#include <stdbool.h>
// Host clock in seconds. At most one frame may be waiting on the main queue.
// Short stalls are absorbed by the next interval. Never replay a backlog.
typedef struct { double due,pts,period; bool valid; } CCPMFrameClock;
static inline double CCPMPlanFrame(CCPMFrameClock *clock,double now,double pts,double dt,bool loop) {
    if (!(dt>=1./60-.000001 && dt<=1.)) dt=1./30;
    if (!isfinite(pts) || pts<0) pts=0;
    double due=now;
    if (clock->valid) {
        double step=pts-clock->pts;
        if (loop || !(step>=1./60-.000001 && step<=1.)) step=clock->period;
        due=clock->due+step;
        if (due<now || due>now+1.012001) due=now;
    }
    *clock=(CCPMFrameClock){due,pts,dt,true};
    return due;
}
typedef struct { double blocked,since; unsigned flushes; } CCPMSinkState;
typedef enum { CCPMEnqueue, CCPMWait, CCPMFlush, CCPMReplace } CCPMSinkAction;
static inline CCPMSinkAction CCPMSinkPlan(CCPMSinkState *s,double now,bool fault,bool ready) {
    if (!fault && ready) {
        s->blocked=0;
        if (now-s->since>1.) s->flushes=0;
        return CCPMEnqueue;
    }
    if (!s->blocked) s->blocked=now;
    if ((!fault && now-s->blocked<.18) || (s->since && now-s->since<.20)) return CCPMWait;
    if (now-s->since>1.5) s->flushes=0;
    s->since=now; s->blocked=0;
    return ++s->flushes>2?CCPMReplace:CCPMFlush;
}
// Retry transient media services resets while visible with a bounded backoff.
static inline double CCPMRetryInterval(unsigned attempt) {
    return attempt==0?.35:attempt==1?1.:attempt==2?3.:attempt==3?8.:20.;
}

// Submit one frame slightly ahead of its host time. Never build a queue
// of future images when a panel is closed or the decoder falls behind.
static inline double CCPMSubmitAt93(double due,double period) {
    return due-fmin(.012,fmax(0.,period)*.7);
}

// Music Plus has one dedicated reader. Keep other Control Center tiles
// within their existing shared decoder limits. Never synthesize frames.
static inline int CCPMImportRate93(double rate,bool music,bool compact) {
    int limit=compact?20:music?60:30;
    if (!isfinite(rate) || rate<1) return limit<30?limit:30;
    return (int)fmin(limit,round(rate));
}
