#import "Cadence84.h"
#import "CCPMContinuity79.h"
#import "CCPMContinuity80.h"
#import "CCPMVisualHealth77.h"
#import "CCPMHealth78.h"
#import "CCPMMeter.h"
#import "AlbumSignal.h"
#import "CCPMLocalWave.h"
#import "CCPMMotion.h"
#import "CCPMContinuity75.h"
#import "../Audio/FMDisplayDSP.h"
#import "../Audio/FMLevelBus.h"
#import "../Audio/FMSignalReport.h"
#import <os/lock.h>

@implementation CCPMMeter {
    // All notify IPC is confined to this queue. No waiting on notifyd
    // or per-word reads from a display-link callback.
    dispatch_queue_t _reader;
    dispatch_source_t _retry;
    FMLevelBus _bus;
    int _hintToken, _frameToken, _ackToken, _reportToken, _stageToken, _captureToken;
    BOOL _readerCapture,_readerTried,_readerAvailable,_readerFlat;
    int _paintToken[4],_healthToken[2];
    CCPMHealth78 _health;
    uint64_t _readerSourceStamp;
    uint64_t _readerLocalStamp,_lastWake;
    FMSignalSummary _signal;
    BOOL _reportedBars,_repair;
    CCPMRecovery _recovery;
    CCPMWidthRequest _widthChange;
    uint64_t _readerSession, _readerSeq, _opened;
    os_unfair_lock _snapshotLock;
    FMFrameSnapshot _snapshot;

    // Main thread. _modern is immutable once the object is initialized.
    BOOL _active, _modern, _auxiliary, _canProbe, _paced;
    CCPMMeter *_alternate;
    CCPMLocalWave *_nativeWave;
    CCPMLocalProfile *_nativeFrame;
    BOOL _captured,_flat;
    CCPMVariation _variation;
    CCPMDelivery80 _delivery;
    uint64_t _mixerTail;
    CCPMDrawing _drawing;
    uint64_t _captureSince84;
    uint64_t _externalSince, _lastExternal, _localStamp, _localSince;
    uint64_t _started, _lastDirect, _healthySince;
    enum CCPMSource _chosen, _readerChoice;
    uint64_t _session, _lastSeq, _lastUpdate, _lastRequest, _lastRead;
    uint64_t _lastBars, _lastRetry, _lastRoute;
    BOOL _fallback;
    double _rms;
    float _raw[FMLevelCount], _beat;
    float _legacyRing[FMRingCount], _legacyBars[FMMaxBars];
    NSUInteger _requestedBars, _availableBars, _cachedBars;
    BOOL _cachedRing;
    float _barShape[FMMaxBars], _ringShape[FMRingCount];
}

+ (instancetype)shared {
    static CCPMMeter *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ instance = [[self alloc] init]; });
    return instance;
}

- (instancetype)init {
    if ((self = [super init])) {
        NSInteger major=NSProcessInfo.processInfo.operatingSystemVersion.majorVersion;
        _modern = major >= 17;
        _canProbe = major==16;
        _hintToken = _captureToken = _stageToken = _ackToken = _reportToken = _frameToken = _bus.meta = _bus.demand = -1;
        _healthToken[0]=_healthToken[1]=-1;
        for (unsigned i=0;i<4;i++) _paintToken[i]=-1;
        _snapshotLock = (os_unfair_lock)OS_UNFAIR_LOCK_INIT;
        _reader = dispatch_queue_create("com.saoqiang.controllcenter.album.spectrum", DISPATCH_QUEUE_SERIAL);
        _retry = dispatch_source_create(DISPATCH_SOURCE_TYPE_DATA_OR, 0, 0, _reader);
        if (_retry) {
            __weak typeof(self) weakSelf = self;
            dispatch_source_set_event_handler(_retry, ^{ [weakSelf readFrame:NO]; });
            dispatch_resume(_retry);
        }
    }
    return self;
}

// Reader queue only. A coalesced notification always fetches the newest frame.
- (void)readFrame:(BOOL)posted {
    if (!_readerSession || !_bus.valid) return;
    FMFrameSnapshot next = {0};
    if (!FMReadNew(&_bus, _readerSeq, next.frame.words, &next.frame.metadata)) return;
    if (!_modern && next.frame.metadata>>56==CCPMBarCount) {
        uint64_t word=0;
        if (notify_get_state(_bus.word[CCPMRMSWord],&word)==NOTIFY_STATUS_OK)
            next.frame.words[CCPMRMSWord]=word;
    }
    next.session = _readerSession;
    next.fallback = !posted;
    next.received = FMFrameTime(next.frame.metadata, _opened, FMNowMS());
    _readerSeq = next.frame.metadata & FMSequenceMask;
    if (!next.received) return;
    _recovery=(CCPMRecovery){0};
    uint64_t nonzero = 0;
    int used = FMUsedWords(&_bus, next.frame.metadata);
    for (int i = 0; i < used; ++i) nonzero |= next.frame.words[i];
    FMObserveSignal(&_signal, next.received, nonzero != 0,
                    _modern || (next.frame.metadata >> 56) != 0);
    os_unfair_lock_lock(&_snapshotLock);
    _snapshot = next;
    os_unfair_lock_unlock(&_snapshotLock);
}

// Only run on the serialized reader queue. No status reads on the display link.
- (void)publishSignalReport:(BOOL)failed {
    if (_auxiliary) return;
    uint64_t now = FMNowMS(), ack = 0;
    BOOL reply = !_signal.last && FMEnsureStatus(&_ackToken, FMAckName(!_modern)) &&
        notify_get_state(_ackToken, &ack) == NOTIFY_STATUS_OK && ack >= _signal.start &&
        FMWithin(now, ack, 1600);
    enum FMSignalState result = failed ? FMChannelError :
        FMSignalResult(&_signal, now, _reportedBars, reply);
    if (!_modern && result == FMNoFrames) {
        uint64_t stage = 0;
        if (FMEnsureStatus(&_stageToken, FMStageName) &&
            notify_get_state(_stageToken, &stage) == NOTIFY_STATUS_OK)
            result = FMStageResult(stage, now, _signal.start);
    }
    if (_readerChoice==CCPMWave || (_modern && _readerChoice==CCPMDirect)) {
        if (!FMWithin(now,_readerSourceStamp,300)) result=FMDropped;
        else result=_readerFlat?FMWaveformStatic:FMWaveformLive;
    }
    if (_readerChoice==CCPMDirect && !_modern && _readerFlat && FMWithin(now,_readerSourceStamp,120))
        result=FMWaveformStatic;
    if (_readerChoice==CCPMSilence && result==FMHealthy) result=FMSilent;
    if (_readerChoice==CCPMLocal && FMWithin(now,_readerLocalStamp,300)) result=FMLocalWaveLive;
    else if (_readerTried && (result==FMNoReply || result==FMDropped || result==FMNoFrames))
        result=_readerAvailable?FMLocalPending:FMUnavailable;
    uint64_t word=FMEncodeReport(now,result);
    FMWriteStatus(&_reportToken, FMReportName, word);
    if (_readerCapture && result!=FMReading) FMWriteStatus(&_captureToken,FMCaptureReportName,word);
}

- (void)sendDemand:(uint64_t)time {
    _lastRequest = time;
    uint64_t session = _active ? _session : 0;
    enum CCPMSource choice=_chosen;
    int width=(int)_requestedBars;
    BOOL pace=_paced && !_modern;
    BOOL capture=_captured, tried=(_nativeWave!=nil), available=_nativeWave.available;
    uint64_t localStamp=_localStamp;
    uint64_t sourceStamp=_lastExternal;
    BOOL flat=_flat;
    uint64_t paint=CCPMDrawWord(&_drawing);
    unsigned layout=_drawing.mode;
    uint64_t health=CCPMHealthWord78(&_health);
    dispatch_async(_reader, ^{
        // A demand queued behind notifyd can already be stale by the time
        // it executes. Keep its original session boundary for frame checks,
        // but timestamp the actual request at publication.
        uint64_t posted=session?FMNowMS():0;
        uint64_t state=CCPMDemand(posted,width,pace);
        self->_readerChoice=choice;
        self->_readerSourceStamp=sourceStamp;self->_readerFlat=flat;
        if (paint && !self->_auxiliary && layout<4 &&
            FMWithin(FMNowMS(),paint>>8,800)) {
            if (layout>=2 && health && (health>>24)==(paint>>8))
                FMWriteStatus(&self->_healthToken[layout-2],CCPMHealthName78(layout),health);
            FMWriteStatus(&self->_paintToken[layout],CCPMDrawName(layout),paint);
        }
        self->_readerCapture=capture;self->_readerTried=tried;
        self->_readerAvailable=available;self->_readerLocalStamp=localStamp;
        uint64_t seen=self->_signal.last ?: self->_opened;
        BOOL reopen=CCPMReopen(&self->_recovery,time,seen,session && session==self->_readerSession);
        if (session && self->_repair) { reopen=YES;self->_repair=NO; }
        if (reopen && self->_bus.valid) {
            FMLevelBus replacement={0};
            if (FMOpenBus(&replacement,!self->_modern)) {
                FMCloseBus(&self->_bus);
                self->_bus=replacement;
            } else reopen=NO;
        }
        if (reopen) {
            self->_readerSeq=0;
            if (self->_ackToken>=0) notify_cancel(self->_ackToken);
            if (self->_stageToken>=0) notify_cancel(self->_stageToken);
            self->_ackToken=self->_stageToken=-1;
        }
        if (reopen || !session || !self->_bus.valid) {
            if (self->_frameToken>=0) notify_cancel(self->_frameToken);
            self->_frameToken=-1;
        }
        if (!self->_bus.valid) {
            if (!session) return;
            if (!FMOpenBus(&self->_bus, !self->_modern)) {
                [self publishSignalReport:YES];
                return;
            }
        }
        if (!session && self->_readerSession) {
            [self publishSignalReport:NO];
            if (!self->_auxiliary) notify_post(FMReportName);
        }
        if (session && self->_frameToken < 0) {
            __weak typeof(self) weakSelf = self;
            int token;
            if (notify_register_dispatch(FMMetaName(!self->_modern), &token, self->_reader,
                                         ^(__unused int t) { [weakSelf readFrame:YES]; }) == NOTIFY_STATUS_OK)
                self->_frameToken = token;
        }
        if (session != self->_readerSession) {
            // Ignore any pre-existing frame after reopening Control Center.
            uint64_t meta = 0;
            if (session) notify_get_state(self->_bus.meta, &meta);
            self->_opened = time;self->_lastWake=0;
            self->_signal = (FMSignalSummary){.start=time};
            self->_readerSeq = meta & FMSequenceMask;
            self->_readerSession = session;
        }
        if (self->_modern)
            FMWriteStatus(&self->_hintToken,FMCaptureHint78,capture?posted:0);
        BOOL ok = notify_set_state(self->_bus.demand, state) == NOTIFY_STATUS_OK;
        if (ok) {
            notify_post(FMDemandName(!self->_modern));
            if (session && CCPMWakeDue(posted,self->_opened,self->_signal.last,&self->_lastWake))
                notify_post(CCPMWakeName(!self->_modern));
        }
        if (session) {
            self->_reportedBars = ((state >> 56)&127) != 0;
            if (!self->_retry) [self readFrame:NO];
            [self publishSignalReport:!ok];
        }
        // A stale token should not permanently disable the session.
        if (!ok) {
            FMCloseBus(&self->_bus);
            if (self->_frameToken>=0) notify_cancel(self->_frameToken);
            self->_frameToken=-1;
        }
    });
}

- (void)recheckSource:(BOOL)reset {
    if (!_active) return;
    uint64_t now=FMNowMS();
    if (reset) {
        _nativeFrame=NULL;[_nativeWave stop];_nativeWave=nil;_localSince=_localStamp=0;
        _lastExternal=now;_externalSince=0;
        _delivery=(CCPMDelivery80){0};_variation=(CCPMVariation){0};
    }
    if (!reset && _lastRoute && now>=_lastRoute && now-_lastRoute<240) return;
    _lastRoute=now;
    [_nativeWave resumeProbeAt:now];
    // Wake the two existing queues only. No AudioSession changes or transport
    // commands. A working route can continue to deliver its current frame.
    dispatch_async(_reader,^{
        self->_recovery=(CCPMRecovery){0};
        if (reset) self->_repair=YES;
    });
    [self sendDemand:now];
    if (_retry) dispatch_source_merge_data(_retry,1);
    [_alternate recheckSource:reset];
}
- (void)setCaptured:(BOOL)captured {
    if (_captured==captured) return;
    _captured=captured;
    _captureSince84=captured?FMNowMS():0;
    [_alternate setCaptured:captured];
    if (_active) {
        uint64_t now=FMNowMS();
        [_nativeWave resumeProbeAt:now];
        [self sendDemand:now];
    }
}
- (void)setPaced:(BOOL)paced {
    if (_paced==paced) return;
    _paced=paced;
    if (_active && !_modern) [self sendDemand:FMNowMS()];
}
- (void)noteDrawing:(unsigned)drawn expected:(unsigned)expected expanded:(BOOL)large {
    if (!_active || _auxiliary || !_lastRead) return;
    unsigned mode=CCPMDrawMode(_captured,large);
    CCPMDrawTick(&_drawing,_lastRead,mode,expected,drawn);
    unsigned source=0;
    if (_captured) {
        if (_chosen==CCPMDirect) source=_modern?2:1;
        else if (_chosen==CCPMWave) source=2;
        else if (_chosen==CCPMLocal && _nativeFrame)
            source=[_nativeWave isNativeFrame:_nativeFrame]?4:3;
    }
    CCPMHealthPacket80(&_health,_lastRead,mode,source,source>=3?_localStamp:_lastExternal);
}
- (void)setActive:(BOOL)active {
    if (_active == active) return;
    _active = active;
    ++_session;
    _lastUpdate = _lastSeq = _lastRead = _lastRetry = _lastBars = _lastRoute = 0;
    _fallback = NO;
    _cachedBars=0;_cachedRing=NO;
    _beat = 0;
    _rms=-1;
    _requestedBars = _availableBars = 0;
    _widthChange=(CCPMWidthRequest){0};
    if (!active) [_alternate setActive:NO];
    if (active) {
        _chosen=CCPMWaiting;_mixerTail=0;_delivery=(CCPMDelivery80){0};
        _health=(CCPMHealth78){0};
        _drawing=(CCPMDrawing){0};_variation=(CCPMVariation){0};_flat=NO;
    }
    _started=active ? FMNowMS() : 0;
    _captureSince84=_captured?_started:0;
    _lastDirect=_started;
    _healthySince=0;
    [self sendDemand:_started];
    _nativeFrame=NULL;[_nativeWave stop];_nativeWave=nil;
    _localSince=_externalSince=_localStamp=0;_lastExternal=_started;
}

- (BOOL)refresh {
    if (!_active) return NO;
    uint64_t now = FMNowMS();
    if (now - _lastRequest >= 350) {
        // A ring-only transition does not restart the shared spectrum.
        if (_requestedBars && now - _lastBars >= 350) {
            _requestedBars = 0;_widthChange=(CCPMWidthRequest){0};
        }
        [self sendDemand:now];
    }
    // Bars and ring are drawn back-to-back. Consume a single committed frame.
    if (!_lastRead || now - _lastRead >= 4) {
        _lastRead = now;
        if (os_unfair_lock_trylock(&_snapshotLock)) {
            FMFrameSnapshot next = _snapshot;
            os_unfair_lock_unlock(&_snapshotLock);
            uint64_t seq = next.frame.metadata & FMSequenceMask;
            if (seq != _lastSeq && FMFrameUsable(_session, &next, now) &&
                (!_lastUpdate || next.received>=_lastUpdate)) {
                _cachedBars = 0;
                _cachedRing = NO;
                _fallback = next.fallback;
                _lastSeq = seq;
                if (!CCPMRecent(next.received,_lastUpdate,120)) _variation=(CCPMVariation){0};
                CCPMArrival80(&_delivery,next.received);
                _lastUpdate = next.received;
                if (_modern) {
                    FMProfile profile;
                    memcpy(profile.words, next.frame.words, sizeof(profile.words));
                    profile.metadata = next.frame.metadata;
                    CCPMObserveBands(&_variation,profile.words,next.received);
                    _beat = FMUnpack(&profile, _raw);
                } else {
                    CCPMObserveMixer79(&_variation,&_mixerTail,next.frame.words,next.received);
                    _rms=CCPMDecodeRMS(next.frame.words[CCPMRMSWord],next.frame.metadata);
                    _availableBars = next.frame.metadata >> 56;
                    FMLegacyUnpack(&next.frame, _legacyRing, _legacyBars);
                }
            }
        }
        // A failed or lost Darwin wakeup must not permanently freeze the meter.
        BOOL covered=!_auxiliary && (_chosen==CCPMWave || _chosen==CCPMLocal);
        BOOL dormant=covered && !CCPMRecent(now,_lastUpdate,120);
        if (_retry && (!dormant || !_lastRetry || now-_lastRetry>=300) &&
            FMRetryDue(now, _lastUpdate, _lastRetry, _fallback)) {
            _lastRetry = now;
            dispatch_source_merge_data(_retry, 1);
        }
    }
    return _lastUpdate && now - _lastUpdate <= 800;
}

- (CGFloat)copyLevels:(CGFloat *)levels count:(NSUInteger)count ring:(BOOL)ring {
    if (count && !levels) return 0;
    NSUInteger n = ring ? FMRingCount : MIN(count, (NSUInteger)FMMaxBars);
    if (!_modern && !ring && _active) {
        uint64_t now = FMNowMS();
        NSUInteger width=CCPMSettledWidth(&_widthChange,(unsigned)_requestedBars,(unsigned)n,now);
        _lastBars=now;
        if (_requestedBars != width) {
            _requestedBars = width;
            [self sendDemand:now];
        }
    }
    // Only the first consumer imports a snapshot. A slow paint can take
    // more than 4 ms and cross the next packet arrival during expansion.
    if (ring ? ![self refresh] : (!_active || !CCPMRecent(FMNowMS(),_lastUpdate,120))) {
        for (NSUInteger i = 0; i < count; i++) levels[i] = 0;
        return 0;
    }
    if (!count) return _beat;
    // During resize, interpolate the last complete frame until the new width arrives.
    // A committed mixer frame may still contain only the 72 raw bands
    // during a width transition. Resample those measured bands until the
    // requested bar bank arrives. Do not use a stale frame or generate audio.
    if (!_modern && !ring) n = _availableBars ?: FMRingCount;
    float *shaped = ring ? _ringShape : _barShape;
    if (ring ? !_cachedRing : _cachedBars != n) {
        float samples[FMMaxBars];
        if (_modern) {
            for (NSUInteger i = 0; i < n; ++i) samples[i] = FMResample(_raw, i, n, true);
        } else {
            memcpy(samples, (ring || !_availableBars) ? _legacyRing : _legacyBars, n * sizeof(float));
        }
        if (ring) {
            FMRingShape(samples, shaped);
            _cachedRing = YES;
        } else {
            FMBarShape(samples, shaped, n);
            _cachedBars = n;
        }
    }
    if (count == n) {
        for (NSUInteger i = 0; i < count; ++i) levels[i] = shaped[i];
        return _beat;
    }
    for (NSUInteger i = 0; i < count; ++i) {
        CGFloat x = count == 1 ? 0 : (CGFloat)i * (n - 1) / (count - 1);
        NSUInteger a = MIN((NSUInteger)x, n - 1), b = MIN(a + 1, n - 1);
        levels[i] = shaped[a] + (shaped[b] - shaped[a]) * (x - a);
    }
    return _beat;
}

- (CGFloat)copyLevels:(CGFloat *)levels count:(NSUInteger)count {
    [self refresh];
    return [self copyLevels:levels count:count ring:NO];
}

- (CGFloat)copyRingLevels:(CGFloat *)levels count:(NSUInteger)count {
    if (!levels || !count || count>FMRingCount) return 0;
    CGFloat beat=[self copyLevels:levels count:count ring:YES];
    uint64_t now=FMNowMS();
    double peak=CCPMPeak(levels,(unsigned)count);
    BOOL sameDirect=peak>0 && CCPMFlatBands(&_variation,_lastUpdate,_captured);
    unsigned primary=CCPMGrade80(now,_started,_lastUpdate,peak,sameDirect,_captured,&_delivery);
    BOOL live=primary==CCPMReady80;
    if (live) {
        _lastDirect=_lastUpdate;
        if (!_healthySince) _healthySince=now;
    } else _healthySince=0;

    // The channels use different encodings and independent demand leases.
    // Subscribe to the iOS 16 waveform only while the mixer is unavailable.
    BOOL probing=_alternate && _alternate->_active;
    // At capture start a silent secondary mixer can keep updating
    // continuously. Ask for a waveform after two missing display intervals.
    BOOL prime=CCPPrime84(_active,_captured,now,_captureSince84,_lastDirect);
    BOOL captureGap=prime || (_captured && !live && _lastDirect && now>=_lastDirect+64);
    // Reopen a sleeping secondary channel before the 120 ms validity
    // limit. Otherwise an asynchronous reply arrives one tick too late.
    // Require another uninterrupted 450 ms before putting it back to sleep.
    if (_localSince && !CCPMRecent(now,_localStamp,_captured?90:64)) _localSince=0;
    BOOL localStable=_localSince && now>=_localSince+450;
    if (!localStable && ((_active && _canProbe && (captureGap || sameDirect)) ||
        CCPMWantsWave(_active && _canProbe,probing,now,_lastDirect,_lastUpdate,_healthySince))) {
        if (!_alternate) {
            _alternate=[CCPMMeter new];
            _alternate->_auxiliary=YES;
            _alternate->_modern=YES;
            _alternate->_canProbe=NO;
        }
        _alternate->_captured=_captured;
        [_alternate setActive:YES];
    } else if (probing) [_alternate setActive:NO];

    CGFloat backup[FMRingCount]={0};
    double altPeak=0, altBeat=0;
    uint64_t altTime=0;
    if (_alternate && _alternate->_active) {
        altBeat=[_alternate copyLevels:backup count:count ring:YES];
        altPeak=CCPMPeak(backup,(unsigned)count);
        altTime=_alternate->_lastUpdate;
    }
    // The second snapshot can arrive in the next millisecond. Compare
    // both acquisition times to the same clock AFTER reading both.
    now=FMNowMS();
    BOOL sameAlternate=altPeak>0 && _alternate && CCPMFlatBands(&_alternate->_variation,altTime,_captured);
    _flat=NO;
    primary=CCPMGrade80(now,_started,_lastUpdate,peak,sameDirect,_captured,&_delivery);
    unsigned secondary=CCPMGrade80(now,_started,altTime,altPeak,sameAlternate,_captured,
                                     _alternate?&_alternate->_delivery:NULL);
    _nativeFrame=NULL;
    if (primary==CCPMReady80 || secondary==CCPMReady80) {
        // Start only one extra acquisition path. On iOS 16 the secondary
        // waveform above is already subscribed. Never replace healthy data.
        if (prime && !_canProbe && !_auxiliary) {
            if (!_nativeWave) _nativeWave=[CCPMLocalWave new];
            (void)[_nativeWave readAt:now paced:YES];
        }
        if (!_externalSince) _externalSince=now;
        if ((!prime || _canProbe) && _nativeWave && now>=_externalSince+650) {
            [_nativeWave stop];_nativeWave=nil;_localSince=_localStamp=0;
        }
    } else {
        _externalSince=0;
        if (_active && !_auxiliary && _lastExternal &&
            (primary || secondary || prime || now>=_lastExternal+(_captured?42:120) || _nativeWave)) {
            if (!_nativeWave) _nativeWave=[CCPMLocalWave new];
            _nativeFrame=[_nativeWave readAt:now paced:_paced];
        }
    }
    // A slow display callback must not extend the audio validity window.
    // Compare the three acquisition times against one final monotonic time.
    now=FMNowMS();
    primary=CCPMGrade80(now,_started,_lastUpdate,peak,sameDirect,_captured,&_delivery);
    secondary=CCPMGrade80(now,_started,altTime,altPeak,sameAlternate,_captured,
                          _alternate?&_alternate->_delivery:NULL);
    enum CCPMSource empty=CCPMSelectSource(_active,now,_started,_lastUpdate,0,altTime,0,0);
    uint64_t localTime=_nativeFrame?_nativeFrame->acquired:0;
    _chosen=_active?CCPMPick80(now,_lastUpdate,primary,altTime,secondary,
                               localTime>=_started?localTime:0,empty):CCPMWaiting;
    if (_chosen==CCPMLocal) {
        if (!_localSince || !CCPMRecent(now,_localStamp,120)) _localSince=now;
        _localStamp=localTime;
        for (unsigned i=0;i<count;i++)
            levels[i]=_nativeFrame->ring[count>1?i*71/(count-1):0];
        return _nativeFrame->beat;
    }
    _nativeFrame=NULL;
    if (_chosen==CCPMDirect || _chosen==CCPMWave) {
        _localSince=0;
        _lastExternal=_chosen==CCPMDirect?_lastUpdate:altTime;
        _flat=(_chosen==CCPMDirect?primary:secondary)==CCPMSteady80;
    }
    if (_chosen==CCPMDirect) return beat;
    if (_chosen==CCPMWave) {
        memcpy(levels,backup,sizeof(*levels)*count);
        return altBeat;
    }
    // Genuine silence and unavailable input both release the visual envelopes.
    memset(levels,0,sizeof(*levels)*count);
    return 0;
}
- (void)copySpectrum:(CGFloat *)levels count:(NSUInteger)count albumBars:(BOOL)bars {
    if (!levels || !count || count>FMMaxBars) return;
    // Never alternate the mixer FFT bank between the two consumers. In the
    // combined case keep the 48-band RMS channel and resample its shaped output.
    NSUInteger demand=(!_modern && bars)?MBBands:count;
    CGFloat frame[FMMaxBars]={0};
    uint64_t now=FMNowMS();
    if (_active && _chosen==CCPMLocal && _nativeFrame && CCPMLocalCurrent(_nativeFrame,now)) {
        CCPMLocalColumns(_nativeFrame,levels,(unsigned)count);
        if (CCPMEmpty79(levels,(unsigned)count))
            CCPMProject79(_nativeFrame->raw,FMLevelCount,levels,(unsigned)count);
    } else if (_active && _chosen==CCPMWave && _alternate && CCPMRecent(now,_alternate->_lastUpdate,120)) {
        [_alternate copyLevels:levels count:count ring:NO];
        if (CCPMEmpty79(levels,(unsigned)count))
            CCPMProject79(_alternate->_raw,FMLevelCount,levels,(unsigned)count);
    } else if (_active && _chosen==CCPMDirect && CCPMRecent(now,_lastUpdate,120)) {
        // The fixed mixer ring already contains more bins than the sheet
        // normally displays. During recording let the optional bar request
        // expire unless custom artwork needs the 48-band RMS channel.
        if (!_modern && _captured && !bars) {
            CCPMProject79(_legacyRing,FMRingCount,levels,(unsigned)count);
            return;
        }
        [self copyLevels:frame count:demand ring:NO];
        if (demand==count) memcpy(levels,frame,count*sizeof(*levels));
        else for (NSUInteger i=0;i<count;i++) {
            double x=count>1?i*(demand-1.)/(count-1.):0;
            NSUInteger left=MIN((NSUInteger)x,demand-1),right=MIN(left+1,demand-1);
            levels[i]=frame[left]+(frame[right]-frame[left])*(x-left);
        }
        if (CCPMEmpty79(levels,(unsigned)count))
            CCPMProject79(_modern?_raw:_legacyRing,_modern?FMLevelCount:FMRingCount,levels,(unsigned)count);
    } else {
        // No packets: never turn elapsed time or a BPM tag into spectrum bars.
        memset(levels,0,count*sizeof(*levels));
    }
}
- (void)copyBarInput:(MBInput *)input {
    if (!input) return;
    *input=(MBInput){.rms=-1};
    if (!_active) return;
    uint64_t now=FMNowMS();
    if (!_modern && _chosen==CCPMDirect) {
        _lastBars=now;
        if (_requestedBars!=MBBands) {
            _widthChange=(CCPMWidthRequest){0};
            _requestedBars=MBBands;
            [self sendDemand:_lastBars];
        }
    }
    if (_chosen==CCPMLocal && _nativeFrame && CCPMLocalCurrent(_nativeFrame,now)) {
        for (unsigned i=0;i<MBBands;i++) input->v[i]=FMResample(_nativeFrame->raw,i,MBBands,false);
        return;
    }
    if (_chosen!=CCPMDirect && _chosen!=CCPMWave) return;
    CCPMMeter *source=_chosen==CCPMWave?_alternate:self;
    if (!source || !CCPMRecent(now,source->_lastUpdate,120)) return;
    if (source->_modern) {
        for (unsigned i=0;i<MBBands;i++) input->v[i]=FMResample(source->_raw,i,MBBands,false);
    } else if (source->_availableBars==MBBands) {
        memcpy(input->v,source->_legacyBars,sizeof(input->v));
        input->rms=source->_rms;
    } else {
        // Keep animating while the requested width is being negotiated,
        // or when the producer can only deliver the 72 ring bands.
        for (unsigned i=0;i<MBBands;i++) {
            double x=i*(FMRingCount-1.)/(MBBands-1.);
            unsigned j=(unsigned)x,k=j+1<FMRingCount?j+1:j;
            input->v[i]=source->_legacyRing[j]+(x-j)*(source->_legacyRing[k]-source->_legacyRing[j]);
        }
    }
}
- (void)dealloc {
    for(unsigned i=0;i<2;i++) if (_healthToken[i]>=0) notify_cancel(_healthToken[i]);
    for(unsigned i=0;i<4;i++) if (_paintToken[i]>=0) notify_cancel(_paintToken[i]);
    if (_hintToken >= 0) notify_cancel(_hintToken);
    if (_stageToken >= 0) notify_cancel(_stageToken);
    if (_ackToken >= 0) notify_cancel(_ackToken);
    if (_captureToken >= 0) notify_cancel(_captureToken);
    if (_reportToken >= 0) notify_cancel(_reportToken);
    if (_frameToken >= 0) notify_cancel(_frameToken);
    if (_retry) dispatch_source_cancel(_retry);
    FMCloseBus(&_bus);
}
@end
