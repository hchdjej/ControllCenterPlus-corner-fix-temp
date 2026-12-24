#import "CCPMCompatibility.h"
#import "CCPrefs.h"
#import "CCPMLyrics.h"
#import <notify.h>
#import <stdatomic.h>
#import "CCPMPlayback.h"
#import "CCPMContinuity.h"
#import "CCPMMetadata.h"
#import "CCPMTimebase.h"
#import "CCPMSessionPolicy.h"
#import "CCPMRefreshGate.h"
#import <MediaPlayer/MediaPlayer.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/message.h>
#import <objc/runtime.h>

// Keep the private API boundary small. A missing symbol must not prevent the
// Control Center bundle from loading on a different iOS point release.
typedef struct {
    void (*registerUpdates)(dispatch_queue_t);
    void (*info)(dispatch_queue_t, void (^)(CFDictionaryRef));
    void (*playing)(dispatch_queue_t, void (^)(Boolean));
    void (*client)(dispatch_queue_t, void (^)(void *));
    CFStringRef (*bundleID)(void *);
    Boolean (*send)(int, CFDictionaryRef);
    void (*seek)(double);
} CCPMRemote;

static CCPMRemote remote;
static void connectRemote(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        remote.registerUpdates = CCPMRemoteSymbol("MRMediaRemoteRegisterForNowPlayingNotifications");
        remote.info = CCPMRemoteSymbol("MRMediaRemoteGetNowPlayingInfo");
        remote.playing = CCPMRemoteSymbol("MRMediaRemoteGetNowPlayingApplicationIsPlaying");
        remote.client = CCPMRemoteSymbol("MRMediaRemoteGetNowPlayingClient");
        remote.bundleID = CCPMRemoteSymbol("MRNowPlayingClientGetBundleIdentifier");
        remote.send = CCPMRemoteSymbol("MRMediaRemoteSendCommand");
        remote.seek = CCPMRemoteSymbol("MRMediaRemoteSetElapsedTime");
        if (remote.registerUpdates) remote.registerUpdates(dispatch_get_main_queue());
    });
}

// Check private LaunchServices signatures before making typed calls. The
// factory returns an object. The launch methods take object arguments and
// return a one-byte success flag.
static BOOL CCPMWorkspaceMethod(id receiver, SEL selector, unsigned arguments) {
    if (![receiver respondsToSelector:selector]) return NO;
    Method method = class_getInstanceMethod(object_getClass(receiver), selector);
    if (!method || method_getNumberOfArguments(method) != arguments) return NO;
    char type[32] = {0};
    method_getReturnType(method, type, sizeof(type));
    if (arguments == 2) return type[0] == '@';
    if (type[0] != 'B' && type[0] != 'c' && type[0] != 'C') return NO;
    for (unsigned i = 2; i < arguments; ++i) {
        method_getArgumentType(method, i, type, sizeof(type));
        if (type[0] != '@' || type[1] == '?') return NO;
    }
    return YES;
}

static BOOL CCPMOpenBundle(NSString *identifier) {
    Class cls = NSClassFromString(@"LSApplicationWorkspace");
    SEL factory = NSSelectorFromString(@"defaultWorkspace");
    if (!CCPMWorkspaceMethod(cls, factory, 2)) return NO;
    id workspace = ((id (*)(id, SEL))objc_msgSend)(cls, factory);
    SEL open = NSSelectorFromString(@"openApplicationWithBundleID:");
    if (CCPMWorkspaceMethod(workspace, open, 3))
        return ((BOOL (*)(id, SEL, id))objc_msgSend)(workspace, open, identifier);
    SEL options = NSSelectorFromString(@"openApplicationWithBundleID:withOptions:");
    if (CCPMWorkspaceMethod(workspace, options, 4))
        return ((BOOL (*)(id, SEL, id, id))objc_msgSend)(workspace, options, identifier, @{});
    return NO;
}

@interface CCPMPlayback ()
@property(nonatomic,readwrite,copy) NSString *trackSignature, *title, *artist, *album, *bundleIdentifier, *trackID;
@property(nonatomic,readwrite,strong) UIImage *artwork;
@end

@implementation CCPMPlayback {
    CCPMTimebase _clock;
    CCPMMetadata *_current;
    CCPMLyrics *_lyrics;
    BOOL _wantLyrics,_listening,_bridgeDirty;
    int _bridgeToken;
    NSUInteger _lyricGeneration;
    double _nextBridgeRead;
    NSOperation *_lyricTask;
    NSString *_directRequest;
    NSTimer *_poll, *_deferred;
    BOOL _running, _transition, _target;
    CCPMObservation102 _observation;
    BOOL _inferred;
    double _lastInfo, _playUntil, _skipUntil, _deferredUntil, _pauseCheckAt;
    atomic_bool _queuedChange;
    CCPMRefreshGate _gate;
    NSUInteger _interaction, _artToken;
    NSOperationQueue *_decodeQueue;
    NSOperation *_artTask;
    BOOL _reloadArt, _awaitingInfo;
    NSString *_pendingSoda, *_skipping;
}

- (instancetype)init {
    if ((self = [super init])) {
        atomic_init(&_queuedChange,false);
        _clock.rate = 1;
        _decodeQueue = [NSOperationQueue new];
        _decodeQueue.maxConcurrentOperationCount = 1;
        _decodeQueue.qualityOfService = NSQualityOfServiceUserInitiated;
        _trackSignature = _title = _artist = _album = _bundleIdentifier = _trackID = @"";
    }
    return self;
}
- (void)dealloc { [self stop]; }
- (BOOL)liveStream { return _current.live; }
- (BOOL)playing { return _clock.playing; }
- (double)bpm { return _current.bpm; }
- (double)duration { return _clock.duration; }
- (BOOL)canSeek {
    return CCPMSeekAvailable(_running, remote.seek != NULL, _awaitingInfo || _skipping != nil, _clock.duration);
}
- (double)elapsed { return CCPMPredicted(&_clock, CACurrentMediaTime()); }
- (void)emit { if (_running && self.onChange) self.onChange(); }

- (BOOL)timedLyrics {return _lyrics.timed;}
- (NSString *)lyricAt:(double)time {return [_lyrics lineAt:time] ?: @"";}
- (void)clearLyrics {
    ++_lyricGeneration;
    [_lyricTask cancel];_lyricTask=nil;
    _directRequest=nil;_lyrics=nil;_nextBridgeRead=0;_bridgeDirty=NO;
}
- (void)syncLyricsListener {
    if (!_running || !_wantLyrics) {
        if (_listening) notify_cancel(_bridgeToken);
        _listening=NO;
        [self clearLyrics];
        _current.lyrics=nil;
    } else if (!_listening) {
        __weak typeof(self) weakSelf=self;
        _listening=notify_register_dispatch("com.binglan.bl23lyricsbridge/changed",&_bridgeToken,
            dispatch_get_main_queue(),^(__unused int token){
                [weakSelf requestLyrics:YES];
            })==NOTIFY_STATUS_OK;
    }
}
- (void)enableLyrics:(BOOL)enabled {
    if (_wantLyrics==enabled) return;
    _wantLyrics=enabled;
    [self syncLyricsListener];
    if (_running && enabled) [self refresh];
}
- (void)requestLyrics:(BOOL)event {
    if (!_running || !_wantLyrics || !_current || _awaitingInfo || _skipping) return;
    CCPMMetadata *song=_current;
    NSString *input=song.lyrics;
    BOOL bridge=!input.length;
    if (bridge) {
        if (_lyricTask) {if(event) _bridgeDirty=YES;return;}
        if (!event && CACurrentMediaTime()<_nextBridgeRead) return;
        _nextBridgeRead=CACurrentMediaTime()+1.4;
        _directRequest=nil;
    } else {
        if (event || [_directRequest isEqual:input]) return;
        _directRequest=input;
        [_lyricTask cancel]; _bridgeDirty=NO;
    }
    NSUInteger revision=++_lyricGeneration;
    CCPMLyrics *previous=_lyrics;
    __weak typeof(self) weakSelf=self;
    _lyricTask=[NSBlockOperation blockOperationWithBlock:^{
        @autoreleasepool {
            NSString *source=bridge?[song bridgeLyrics]:input;
            CCPMLyrics *lines=[previous.source isEqual:source]?previous:
                (source.length?[[CCPMLyrics alloc] initWithString:source]:nil);
            dispatch_async(dispatch_get_main_queue(),^{
                CCPMPlayback *owner=weakSelf;
                if (!owner || owner->_lyricGeneration!=revision || !owner->_running || !owner->_wantLyrics) return;
                owner->_lyricTask=nil;
                if (bridge && !source.length && owner->_listening)
                    owner->_nextBridgeRead=CACurrentMediaTime()+6;
                if (owner->_lyrics!=lines) {
                    owner->_lyrics=lines;
                    if (owner.onLyrics) owner.onLyrics();
                }
                if (owner->_bridgeDirty) {owner->_bridgeDirty=NO; [owner requestLyrics:YES];}
            });
        }
    }];
    [_decodeQueue addOperation:_lyricTask];
}

- (void)start {
    if (_running) { [self refresh]; return; }
    _running = YES;
    _awaitingInfo = YES;
    _observation=(CCPMObservation102){0};
    [self syncLyricsListener];
    connectRemote();
    for (NSString *key in @[@"kMRMediaRemoteNowPlayingInfoDidChangeNotification",
                             @"kMRMediaRemoteNowPlayingApplicationIsPlayingDidChangeNotification",
                             @"kMRMediaRemoteNowPlayingApplicationDidChangeNotification",
                             @"kMRMediaRemoteNowPlayingApplicationPlaybackStateDidChangeNotification"]) {
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(notified:)
                                                  name:CCPMRemoteKey(key) object:nil];
    }
    __weak typeof(self) weak = self;
    // Some clients never deliver artwork notifications. Recheck only while visible.
    _poll = [NSTimer timerWithTimeInterval:1.5 repeats:YES block:^(__unused NSTimer *timer) {
        CCPMPlayback *owner = weak;
        // Regular notifications already refresh all three fields. Avoid
        // polling a second time during the normal reply window.
        if (owner && owner->_running && owner.onHealthCheck) owner.onHealthCheck();
        if (owner && CACurrentMediaTime() >= owner->_gate.timeout) [owner refresh];
    }];
    _poll.tolerance = .2;
    [NSRunLoop.mainRunLoop addTimer:_poll forMode:NSRunLoopCommonModes];
    [self refresh];
}
- (void)stop {
    if (!_running) return;
    _running = _transition = NO;
    [self syncLyricsListener];
    [self invalidateQueries];
    if (_artTask) _reloadArt = YES;
    [self cancelArtwork];
   
    _clock.transitionProgressGuardUntil = 0;
    _clock.pending = false;
    _skipping = nil; _pendingSoda = nil;
    [_poll invalidate]; _poll = nil;
    [NSNotificationCenter.defaultCenter removeObserver:self];
    _playUntil = _skipUntil = 0;
}
- (void)notified:(NSNotification *)note {
    if (NSThread.isMainThread) [self refresh];
    else if (!atomic_exchange_explicit(&_queuedChange,true,memory_order_relaxed)) {
        dispatch_async(dispatch_get_main_queue(), ^{
            atomic_store_explicit(&self->_queuedChange,false,memory_order_relaxed);
            if (self->_running) [self refresh];
        });
    }
}
- (void)refreshAfter:(double)delay {
    __weak typeof(self) weak = self;
    NSUInteger command = _interaction;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
        CCPMPlayback *owner = weak;
        if (owner && command == owner->_interaction) [owner refresh];
    });
}
- (void)invalidateQueries {
    CCPMCancelScan(&_gate);
    [_deferred invalidate]; _deferred = nil;
    _deferredUntil = _pauseCheckAt = 0;
    _interaction++;
}
- (void)refresh {
    if (!_running) return;
    double now = CACurrentMediaTime();
    if (_transition && now < _clock.transitionProgressGuardUntil) return;
    _transition = NO;
    double delay = CCPMScanDelay(&_gate, now);
    if (delay > 0) {
        // Keep just one follow-up for bursts. When a slow reply arrives,
        // allow an earlier follow-up instead of waiting out its timeout.
        if (_deferredUntil && _deferredUntil <= now + delay + .0001) return;
        [_deferred invalidate];
        _deferredUntil = now + delay;
        __weak typeof(self) weak = self;
        _deferred = [NSTimer timerWithTimeInterval:delay repeats:NO block:^(NSTimer *timer) {
            CCPMPlayback *owner = weak;
            if (!owner || owner->_deferred != timer) return;
            owner->_deferred = nil;
            owner->_deferredUntil = 0;
            [owner refresh];
        }];
        [NSRunLoop.mainRunLoop addTimer:_deferred forMode:NSRunLoopCommonModes];
        return;
    }
    _deferredUntil = 0;
    [_deferred invalidate]; _deferred = nil;
    __weak typeof(self) weak = self;
    uint64_t serial = CCPMStartScan(&_gate, now, remote.playing != NULL);
    dispatch_queue_t q = dispatch_get_main_queue();
    // Both queries finish on q. Pair the results so a late reply from the
    // previous app cannot determine the track ID or the artwork tap target.
    __block BOOL haveClient = !remote.client || !remote.bundleID;
    __block BOOL haveInfo = NO, consumed = NO, missingClient = NO;
    __block NSString *clientID = @"";
    __block NSDictionary *snapshot;
    void (^consume)(void) = ^{
        CCPMPlayback *owner = weak;
        if (consumed || !haveInfo || !haveClient) return;
        consumed = YES;
        if (owner && CCPMReceiveReply(&owner->_gate, serial, CCPMWaitForInfo)) {
            CCPMMetadata *previous = owner->_current;
            [owner applyInfo:snapshot clientID:clientID];
            // Some clients send valid Now Playing info without answering
            // the separate playback query. A matching reply always wins.
            CCPMMetadata *accepted=owner->_current;
            if (accepted && accepted!=previous && (owner->_gate.waiting & CCPMWaitForPlaying)) {
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW,320*NSEC_PER_MSEC),q,^{
                    CCPMPlayback *live=weak;
                    if (live && live->_running && live->_gate.serial==serial &&
                        (live->_gate.waiting & CCPMWaitForPlaying) && live->_current==accepted)
                        [live applyFallbackStatus];
                });
            }
            missingClient = owner->_current && owner->_current != previous && !owner->_current.bundle.length;
            if (owner->_deferredUntil && !owner->_gate.waiting) [owner refresh];
        }
        snapshot = nil;
    };
    if (!haveClient) {
        remote.client(q, ^(void *client) {
            CCPMPlayback *owner = weak;
            if (!owner || serial != owner->_gate.serial) return;
            id identifier = client ? (__bridge id)remote.bundleID(client) : nil;
            if ([identifier isKindOfClass:NSString.class]) clientID = [identifier copy];
            if (consumed) {
                // A late answer may still correct the artwork tap target,
                // but only for a song accepted from this same request.
                if (missingClient && clientID.length) {
                    if (owner.bundleIdentifier.length && ![owner.bundleIdentifier isEqual:clientID]) {
                        [owner applyInfo:nil clientID:clientID];
                        [owner refresh];
                    } else if (![owner.bundleIdentifier isEqual:clientID]) {
                        owner.bundleIdentifier = clientID;
                        [owner emit];
                    }
                }
                return;
            }
            haveClient = YES;
            consume();
        });
    }
    void (^receivedInfo)(NSDictionary *) = ^(NSDictionary *info) {
        CCPMPlayback *owner = weak;
        if (haveInfo || !owner || serial != owner->_gate.serial) return;
        snapshot = [info copy];
        haveInfo = YES;
        // Schedule a fallback only if the app identity is still missing.
        // The 80 ms bound is measured from the request, not the info reply.
        double remaining = now + .080 - CACurrentMediaTime();
        if (!haveClient && remaining > 0) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(remaining*NSEC_PER_SEC)), q, ^{
                haveClient = YES;
                consume();
            });
        } else {
            haveClient = YES;
            consume();
        }
    };
    if (remote.info) {
        remote.info(q, ^(CFDictionaryRef data) { receivedInfo((__bridge NSDictionary *)data); });
    } else {
        receivedInfo(MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo);
    }
    if (remote.playing) {
        remote.playing(q, ^(Boolean value) {
            CCPMPlayback *owner = weak;
            if (owner && CCPMReceiveReply(&owner->_gate, serial, CCPMWaitForPlaying)) {
                owner->_inferred=NO;
                [owner applyPlaying:value != 0];
                if (owner->_deferredUntil && !owner->_gate.waiting) [owner refresh];
            }
        });
    }
}
- (void)applyFallbackStatus {
    double rate=_current.rate;
    if (CCPMCanUseRate(rate,_current.timestamp,CFAbsoluteTimeGetCurrent()) ||
        (isfinite(rate) && !_current.timestamp && (!remote.playing || rate==0))) {
        _inferred=NO;
        [self applyPlaying:fabs(rate)>.001];
    } else if (_observation.moving && (!isfinite(rate) || rate>0)) {
        _inferred=YES;
        [self applyPlaying:YES];
    } else if (_inferred && _observation.stopped) {
        [self applyPlaying:NO];
    }
}

- (void)applyPlaying:(BOOL)playing {
    double now = CACurrentMediaTime();
    CCPMPlayDecision decision = CCPMPlayingUpdate(&_clock, playing, _target, &_playUntil, now);
    if (decision == CCPMPlayDeferPause) {
        // Recheck once at the guard boundary in case a real external pause
        // coincided with the transition. A newer command cancels this check.
        if (_running && _pauseCheckAt != _clock.transitionProgressGuardUntil) {
            _pauseCheckAt = _clock.transitionProgressGuardUntil;
            [self refreshAfter:_pauseCheckAt - now];
        }
        return;
    }
    if (decision == CCPMPlayUnchanged) return;
    CCPMAnchor(&_clock, CCPMPredicted(&_clock,now), now);
    _clock.playing = playing;
    if (playing && fabs(_clock.rate)<.001) _clock.rate = 1;
    [self emit];
}
- (void)cancelArtwork {
    _artToken++;
    [_artTask cancel]; _artTask = nil;
}

- (void)loadArtwork:(CCPMMetadata *)song newTrack:(BOOL)changed {
    [self cancelArtwork];
    _reloadArt = NO;
    if (changed) self.artwork = nil;
    if (![song.artwork isKindOfClass:NSData.class]) {
        // MPMediaItemArtwork may invoke an app-owned request handler.
        UIImage *image = [song image];
        if (image) self.artwork = image;
        return;
    }
    // A raw album cover can be much larger than the visible tile. Decode
    // off the main queue and discard obsolete results after a skip or close.
    NSUInteger key = _artToken;
    __weak typeof(self) weak = self;
    _artTask = [NSBlockOperation blockOperationWithBlock:^{
        @autoreleasepool {
            UIImage *raw = [song image];
            CGSize size = raw.size;
            UIImage *prepared = (MAX(size.width, size.height) > 640 ?
                [raw imageByPreparingThumbnailOfSize:CGSizeMake(640,640)] :
                [raw imageByPreparingForDisplay]) ?: raw;
            dispatch_async(dispatch_get_main_queue(), ^{
                CCPMPlayback *owner = weak;
                if (!owner || owner->_artToken != key || !owner->_running) return;
                owner->_artTask = nil;
                if (!prepared) return;
                owner.artwork = prepared;
                [owner emit];
            });
        }
    }];
    [_decodeQueue addOperation:_artTask];
}

- (void)applyInfo:(NSDictionary *)info clientID:(NSString *)clientID {
    double now = CACurrentMediaTime();
    CCPMMetadata *m = [CCPMMetadata metadata:info bundle:clientID sodaFix:YES includeLyrics:_wantLyrics];
    // A stopped, empty Now Playing dictionary is not a new song.
    if (m && !_current && !m.live && !m.title.length && !m.artist.length && !m.album.length &&
        !m.artwork && !m.contentID.length && !m.duration && m.elapsed<=0 &&
        !(m.progress>0) && !(fabs(m.rate)>.001)) m=nil;
    if (!m) {
        BOOL switched=clientID.length && self.bundleIdentifier.length && ![clientID isEqual:self.bundleIdentifier];
        if (!switched && _lastInfo > 0 && now - _lastInfo < 3.) return;
        BOOL clientChanged=![self.bundleIdentifier isEqual:clientID];
        self.bundleIdentifier = clientID ?: @"";
        _observation=(CCPMObservation102){0};
        _inferred=NO;
        if (switched) _playUntil=_skipUntil=0;
        // Missing metadata does not imply paused playback. Keep the remote
        // status independent so callback ordering cannot flip the play icon.
        if (!_current && (remote.playing || !_clock.playing) && !_skipping) {
            if (clientChanged) [self emit];
            return;
        }
        ++_songRevision;
        _clock = (CCPMTimebase){.rate=1, .baseTime=now, .playing=remote.playing && _clock.playing};
        [self cancelArtwork];
        [self clearLyrics];
        _current = nil; _pendingSoda = nil; _skipping = nil;
        self.trackSignature = self.title = self.artist = self.album = self.trackID = @"";
        self.artwork = nil;
        [self emit];
        return;
    }
    _lastInfo = now;
    BOOL firstSnapshot = _awaitingInfo;
    BOOL newApp = m.bundle.length && self.bundleIdentifier.length &&
                  ![m.bundle isEqualToString:self.bundleIdentifier];
    BOOL sameApp=m.bundle.length && [m.bundle isEqual:self.bundleIdentifier];
    BOOL differentItem=m.contentID.length && _current.contentID.length &&
        ![m.contentID isEqual:_current.contentID];
    BOOL positionOnly=!m.title.length && !m.artist.length && !m.album.length && !m.artwork &&
        !m.duration && !m.hasLiveFlag && !m.contentID.length && [m.identifier hasPrefix:@"meta:"];
    if (positionOnly && !newApp && _skipping && now<_skipUntil) return;
    // Allow an anonymous clock update during continuous presentation only.
    BOOL continuous=positionOnly && !firstSnapshot && !_skipping && !m.bundle.length;
    BOOL merged=!newApp && [m mergeFrom:_current sameApp:(sameApp || continuous)
                               skipping:(_skipping && now<_skipUntil)];
    BOOL streamChange=_current && ((m.hasLiveFlag && _current.live!=m.live) ||
                                   (_current.live && m.duration>.1));
    if (!newApp && !differentItem && m.missingSodaIdentifier && [self.trackID hasPrefix:@"soda_"]) {
        m.identifier = self.trackID;
        if (!m.title.length) m.title = _current.title;
        if (!m.artist.length) m.artist = _current.artist;
        if (!m.album.length) m.album = _current.album;
    }
    if (newApp) {
        _playUntil = _skipUntil = 0;
        _pendingSoda = nil;
    }
    BOOL fallbackID = [m.identifier hasPrefix:@"meta:"];
    NSString *label = m.title.length ? m.title : (m.album.length ? m.album : m.artist);
    double duration = m.live ? 0 : (m.duration > .1 ? m.duration : self.duration);
    if (fallbackID)
        m.identifier = [NSString stringWithFormat:@"meta2:%@|%lld", label, llround(duration)];
    if (!newApp && !differentItem && now < _skipUntil && _skipping.length &&
        ([m.identifier isEqualToString:_skipping] || merged)) return;
    BOOL changed = ![m.identifier isEqualToString:self.trackID];
    if (!newApp && changed && [self.trackID hasPrefix:@"soda_"] && [m.identifier hasPrefix:@"soda_"] &&
        ![m.identifier isEqualToString:_pendingSoda]) {
        _pendingSoda = [m.identifier copy];
        [self refreshAfter:.18];
        return;
    }
    _pendingSoda = nil;
    // Preserve a valid track ID across transient metadata updates.
    NSString *signature = [m stableSignatureWithDuration:duration];
    changed = differentItem || streamChange || (!merged && CCPMTrackChanged(newApp, self.trackSignature.length && signature.length,
                             [signature isEqualToString:self.trackSignature], !changed));
    if (!changed && self.trackID.length && !([self.trackID hasPrefix:@"meta2:"] && !fallbackID))
        m.identifier = self.trackID;
    if (changed && m.duration <= .1) {
        // A live stream must not inherit the seek range of the previous song.
        duration = 0;
        signature = [m stableSignatureWithDuration:0];
        if (fallbackID) m.identifier = [NSString stringWithFormat:@"meta2:%@|0", label];
    }
    _awaitingInfo=NO;
    if (changed) ++_songRevision;
    m.duration=duration;
    self.trackSignature = signature;
    // The 700 ms window only filters old-track replies (0x23d74). The
    // one-shot position reset also applies to a late new item (0x24d94).
    BOOL resolvingSkip = _skipping != nil;
    BOOL reset = changed && resolvingSkip && !newApp;
    _skipping = nil;
    NSString *displayTitle = m.title.length ? m.title : (CCChinese84()?@"未知歌曲":@"Bài hát chưa rõ tên");
    BOOL update = firstSnapshot || changed || (m.bundle.length && !sameApp) || resolvingSkip || ![self.artist isEqual:m.artist] || ![self.title isEqual:displayTitle] ||
        ![self.album isEqual:m.album] || fabs(duration-_clock.duration)>.1;
    self.trackID = m.identifier;
    if (m.bundle.length || changed) self.bundleIdentifier = m.bundle ?: @"";
    self.title = displayTitle;
    self.artist = m.artist;
    self.album = m.album;
    if (changed || newApp) [self clearLyrics];
    // Some progress-only snapshots omit the original timed payload.
    else if (_wantLyrics && !m.lyrics.length && _directRequest.length)
        m.lyrics=_directRequest;
    if (!changed && !m.artwork) m.artwork = _current.artwork;
    if (changed || _reloadArt || (m.artwork && ![_current.artwork isEqual:m.artwork])) {
        [self loadArtwork:m newTrack:changed];
        if (!_artTask) update = YES;
    }
    if (!changed && !newApp && !m.bpm) m.bpm=_current.bpm;
    _current = m;
    _clock.duration = duration;
    double rate = CCPMMetadataRate(&_clock,m.rate,changed);
    double elapsed=CCPMPosition102(m.elapsed,m.progress,duration,m.live);
    if (changed) _inferred=NO;
    CCPMObserve102(&_observation,now,elapsed,_clock.rate,changed || resolvingSkip ||
        now<_clock.seekHoldUntil || now<_playUntil);
    if (!remote.playing) [self applyFallbackStatus];
    if (fabs(rate)>.001 && rate != _clock.rate) {
        CCPMAnchor(&_clock,CCPMPredicted(&_clock,now),now);
        _clock.rate = rate;
    } else if (changed && fabs(rate)<=.001) {
        _clock.rate = 1;
    }
    if (elapsed >= 0) elapsed += rate * CCPMTimeSinceMetadata(m.timestamp,CFAbsoluteTimeGetCurrent());
    // Ignore an old position that still describes the opposite side of a
    // local pause/resume, while keeping new-track changes authoritative.
    if (!changed && now < _playUntil && isfinite(m.rate) && (fabs(m.rate)>.001) != _target)
        elapsed = -1;
    if (reset) elapsed = 0;
    double previous = CCPMPredicted(&_clock, now);
    CCPMAcceptRemoteTime(&_clock,elapsed,now,changed);
    if (!self.playing && fabs(previous - _clock.baseElapsed) > .001) update = YES;
    if (_wantLyrics) [self requestLyrics:NO];
    if (_clock.pending && _clock.pendingAt == now) [self refreshAfter:.18];
    if (update) [self emit];
}

- (void)captureChanged {
    if (!_running || _transition) return;
    // Recording can briefly reconfigure the audio session. Confirm a
    // transient external pause once. Explicit button actions bypass this.
    if (_clock.playing) {
        double until=CACurrentMediaTime()+.65;
        _clock.transitionProgressGuardUntil=fmax(_clock.transitionProgressGuardUntil,until);
    }
}
- (void)beginTransition {
    _transition = YES;
    [self invalidateQueries];
    double now = CACurrentMediaTime();
    CCPMAnchor(&_clock,CCPMPredicted(&_clock,now),now);
    _clock.transitionProgressGuardUntil = now + 1.8;
}
- (void)endTransition {
    _transition = NO;
    _clock.transitionProgressGuardUntil = CACurrentMediaTime() + 1.8;
    [self refresh];
}

- (void)skip:(int)command {
    if (!remote.send || !_running) return;
    [self invalidateQueries];
    if (!remote.send(command,NULL)) { [self refresh]; return; }
    if (_artTask) _reloadArt = YES;
    [self cancelArtwork];
    double now = CACurrentMediaTime();
    _skipUntil = now + .70;
    [self clearLyrics];
    _skipping = self.trackID;
    CCPMLocalSkip(&_clock,now);
    [self emit];
    [self refreshAfter:.12];
    [self refreshAfter:.74];
}
- (void)previous { [self skip:5]; }
- (void)next { [self skip:4]; }
- (void)togglePlay {
    if (!remote.send || !_running) return;
    [self invalidateQueries];
    _target = !self.playing;
    // Some clients implement only TogglePlayPause. Retry only on explicit rejection.
    if (!remote.send(self.playing ? 1 : 0,NULL) && !remote.send(2,NULL)) {
        _playUntil=0;
        [self refresh];
        return;
    }
    _playUntil = CACurrentMediaTime() + .95;
    [self applyPlaying:_target];
    [self refreshAfter:.18];
    [self refreshAfter:.98];
}
- (void)seekTo:(NSTimeInterval)seconds {
    if (!self.canSeek || !isfinite(seconds)) return;
    [self invalidateQueries];
    CCPMLocalSeek(&_clock,seconds,CACurrentMediaTime());
    remote.seek(_clock.baseElapsed);
    [self emit];
    [self refreshAfter:.85];
}
- (void)openPlayer {
    // A tap targets the app visible at tap time. LaunchServices can block
    // on IPC, so only the UIKit fallback needs the main thread.
    if (!self.bundleIdentifier.length && (self.playing || _current)) { [self refresh]; return; }
    NSString *bid = self.bundleIdentifier.length ? self.bundleIdentifier : @"com.apple.Music";
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        if (CCPMOpenBundle(bid) || ![bid isEqualToString:@"com.apple.Music"]) return;
        dispatch_async(dispatch_get_main_queue(), ^{
            [UIApplication.sharedApplication openURL:[NSURL URLWithString:@"music://"]
                                             options:@{} completionHandler:nil];
        });
    });
}
@end
