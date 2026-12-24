// Portable integration checks for the clock outside the original Objective-C runtime.
#include "../MusicPlus/CCPMSessionPolicy.h"
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include "../MusicPlus/CCPMSeek.h"
#include "../MusicPlus/CCPMTimebase.h"
#include "../MusicPlus/CCPMRefreshGate.h"

static unsigned long count;
#define CHECK(x) do { ++count; if (!(x)) {fprintf(stderr,"%s:%d: %s\n",__FILE__,__LINE__,#x);exit(1);} } while(0)
#define CLOSE(a,b) CHECK(fabs((a)-(b)) <= 1e-9)

static void checkGate(void) {
    CCPMRefreshGate gate = {0};
    CLOSE(CCPMScanDelay(&gate, 0), 0);
    uint64_t first = CCPMStartScan(&gate, 0, true);
    CLOSE(CCPMScanDelay(&gate, .01), .64);
    CHECK(CCPMReceiveReply(&gate, first, CCPMWaitForPlaying));
    CHECK(!CCPMReceiveReply(&gate, first, CCPMWaitForPlaying));
    CHECK(CCPMReceiveReply(&gate, first, CCPMWaitForInfo));
    CLOSE(CCPMScanDelay(&gate, .01), .11);
    CLOSE(CCPMScanDelay(&gate, .12), 0);
    uint64_t second = CCPMStartScan(&gate, .12, false);
    CHECK(!CCPMReceiveReply(&gate, first, CCPMWaitForInfo));
    CHECK(!CCPMReceiveReply(&gate, second, CCPMWaitForPlaying));
    CHECK(CCPMReceiveReply(&gate, second, CCPMWaitForInfo));
    CLOSE(CCPMScanDelay(&gate, .18), .06);
    // Absent response, replacement after timeout, then a late status callback.
    uint64_t lost = CCPMStartScan(&gate, 1, true);
    CHECK(CCPMReceiveReply(&gate, lost, CCPMWaitForInfo));
    CLOSE(CCPMScanDelay(&gate, 1.64), .01);
    CLOSE(CCPMScanDelay(&gate, 1.65), 0);
    uint64_t replacement = CCPMStartScan(&gate, 1.65, true);
    CHECK(!CCPMReceiveReply(&gate, lost, CCPMWaitForPlaying));
    CHECK(gate.waiting == (CCPMWaitForInfo | CCPMWaitForPlaying));
    CCPMCancelScan(&gate);
    CHECK(!CCPMReceiveReply(&gate, replacement, CCPMWaitForInfo));
    CHECK(!CCPMReceiveReply(&gate, replacement, CCPMWaitForPlaying));
    CLOSE(CCPMScanDelay(&gate, 1.651), 0);
    // Ten simulated minutes at 250 events/sec for each latency. Alternate
    // the order of the two replies. A slow player must not be starved by
    // faster notifications and a fast one must obey the 120 ms rate cap.
    const int delays[] = {4, 16, 60, 120, 148, 240, 420, 640};
    for (size_t i=0;i<sizeof(delays)/sizeof(delays[0]);i++) {
        gate = (CCPMRefreshGate){0};
        uint64_t serial = 0;
        int began = -1000, sent = 0, completed = 0;
        for (int t=0;t<600000;t+=4) {
            double now = t * .001;
            unsigned a = (sent % 2) ? CCPMWaitForInfo : CCPMWaitForPlaying;
            unsigned b = (sent % 2) ? CCPMWaitForPlaying : CCPMWaitForInfo;
            if (serial && t == began + 4) CHECK(CCPMReceiveReply(&gate, serial, a));
            if (serial && t == began + delays[i]) {
                CHECK(CCPMReceiveReply(&gate, serial, b));
                CHECK(gate.waiting == 0);
                CHECK(!CCPMReceiveReply(&gate, serial, b));
                ++completed;
            }
            double delay = CCPMScanDelay(&gate, now);
            CHECK(delay >= 0 && delay <= .650001);
            if (!delay) {
                CHECK(t - began >= 120);
                CHECK(completed == sent);
                ++sent;
                began = t;
                serial = CCPMStartScan(&gate, now, true);
            }
        }
        CHECK(sent >= 600000 / (delays[i] < 120 ? 124 : delays[i]+4));
        CHECK(sent <= 5000);
        CHECK(completed >= sent-1);
    }
}

static void checkTransport(void) {
    CCPMTimebase c = {.duration=180, .playing=true, .rate=1, .transitionProgressGuardUntil=11.8};
    double until = 0;
    CHECK(CCPMPlayingUpdate(&c,false,false,&until,10) == CCPMPlayDeferPause);
    CHECK(CCPMPlayingUpdate(&c,false,false,&until,11.8) == CCPMPlayChange);
    // A direct tap during expansion must pause immediately. A stale
    // reply cannot undo it, but a matching reply releases the lock.
    until = 10.95;
    CHECK(CCPMPlayingUpdate(&c,false,false,&until,10) == CCPMPlayChange);
    c.playing = false;
    CHECK(CCPMPlayingUpdate(&c,true,false,&until,10.05) == CCPMPlayUnchanged);
    CLOSE(until,10.95);
    CHECK(CCPMPlayingUpdate(&c,false,false,&until,10.15) == CCPMPlayUnchanged);
    CLOSE(until,0);
    CHECK(CCPMPlayingUpdate(&c,true,false,&until,10.16) == CCPMPlayChange);
    c.playing = true;
    until = 12.95;
    CHECK(CCPMPlayingUpdate(&c,false,true,&until,12.949) == CCPMPlayUnchanged);
    CHECK(CCPMPlayingUpdate(&c,false,true,&until,12.95) == CCPMPlayChange);
    CLOSE(until,0);
    c.playing = false;
    CCPMAnchor(&c,65,13);
    CCPMAcceptRemoteTime(&c,65.1999,13.1,false);
    CCPMAcceptRemoteTime(&c,64.8001,13.2,false);
    CLOSE(c.baseElapsed,65);
    CHECK(!c.pending);
    CCPMAcceptRemoteTime(&c,65.201,13.3,false);
    CLOSE(c.baseElapsed,65.201);
    CCPMAcceptRemoteTime(&c,55,13.4,false);
    CHECK(c.pending);
    CCPMAcceptRemoteTime(&c,55,13.58,false);
    CLOSE(c.baseElapsed,55);
    CCPMLocalSeek(&c,110,14);
    CCPMLocalSkip(&c,14.01);
    CHECK(c.baseElapsed==0 && c.seekHoldUntil==0 && !c.pending);
    CCPMAcceptRemoteTime(&c,2,14.74,false);
    CLOSE(c.baseElapsed,2);
}

static void checkScrub(void) {
    CCPMSeek s={.current=.2};
    CCPMSeekMove(&s,90,100);
    CHECK(s.dragging); CLOSE(CCPMSeekPosition(&s),.9);
    CHECK(!CCPMSeekFinish(&s,false));
    CHECK(!s.dragging); CLOSE(CCPMSeekPosition(&s),.2);
    CHECK(!CCPMSeekFinish(&s,true));
    CLOSE(CCPMSeekPosition(&s),.2);
    CCPMSeekMove(&s,95,100);
    CHECK(CCPMSeekFinish(&s,true)); CLOSE(CCPMSeekPosition(&s),.95);
    CHECK(!CCPMSeekFinish(&s,true));
    for (int i=0;i<10000;i++) {
        double saved=s.current;
        CCPMSeekMove(&s,i-5000,200);
        CHECK(s.dragging && s.current==saved);
        CHECK(CCPMSeekPosition(&s)>=0 && CCPMSeekPosition(&s)<=1);
        CHECK(CCPMSeekFinish(&s,i%2)==(i%2));
        CHECK(!s.dragging);
        if (i%2==0) CLOSE(CCPMSeekPosition(&s),saved);
        else CLOSE(CCPMSeekPosition(&s),CCPMProgressForTouch(i-5000,200));
    }
    CHECK(!CCPMSeekAvailable(true,true,true,220));
    CHECK(!CCPMSeekAvailable(false,true,false,220));
    CHECK(!CCPMSeekAvailable(true,true,false,NAN));
    CHECK(!CCPMSeekAvailable(true,true,false,0));
    CHECK(CCPMSeekAvailable(true,true,false,220));
    CHECK(CCPMTrackChanged(true,true,true,true));
    CHECK(!CCPMTrackChanged(false,true,true,false));
    CHECK(CCPMTrackChanged(false,true,false,true));
}
int main(void) {
    checkScrub();
    checkGate();
    checkTransport();
    CCPMTimebase c = {.duration=240, .playing=true, .rate=1};
    CCPMAcceptRemoteTime(&c,25,100,true);
    CLOSE(CCPMPredicted(&c,109.75),34.75);
    CCPMLocalSeek(&c,90,110);
    CCPMAcceptRemoteTime(&c,35,110.45,false);
    CLOSE(CCPMPredicted(&c,110.5),90.5);
    CHECK(!c.pending);
    CCPMAcceptRemoteTime(&c,89.9,110.8,false);
    CHECK(c.pending);
    CCPMAcceptRemoteTime(&c,91,111,false);
    CHECK(!c.pending);
    CCPMAcceptRemoteTime(&c,0,112,false);
    CHECK(c.pending);
    CCPMAcceptRemoteTime(&c,.18,112.18,false);
    CLOSE(CCPMPredicted(&c,113),1);
    c.transitionProgressGuardUntil=115;
    CCPMAcceptRemoteTime(&c,0,114,false);
    CHECK(!c.pending);
    CCPMAcceptRemoteTime(&c,156,116,false);
    CLOSE(CCPMPredicted(&c,116.5),156.5);
    CCPMAnchor(&c,160,120);
    c.playing=false;
    CLOSE(CCPMPredicted(&c,170),160);
    CCPMAcceptRemoteTime(&c,54,171,false);
    CCPMAcceptRemoteTime(&c,54,171.18,false);
    CLOSE(CCPMPredicted(&c,176),54);
    c.playing=true;
    c.rate=1.5;
    CLOSE(CCPMMetadataRate(&c,NAN,false),1.5);
    CLOSE(CCPMMetadataRate(&c,NAN,true),1.);
    CLOSE(CCPMMetadataRate(&c,0,false),0.);
    CLOSE(CCPMMetadataRate(&c,2,true),2.);
    CLOSE(CCPMMetadataRate(&c,INFINITY,false),1.5);
    CLOSE(CCPMMetadataRate(&c,300,true),1.);
    c.playing=false;
    CLOSE(CCPMMetadataRate(&c,NAN,false),0.);
    c.playing=true;
    CCPMAnchor(&c,222,180);
    CLOSE(CCPMPredicted(&c,183),226.5);
    CLOSE(CCPMPredicted(&c,200),240);
    CCPMLocalSeek(&c,NAN,202);
    CLOSE(c.baseElapsed,0);
    CCPMAcceptRemoteTime(&c,12,202.1,true);
    CLOSE(CCPMPredicted(&c,202.1),12);
    CHECK(!c.pending && c.seekHoldUntil==0);
    CLOSE(CCPMTimeSinceMetadata(798000000.,798000012.),12);
    CLOSE(CCPMTimeSinceMetadata(1776307200.,798000012.),12);
    CLOSE(CCPMTimeSinceMetadata(798000100.,798000012.),0);
    CLOSE(CCPMTimeSinceMetadata(797000000.,798000012.),0);
    const double widths[] = {-2,0,.5,1,41.5,95.25,135,200,317.75,768};
    for (size_t i=0;i<sizeof(widths)/sizeof(widths[0]);i++) {
        double w=widths[i];
        double last=0;
        for (int j=-50;j<=5000;j++) {
            double dx=j*.175;
            double t=CCPMProgressForTouch(dx,w);
            CHECK(isfinite(t) && t>=last && t<=1);
            double target=t*c.duration;
            CCPMLocalSeek(&c,target,j+500.);
            CLOSE(c.baseElapsed,target);
            CCPMAcceptRemoteTime(&c,target-3,j+500.15,false);
            CHECK(c.baseElapsed==target && !c.pending);
            last=t;
        }
        CHECK(last==1);
    }
    printf("PASS %lu checks: remote reply ordering, playback, seek, pause, clock, timestamps and slider invariants\n",count);
}
