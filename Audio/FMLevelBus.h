#ifndef FLEXMUSIC_LEVEL_BUS_H
#define FLEXMUSIC_LEVEL_BUS_H
#include "FMLegacyDSP.h"
#include <notify.h>
#include <stdio.h>
#include <time.h>

typedef struct {
    int word[FMMixerWords], meta, demand, capacity;
    bool valid;
    uint64_t nextDemandRepair;
} FMLevelBus;

static inline uint64_t FMNowMS(void) {
    return (clock_gettime_nsec_np(CLOCK_UPTIME_RAW) + 500000) / 1000000;
}

static inline void FMCloseBus(FMLevelBus *b) {
    for (int i = 0; i < b->capacity; ++i) {
        if (b->word[i] >= 0) notify_cancel(b->word[i]);
        b->word[i] = -1;
    }
    if (b->meta >= 0) notify_cancel(b->meta);
    if (b->demand >= 0) notify_cancel(b->demand);
    b->meta = b->demand = -1;
    b->valid = false;
}

static inline const char *FMMetaName(bool mixer) {
    return mixer ? "com.saoqiang.controllcenter.album.mixer.profilemeta.v1" : "com.saoqiang.controllcenter.album.mrui.profilemeta.v2";
}

static inline const char *FMDemandName(bool mixer) {
    return mixer ? "com.saoqiang.controllcenter.album.mixer.demand.cc.v1" : "com.saoqiang.controllcenter.album.mrui.demand.cc.v1";
}

// An independent wakeup can restore the idle producer even if its primary
// dispatch registration stopped delivering. It conveys no audio or state.
static inline const char *CCPMWakeName(bool mixer) {
    return mixer ? "com.saoqiang.controllcenter.album.mixer.wake.v76" :
                   "com.saoqiang.controllcenter.album.mrui.wake.v76";
}
static inline bool CCPMWakeDue(uint64_t now,uint64_t opened,uint64_t packet,uint64_t *last) {
    uint64_t since=packet>opened?packet:opened;
    if(!opened || now<since || now-since<300 || (*last && now>=*last && now-*last<1600))return false;
    *last=now;
    return true;
}
static inline bool FMOpenBus(FMLevelBus *b, bool mixer) {
    b->nextDemandRepair=0;
    b->capacity = mixer ? FMMixerWords : FMWordCount;
    const char *meta = FMMetaName(mixer);
    const char *demand = FMDemandName(mixer);
    b->meta = b->demand = -1;
    b->valid = false;
    for (int i = 0; i < b->capacity; ++i) b->word[i] = -1;
    for (int i = 0; i < b->capacity; ++i) {
        char key[64];
        snprintf(key, sizeof(key), mixer ? "com.saoqiang.controllcenter.album.mixer.profile%d.v1"
                                         : "com.saoqiang.controllcenter.album.mrui.profile%d.v2", i);
        if (notify_register_check(key, &b->word[i]) != NOTIFY_STATUS_OK) goto fail;
    }
    if (notify_register_check(meta, &b->meta) != NOTIFY_STATUS_OK ||
        notify_register_check(demand, &b->demand) != NOTIFY_STATUS_OK) goto fail;
    b->valid = true;
    return true;
fail:
    FMCloseBus(b);
    return false;
}

// During a layout transition, two views may ask for different widths in
// each display tick. Keep the larger profile briefly instead of continuously
// resetting the mixer peaks. Shrink once only the smaller view remains.
static inline size_t FMStableWidth(size_t previous, size_t desired, uint64_t last, uint64_t now) {
    return desired < previous && now >= last && now - last < 150 ? previous : desired;
}

static inline uint64_t FMDemandValue(uint64_t now, int width) {
    if (!now || now > FMSequenceMask) return 0;
    if (width < 0 || width > FMMaxBars) width = 0;
    return now | ((uint64_t)width << 56);
}

// Only the mixer carries a bar count (0 ... 96). The spare high bit of
// that byte is a pacing hint. The profile, timestamps and silence stay intact.
#define CCPMPaceBit (UINT64_C(1)<<63)
static inline uint64_t CCPMDemand(uint64_t now,int width,bool paced) {
    uint64_t d=FMDemandValue(now,width);
    return d && paced ? d|CCPMPaceBit:d;
}
// Only the owner queue may replace its tokens. Register first so a failed
// attempt cannot destroy a still-usable channel or its existing demand.
typedef struct { unsigned errors,backoff; uint64_t due; } CCPMWriterHealth;
static inline bool CCPMRetryWriter(FMLevelBus *bus,bool mixer,CCPMWriterHealth *health,
                                    uint64_t now,bool success) {
    if (success) {
        *health=(CCPMWriterHealth){0};
        return false;
    }
    if (health->errors<3) health->errors++;
    if (health->errors<3 || now<health->due) return false;
    health->due=now+(1000ull<<health->backoff);
    if (health->backoff<4) health->backoff++;
    FMLevelBus replacement={0};
    if (!FMOpenBus(&replacement,mixer)) return false;
    if (bus->valid) FMCloseBus(bus);
    *bus=replacement;
    return true;
}
static inline bool CCPMDecodeDemand(uint64_t demand,uint64_t now,int *width,bool *paced) {
    if (paced) *paced=false;
    if (width) {
        if (paced) *paced=(demand&CCPMPaceBit)!=0;
        *width = (int)((demand >> 56)&127);
        if (*width > FMMaxBars) *width = 0;
        demand &= FMSequenceMask;
    }
    return demand > 0 && demand <= now && now - demand <= 1600;
}

static inline bool FMRequestedWithPace(const FMLevelBus *b, uint64_t now, int *width,bool *paced) {
    if (paced) *paced=false;
    uint64_t demand = 0;
    if (!b->valid || notify_get_state(b->demand, &demand) != NOTIFY_STATUS_OK) return false;
    return CCPMDecodeDemand(demand,now,width,paced);
}
// A valid zero value is a real stop. Only an actual read error needs repair.
// A single replacement token suffices here, independent of the frame writer.
static inline bool CCPMProducerRequest(FMLevelBus *bus,bool mixer,uint64_t now,int *width,bool *paced) {
    uint64_t d=0;
    if (!bus->valid) return false;
    if (notify_get_state(bus->demand,&d)!=NOTIFY_STATUS_OK) {
        if (now<bus->nextDemandRepair) return false;
        bus->nextDemandRepair=now+1000;
        int token=-1;
        if (notify_register_check(FMDemandName(mixer),&token)!=NOTIFY_STATUS_OK) return false;
        if (notify_get_state(token,&d)!=NOTIFY_STATUS_OK) { notify_cancel(token);return false; }
        notify_cancel(bus->demand);
        bus->demand=token;
    }
    return CCPMDecodeDemand(d,now,width,paced);
}
static inline bool FMRequested(const FMLevelBus *b, uint64_t now, int *width) {
    return FMRequestedWithPace(b,now,width,NULL);
}

// Use the lower 55 bits for monotonic acquisition time in milliseconds.
// The flag distinguishes this from a legacy counter. Both producers throttle
// frames by at least 15 ms, so this remains unique within each stream.
#define FMClockFlag (UINT64_C(1) << 55)
static inline uint64_t FMFrameID(uint64_t ms) {
    return FMClockFlag | (ms & (FMClockFlag - 1));
}

static inline uint64_t FMFrameTime(uint64_t metadata, uint64_t opened, uint64_t now) {
    if (!(metadata & FMClockFlag)) return now; // Counter-only producer.
    uint64_t stamp = metadata & (FMClockFlag - 1);
    return stamp >= opened && stamp <= now ? stamp : 0;
}

static inline bool FMRetryDue(uint64_t now, uint64_t updated, uint64_t retry, bool fallback) {
    // When posts are unavailable, keep up with a live stream via display ticks.
    // With no stream, back off to at most ten probes per second.
    if (updated && now >= updated && now - updated <= 100) return fallback;
    return !retry || now - retry >= 100;
}

// Immutable for the display consumer until a complete frame is available.
// session distinguishes playback before/after close, including a rapid reopen.
typedef struct {
    FMLegacyFrame frame; // Enough space for both wire formats.
    uint64_t session, received;
    bool fallback;
} FMFrameSnapshot;

static inline bool FMFrameUsable(uint64_t session, const FMFrameSnapshot *snapshot, uint64_t now) {
    return session && session == snapshot->session && snapshot->received &&
           now >= snapshot->received && now - snapshot->received <= 800;
}

static inline int FMUsedWords(const FMLevelBus *b, uint64_t metadata) {
    if (b->capacity == FMWordCount) return FMWordCount;
    int width = (int)(metadata >> 56);
    return width <= FMMaxBars ? (FMRingCount + width + 7) / 8 : 0;
}

// A 48-bar packet occupies exactly words 0...14. Word 15 is optional:
// a 48-bit acquisition stamp and a 16-bit RMS level. It is never required
// for commit. A legacy writer, a lost write, or concurrent publication can
// only drop this scalar. The ordinary frame remains readable by build 64.
enum { CCPMBarCount=48,CCPMRMSWord=(FMRingCount+CCPMBarCount)/8 };
_Static_assert((int)CCPMRMSWord<(int)FMMixerWords,"RMS must fit the existing mixer bus");
#define CCPMStampMask UINT64_C(0xffffffffffff)
static inline uint64_t CCPMEncodeRMS(const float *samples,size_t count,uint64_t metadata) {
    if (!samples || !count || (metadata>>56)!=CCPMBarCount) return 0;
    size_t n=count<800?count:800;
    double sum=0;
    for(size_t i=count-n;i<count;i++){
        float x=samples[i];
        if (isfinite(x))sum+=(double)x*x;
    }
    uint64_t q=(uint64_t)(fmin(1.,sqrt(sum/n))*65535.+.5);
    return ((metadata & CCPMStampMask)<<16) | q;
}
static inline double CCPMDecodeRMS(uint64_t word,uint64_t metadata){
    if ((metadata>>56)!=CCPMBarCount || !(metadata & FMClockFlag) ||
        !(word>>16) || (word>>16)!=(metadata&CCPMStampMask)) return -1;
    return (word&65535)/65535.;
}

static inline bool FMPublish(const FMLevelBus *b, const uint64_t *words, uint64_t metadata) {
    int used = FMUsedWords(b, metadata);
    if (!b->valid || !used || !(metadata & FMSequenceMask)) return false;
    // Zero sequence invalidates a partially published frame until metadata is committed.
    if (notify_set_state(b->meta, 0) != NOTIFY_STATUS_OK) return false;
    for (int i = 0; i < used; ++i)
        if (notify_set_state(b->word[i], words[i]) != NOTIFY_STATUS_OK) return false;
    if (notify_set_state(b->meta, metadata) != NOTIFY_STATUS_OK) return false;
#if defined(__APPLE__) && defined(__OBJC__)
    // A wakeup hint only; a reader still verifies the committed sequence.
    notify_post(FMMetaName(b->capacity == FMMixerWords));
#endif
    return true;
}

static inline bool FMReadNew(const FMLevelBus *b, uint64_t lastSeq, uint64_t *words, uint64_t *metadata) {
    uint64_t check = 0;
    if (!b->valid || notify_get_state(b->meta, metadata) != NOTIFY_STATUS_OK) return false;
    uint64_t seq = *metadata & FMSequenceMask;
    int used = FMUsedWords(b, *metadata);
    if (!seq || seq == lastSeq || !used) return false;
    for (int i = 0; i < used; ++i)
        if (notify_get_state(b->word[i], &words[i]) != NOTIFY_STATUS_OK) return false;
    return notify_get_state(b->meta, &check) == NOTIFY_STATUS_OK && check == *metadata;
}
#endif
