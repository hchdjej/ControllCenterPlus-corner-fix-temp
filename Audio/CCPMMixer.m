// Playback spectrum on iOS 15/16 only. The shared state consists exclusively
// of 72 ring levels, up to 96 bars and a sequence number. No raw audio
// socket, sample history, microphone session or disk writes are used here.
// One ephemeral local mono window is consumed by the existing serial timer.
#import <Foundation/Foundation.h>
#import <AudioToolbox/AudioToolbox.h>
extern void MSHookFunction(void *, void *, void **);
#import <stdatomic.h>
#import "FMLegacyDSP.h"
#import "FMLevelBus.h"
#import "FMEnergy.h"
#import "FMSignalReport.h"
#import "FMMixerDelivery.h"
#import "CCPMPCM.h"
#import "CCPMDemandRetry119.h"

typedef OSStatus (*FMRenderFunction)(AudioUnit, AudioUnitRenderActionFlags *,
                                     const AudioTimeStamp *, UInt32, UInt32, AudioBufferList *);
static FMRenderFunction originalRender;
static FMLegacyDSP dsp;
static FMLevelBus bus;
static atomic_bool requested, savePower;
static dispatch_source_t publishTimer;
static bool demandEvents;
// Never block the mixing thread. Both writer and consumer may drop a frame.
static atomic_flag busy = ATOMIC_FLAG_INIT;
static atomic_flag mailbox = ATOMIC_FLAG_INIT;
static uint64_t committedMS;
static FMLegacyFrame latest;
static atomic_int barCount;
static uint64_t lastMS, lastSignalMS, lastQuietMS;
static CCPMPace80 signalClock; // protected by busy
static bool lastWindowPaced; // protected by the same non-blocking busy flag as lastMS
static atomic_uint session;
static unsigned observedSession;
typedef struct {
    float samples[FMFFTSize];
    size_t count;
    uint64_t time;
    unsigned session;
    bool quiet;
} CCPMSlot;
static CCPMSlot slot;
static void CCPMEmptySlot(void) { memset(&slot,0,sizeof(slot)); }

// The render thread owns this fixed-size cache under the non-blocking flag.
// Cache both supported and rejected units. Never retain or query an AudioUnit
// outside its own render callback, where its lifetime would be uncertain.
typedef struct {
    AudioUnit unit;
    UInt32 bus;
    FMMixerLayout layout;
    uint64_t checked;
    unsigned stage;
    enum CCPMEncoding encoding;
} FMFormatEntry;

static UInt32 CCPMMixerType(AudioUnit unit) {
    AudioComponent c=AudioComponentInstanceGetComponent(unit);
    AudioComponentDescription d={0};
    if (!c || AudioComponentGetDescription(c,&d)!=noErr || d.componentType!=kAudioUnitType_Mixer)
        return 0;
    switch(d.componentSubType) {
        case kAudioUnitSubType_MultiChannelMixer:
        case kAudioUnitSubType_MatrixMixer:
        case kAudioUnitSubType_SpatialMixer: return d.componentSubType;
        default: return 0;
    }
}

static void CCPMReadFormat(FMFormatEntry *entry, AudioUnit unit, UInt32 outputBus,
                           uint64_t now, UInt32 type) {
    *entry = (FMFormatEntry){unit, outputBus, {0}, now, FMMixerOutput, CCPMFloat};
    if (!type) return;
    entry->stage = FMMixerMatched;
    AudioStreamBasicDescription format = {0};
    UInt32 length = sizeof(format);
    if (AudioUnitGetProperty(unit, kAudioUnitProperty_StreamFormat, kAudioUnitScope_Output,
                             outputBus, &format, &length) != noErr) {
        if (type!=kAudioUnitSubType_MultiChannelMixer) return;
        // Retry the format soon. In between use
        // strictly sized windows, as in the 1.1.6 mixer path.
        entry->layout = (FMMixerLayout){UINT32_MAX,0};
        return;
    }
    if (length != sizeof(format)) return;
    const UInt32 flags=format.mFormatFlags, channels=format.mChannelsPerFrame;
    bool planar=(flags & kAudioFormatFlagIsNonInterleaved)!=0;
    if (format.mFormatID!=kAudioFormatLinearPCM || !channels || channels>8 ||
        (flags & kAudioFormatFlagIsBigEndian) || !isfinite(format.mSampleRate) ||
        format.mSampleRate<0) return;
    if ((flags & kAudioFormatFlagIsFloat) && !(flags & kAudioFormatFlagIsSignedInteger)
            && format.mBitsPerChannel==32) {
        entry->layout=FMPCMLayout(channels,planar,format.mBytesPerFrame,
                                   format.mFramesPerPacket,format.mBytesPerPacket);
    } else if ((flags & kAudioFormatFlagIsSignedInteger) && !(flags & kAudioFormatFlagIsFloat)
               && (flags & kAudioFormatFlagIsPacked)) {
        UInt32 bits=format.mBitsPerChannel, frac=(flags & kLinearPCMFormatFlagsSampleFractionMask)
                                                 >> kLinearPCMFormatFlagsSampleFractionShift;
        if (!((bits==16 && frac==0) || (bits==32 && (frac==0 || frac==24)))) return;
        UInt32 stride=(planar?1:channels)*(bits/8);
        if (format.mBytesPerFrame!=stride ||
            (format.mBytesPerPacket && (uint64_t)(format.mFramesPerPacket?:1)*stride!=format.mBytesPerPacket))
            return;
        entry->encoding=bits==16?CCPMSigned16:(frac?CCPMFixed824:CCPMSigned32);
        entry->layout=(FMMixerLayout){planar?channels:1,planar?1:channels};
    }
    if (entry->layout.buffers) entry->stage = FMMixerFormat;
}

// A post-render callback can be entered with internal audio locks held.
// Use init and format change callbacks on this path. Store value types,
// never buffer pointers. The audio thread skips a contended lookup.
// The system can create short-lived mixers while a different unit still
// renders through the same PostRender observer. A round-robin write used to
// erase that observer's format permanently. Prefer unused slots, then older
// readers. A hit remains protected during bursts of init-only registrations.
// All arrays below are owned by the same nonblocking guard. No allocation,
// clock read, format query or wait inside the post-render lookup.
static FMFormatEntry registeredFormats[64];
static atomic_flag formatBusy=ATOMIC_FLAG_INIT;
static bool CCPMCacheFormat(FMFormatEntry *value,bool write) {
    static unsigned cursor;
    static uint64_t lastUsed[64];
    if (atomic_flag_test_and_set_explicit(&formatBusy,memory_order_acquire)) return false;
    unsigned i=0;
    while(i<64 && registeredFormats[i].unit!=value->unit) ++i;
    if (write) {
        if (i==64) {
            unsigned victim=cursor;
            for(unsigned step=0;step<64;step++) {
                unsigned k=(cursor+step)&63u;
                if (!registeredFormats[k].unit) { victim=k;break; }
                if (lastUsed[k]<lastUsed[victim]) victim=k;
            }
            i=victim;cursor=(i+1)&63u;
            // Age admissions below the past second of actual reads. Older
            // retired readers will be reclaimed before new admissions.
            lastUsed[i]=value->checked>1000?value->checked-1000:0;
        }
        registeredFormats[i]=*value;
    } else if (i<64) {
        lastUsed[i]=value->checked;
        *value=registeredFormats[i];
    }
    atomic_flag_clear_explicit(&formatBusy,memory_order_release);
    return i<64;
}

static FMMixerLayout FMOutputLayout(AudioUnit unit, UInt32 outputBus, uint64_t now,
                                    enum CCPMEncoding *encoding, bool post) {
    if (post) {
        FMFormatEntry copy={.unit=unit,.checked=now};
        if (outputBus || !CCPMCacheFormat(&copy,false)) return (FMMixerLayout){0};
        FMAdvance(copy.stage);
        *encoding=copy.encoding;
        return copy.layout;
    }
    static FMFormatEntry entries[16];
    static unsigned nextSlot;
    FMFormatEntry *entry = NULL;
    for (unsigned i = 0; i < 16; ++i) {
        if (entries[i].unit == unit && entries[i].bus == outputBus) {
            entry = &entries[i];
            break;
        }
    }
    if (!entry || now - entry->checked >= (entry->stage == FMMixerMatched ? 80 : 500)) {
        if (!entry) entry = &entries[(nextSlot++) % 16];
        CCPMReadFormat(entry,unit,outputBus,now,CCPMMixerType(unit));
    }
    *encoding=entry->encoding;
    FMAdvance(entry->stage);
    return entry->layout;
}

static FMMixerLayout CCPMFollowPacking(FMMixerLayout known,enum CCPMEncoding encoding,
                                       UInt32 frames,const AudioBufferList *list) {
    UInt32 count=list->mNumberBuffers;
    if (!known.buffers || known.buffers==UINT32_MAX || known.buffers==count ||
        !count || count>8 || frames<32) return known;
    unsigned channels=known.buffers*known.channelsPerBuffer;
    if (channels<2 || channels>8 || (count!=1 && count!=channels))return known;
    unsigned perPlane=channels/count;
    uint64_t bytes=(uint64_t)frames*perPlane*(encoding==CCPMSigned16 ? 2u:4u);
    for (unsigned i=0;i<count;i++) {
        const AudioBuffer plane=list->mBuffers[i];
        if (!plane.mData || plane.mNumberChannels!=perPlane || plane.mDataByteSize!=bytes)return known;
    }
    return (FMMixerLayout){count,perPlane};
}

static OSStatus CCPMObserve(OSStatus status,AudioUnit unit,AudioUnitRenderActionFlags *flags,
                             UInt32 outputBus,UInt32 frames,AudioBufferList *buffers,bool post) {
    if (!atomic_load_explicit(&requested, memory_order_relaxed)) return status;
    FMAdvance(FMMixerCallback);
    if (status != noErr || !unit || !frames || !buffers || !buffers->mNumberBuffers ||
        (flags && (*flags & (kAudioUnitRenderAction_OutputIsSilence | kAudioUnitRenderAction_PostRenderError)))) return status;
    FMAdvance(FMMixerOutput);
    if (atomic_flag_test_and_set_explicit(&busy, memory_order_acquire)) return status;
    uint64_t now = FMNowMS();
    bool limited = atomic_load_explicit(&savePower, memory_order_relaxed);
    unsigned current=atomic_load_explicit(&session,memory_order_acquire);
    if (observedSession!=current) {
        lastMS=lastSignalMS=lastQuietMS=0;
        signalClock=(CCPMPace80){0};
        lastWindowPaced=limited;
        observedSession=current;
    }
    // Settle the current interval at the old cadence on a 60 -> 30 switch.
    // Otherwise the first capture window may be rejected only 17 ms after
    // a normal tick and the next one may arrive a full 33 ms later.
    // The publisher keeps its regular capped timer. No extra wakeups.
    bool paceWindow=limited && lastWindowPaced;
    if (CCPMMixerDue80(&signalClock,now,paceWindow)) {
        enum CCPMEncoding encoding=CCPMFloat;
        FMMixerLayout layout=FMOutputLayout(unit,outputBus,now,&encoding,post);
        // A recording route can change interleaving while the unit remains
        // live. Accept only an exact permutation of its declared format.
        layout=CCPMFollowPacking(layout,encoding,frames,buffers);
        UInt32 total=buffers->mNumberBuffers;
        UInt32 planes=(layout.buffers==UINT32_MAX || layout.buffers==total) && total<=8 ? total:0;
        float scratch[FMFFTSize],best[FMFFTSize];
        double power=-1;
        size_t n=0;
        for (UInt32 j=0;j<planes;j++) {
            AudioBuffer plane=buffers->mBuffers[j];
            const float *data=plane.mData;
            size_t count=0;
            if (layout.buffers==UINT32_MAX) {
                if (!FMPlaneCount(layout,data,frames,total,plane.mNumberChannels,plane.mDataByteSize)) continue;
            } else if (plane.mNumberChannels!=layout.channelsPerBuffer) continue;
            if (encoding!=CCPMFloat || plane.mNumberChannels>1) {
                count=CCPMWindow(data,frames,plane.mDataByteSize,plane.mNumberChannels,encoding,scratch);
                data=scratch;
            } else {
                if (!data || (uintptr_t)data%_Alignof(float) || frames<32 ||
                    (uint64_t)frames*sizeof(float)>plane.mDataByteSize ||
                    plane.mDataByteSize%sizeof(float)) continue;
                count=frames>FMFFTSize?FMFFTSize:frames;
                data+=frames-count;
            }
            double value=CCPMPlanePower(data,count);
            if (value<=power) continue;
            power=value;n=count;
            if (value>0) memcpy(best,data,n*sizeof(float));
        }
        if (n && CCPMOfferWindow(now,lastMS,lastSignalMS,lastQuietMS,power,paceWindow && power<1.e-8) &&
            !atomic_flag_test_and_set_explicit(&mailbox,memory_order_acquire)) {
            if (atomic_load_explicit(&requested,memory_order_acquire) &&
                current==atomic_load_explicit(&session,memory_order_acquire) &&
                (power>0 || !slot.count || slot.quiet)) {
                if (slot.count>n || !power) CCPMEmptySlot();
                if (power>0) memcpy(slot.samples,best,n*sizeof(float));
                slot.count=n;slot.time=now;slot.session=current;slot.quiet=!power;
                lastMS=now;lastWindowPaced=limited;
                if (power>=1.e-8) {
                    lastSignalMS=now;
                    CCPMCommit80(&signalClock,now,limited);
                }
                if (!power) lastQuietMS=now;
            }
            atomic_flag_clear_explicit(&mailbox,memory_order_release);
        }
    }
    atomic_flag_clear_explicit(&busy, memory_order_release);
    return status;
}

static OSStatus FMRender(AudioUnit unit, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *time,
                         UInt32 outputBus, UInt32 frames, AudioBufferList *buffers) {
    OSStatus status = originalRender(unit, flags, time, outputBus, frames, buffers);
    return CCPMObserve(status,unit,flags,outputBus,frames,buffers,false);
}

// Some audio graphs call their render proc directly. Register for completed
// mixer output as well. Both paths share one throttle, FFT and mailbox.
// Never modify ioData, request inputs or propagate an observer failure.
static OSStatus CCPMPostRender(void *ref, AudioUnitRenderActionFlags *flags,
                                const AudioTimeStamp *time, UInt32 out, UInt32 n,AudioBufferList *data) {
    (void)time;
    if (flags && (*flags & kAudioUnitRenderAction_PostRender) &&
        !(*flags & (kAudioUnitRenderAction_PreRender | kAudioUnitRenderAction_PostRenderError)))
        CCPMObserve(noErr,(AudioUnit)(uintptr_t)ref,flags,out,n,data,true);
    return noErr;
}

// A route transition may renegotiate a still-initialized mixer's output.
// Read the new ASBD only in the format notification, never in PostRender.
// The owning unit is live for this synchronous callback. Never enqueue its pointer.
static void CCPMFormatChanged(void *ref,AudioUnit unit,AudioUnitPropertyID property,
                              AudioUnitScope scope,AudioUnitElement element) {
    if (!unit || (uintptr_t)ref!=(uintptr_t)unit || property!=kAudioUnitProperty_StreamFormat ||
        scope!=kAudioUnitScope_Output || element!=0) return;
    FMFormatEntry format;
    CCPMReadFormat(&format,unit,0,FMNowMS(),CCPMMixerType(unit));
    CCPMCacheFormat(&format,true);
}

static OSStatus (*originalInitialize)(AudioUnit);
static OSStatus CCPMInitialize(AudioUnit unit) {
    OSStatus status=originalInitialize(unit);
    UInt32 type=(status==noErr && unit)?CCPMMixerType(unit):0;
    if (type) {
        FMFormatEntry format;
        CCPMReadFormat(&format,unit,0,FMNowMS(),type);
        // The AU owns the registration for its lifetime. Re-initialization
        // replaces only our own proc/refcon pair, even on a reused pointer.
        void *ref=(void *)(uintptr_t)unit;
        AudioUnitRemoveRenderNotify(unit,CCPMPostRender,ref);
        AudioUnitRemovePropertyListenerWithUserData(unit,kAudioUnitProperty_StreamFormat,CCPMFormatChanged,ref);
        if (CCPMCacheFormat(&format,true)) {
            AudioUnitAddPropertyListener(unit,kAudioUnitProperty_StreamFormat,CCPMFormatChanged,ref);
            AudioUnitAddRenderNotify(unit,CCPMPostRender,ref);
        }
    }
    return status;
}

// Called only on the serial publisher queue. A fresh notification responds
// immediately to show/hide/resize. The active timer also expires lost closes.
static void FMUpdateDemand(bool event) {
    static uint64_t sent, lastPoll, sessionStart, lastAudible;
    static CCPMWriterHealth writer;
    if (!bus.valid && !FMOpenBus(&bus, true)) return;
    uint64_t now = FMNowMS();
    bool active = atomic_load_explicit(&requested, memory_order_relaxed);
    if (event || !active || now - lastPoll >= 200) {
        int width = 0;
        static bool wasPaced;
        bool paced=false;
        bool enabled = CCPMProducerRequest(&bus,true,now,&width,&paced);
        atomic_store_explicit(&barCount, width, memory_order_relaxed);
        lastPoll = now;
        if (enabled) {
            if (!active) FMStartMeter();
            if (!originalRender && !originalInitialize) FMAdvance(FMMixerNoHandler);
            FMAcknowledge(true, now);
            FMReportMeter(now);
        }
        bool previous = atomic_load_explicit(&savePower, memory_order_relaxed);
        bool limited = enabled && (paced || FMCheckAudioPower(now,active && !wasPaced,previous));
        wasPaced=enabled && paced;
        if (enabled != active || limited != previous) {
            bool enteringPaced=active && enabled && limited && !previous;
            if (enabled && !active) {
                sessionStart=now;
                atomic_fetch_add_explicit(&session,1,memory_order_acq_rel);
                sent=committedMS=lastAudible=0;
                latest=(FMLegacyFrame){0};
                memset(dsp.barPeak,0,sizeof(dsp.barPeak));
                memset(dsp.ringPeak,0,sizeof(dsp.ringPeak));
            }
            active = enabled;
            atomic_store_explicit(&savePower, limited, memory_order_relaxed);
            atomic_store_explicit(&requested, active, memory_order_release);
            if (!active && demandEvents) {
                dispatch_source_set_timer(publishTimer, DISPATCH_TIME_FOREVER, DISPATCH_TIME_FOREVER, 0);
            } else {
                uint64_t interval = active ? NSEC_PER_SEC / (limited ? 30 : 60) : 200 * NSEC_PER_MSEC;
                // One normal block of 1024 frames at 44.1 kHz takes 23.22 ms.
                // Give that block time to arrive without deferring the first
                // publication for an entire new 33 ms interval on the switch.
                uint64_t first=enteringPaced ? 24*NSEC_PER_MSEC : interval;
                dispatch_source_set_timer(publishTimer, dispatch_time(DISPATCH_TIME_NOW, first),
                                          interval, active ? NSEC_PER_MSEC : 20 * NSEC_PER_MSEC);
            }
        }
    }
    if (!active) {
        if (!atomic_flag_test_and_set_explicit(&mailbox,memory_order_acquire)) {
            CCPMEmptySlot();
            atomic_flag_clear_explicit(&mailbox,memory_order_release);
        } else if (demandEvents) {
            // One-shot cleanup after a concurrent copy. Never wait for the audio thread.
            dispatch_source_set_timer(publishTimer,dispatch_time(DISPATCH_TIME_NOW,NSEC_PER_MSEC),
                                      DISPATCH_TIME_FOREVER,0);
        }
        return;
    }
    if (event || atomic_flag_test_and_set_explicit(&mailbox,memory_order_acquire)) return;
    CCPMSlot window=slot;
    if (slot.count) CCPMEmptySlot();
    atomic_flag_clear_explicit(&mailbox,memory_order_release);
    if (window.count) now=FMNowMS();
    if (window.count && window.session==atomic_load_explicit(&session,memory_order_acquire) &&
        window.time>=sessionStart && window.time<=now && now-window.time<150) {
        if (!window.quiet && window.time-lastAudible>800) {
            memset(dsp.barPeak,0,sizeof(dsp.barPeak));
            memset(dsp.ringPeak,0,sizeof(dsp.ringPeak));
        }
        if (!window.quiet) lastAudible=window.time;
        int width=atomic_load_explicit(&barCount,memory_order_relaxed);
        if (FMLegacyAnalyze(&dsp,window.samples,window.count,width,FMFrameID(window.time),&latest)) {
            if (width==CCPMBarCount)
                latest.words[CCPMRMSWord]=CCPMEncodeRMS(window.samples,window.count,latest.metadata);
            committedMS=window.time;
            FMAdvance(FMMixerLevel);
        }
    }
    FMLegacyFrame snapshot=latest;
    uint64_t timestamp=committedMS;
    if (snapshot.metadata && sent != snapshot.metadata && timestamp >= sessionStart &&
        now >= timestamp && now - timestamp < 150) {
        if ((snapshot.metadata>>56)==CCPMBarCount)
            notify_set_state(bus.word[CCPMRMSWord],snapshot.words[CCPMRMSWord]);
        bool partial=false;
        bool delivered=CCPMDeliverChecked(&bus,&snapshot,&partial);
        // A ring-only fallback remains usable. Repair missing bar slots too.
        if (CCPMRetryWriter(&bus,true,&writer,now,delivered && !partial)) {
            lastPoll=0;
        }
        if (delivered) {
            sent = snapshot.metadata;
            FMAdvance(FMMixerWritten);
        } else FMAdvance(FMMixerWriteError);
    }
}

__attribute__((constructor)) static void FMStartPlaybackMeter(void) {
    @autoreleasepool {
        if (NSProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 17 ||
            ![NSProcessInfo.processInfo.processName isEqualToString:@"mediaserverd"]) return;
        FMOpenBus(&bus, true); // Retry transient registration failures on demand.
        FMLegacyPrepare(&dsp);
        dispatch_queue_t queue = dispatch_queue_create("com.saoqiang.controllcenter.album.wave", DISPATCH_QUEUE_SERIAL);
        publishTimer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, queue);
        if (!publishTimer) { FMCloseBus(&bus); return; }
        MSHookFunction((void *)AudioUnitRender, (void *)FMRender, (void **)&originalRender);
        MSHookFunction((void *)AudioUnitInitialize, (void *)CCPMInitialize, (void **)&originalInitialize);
        static int token;
        static CCPMDemandRetry119 retry;
        bool (^observe)(void)=^bool{
            if (!CCPMDemandAttempt119(&retry,FMNowMS(),
                    atomic_load_explicit(&requested,memory_order_relaxed))) return false;
            return notify_register_dispatch(FMDemandName(true), &token, queue,
                       ^(__unused int t){ FMUpdateDemand(true); })==NOTIFY_STATUS_OK;
        };
        dispatch_source_set_event_handler(publishTimer, ^{
            // Never reschedule a live 30/60 Hz producer. On idle recovery,
            // subscribe first and then re-read demand to cover the race.
            if (!demandEvents && bus.valid && observe()) {
                demandEvents=true;
                dispatch_source_set_timer(publishTimer,DISPATCH_TIME_FOREVER,DISPATCH_TIME_FOREVER,0);
            }
            FMUpdateDemand(false);
        });
        dispatch_resume(publishTimer);
        dispatch_async(queue, ^{
            static int wakeToken;
            notify_register_dispatch(CCPMWakeName(true), &wakeToken, queue, ^(__unused int t) {
                // The authoritative demand state is still checked. A stale
                // wakeup after closing must never enable measurement.
                FMUpdateDemand(true);
            });
            demandEvents=observe();
            // Fallback for a failed registration. Otherwise no idle polling.
            if (!demandEvents)
                dispatch_source_set_timer(publishTimer, DISPATCH_TIME_NOW, 200 * NSEC_PER_MSEC, 20 * NSEC_PER_MSEC);
            FMUpdateDemand(true);
        });
    }
}
