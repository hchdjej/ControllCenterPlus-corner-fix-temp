#import "CCPMFramePump.h"
#import "CCPMFramePolicy.h"
#import "CCPMContinuity75.h"
#import "MusicBackgroundPolicy.h"
#import <QuartzCore/QuartzCore.h>
#import <CoreVideo/CoreVideo.h>
#import <stdatomic.h>

// A held image may be older than its timestamp by the entire handoff.
// Present it once before anchoring the next sample to the current clock.
static void CCPMResumeFrame93(CMSampleBufferRef frame) {
    CFArrayRef flags=CMSampleBufferGetSampleAttachmentsArray(frame,true);
    if (flags && CFArrayGetCount(flags))
        CFDictionarySetValue((CFMutableDictionaryRef)CFArrayGetValueAtIndex(flags,0),
                             kCMSampleAttachmentKey_DisplayImmediately,kCFBooleanTrue);
}

@implementation CCPMFramePump {
    // Each owner shares a single serial queue across consecutive pump objects.
    // Stop is nonblocking. Old completion blocks have no route to a new sink.
    dispatch_queue_t _queue;
    atomic_bool _stopped;
    __weak AVSampleBufferDisplayLayer *_layer;
    void (^_event)(CCPMFramePump *,BOOL);
    double _started,_last;
    BOOL _shown;
    unsigned _submitted,_misses;
    BOOL _detached,_realign;
    id _held;
    double _heldPTS;
    CCPMSinkState _sink;

    // Worker only after start.
    AVURLAsset *_asset;
    AVAssetReader *_reader;
    AVAssetReaderTrackOutput *_output;
    double _offset,_duration,_period;
    BOOL _produced;
    CCPMFrameClock _clock;
}
- (instancetype)initWithURL:(NSURL *)url layer:(AVSampleBufferDisplayLayer *)layer
    queue:(dispatch_queue_t)queue offset:(double)seconds {
    if (!(self=[super init])) return nil;
    _url=url;_layer=layer;_queue=queue;_offset=seconds;_position=seconds;
    atomic_init(&_stopped,false);
    return self;
}
- (void)start:(void (^)(CCPMFramePump *,BOOL))event {
    _started=CACurrentMediaTime();_event=[event copy];
    dispatch_async(_queue,^{ [self decode]; });
}
- (void)stop {
    if (atomic_exchange(&_stopped,true)) return;
    _event=nil;_layer=nil;_held=nil;
    dispatch_async(_queue,^{
        [self->_reader cancelReading];
        self->_output=nil;self->_reader=nil;self->_asset=nil;
    });
}
- (void)setDetached:(BOOL)detached {
    if (atomic_load(&_stopped) || detached==_detached) return;
    _detached=detached;
    if (detached) { _realign=YES;return; }
    if (!_held) return;
    id frame=_held;_held=nil;
    [self submit:(__bridge CMSampleBufferRef)frame at:_heldPTS];
}
- (BOOL)stalled {
    if (_detached) return NO;
    double now=CACurrentMediaTime();
    return _last ? now-_last>1.65 : now-_started>3.;
}
- (BOOL)open:(double)offset {
    if (atomic_load(&_stopped)) return NO;
    if (!_asset) {
        _asset=[AVURLAsset URLAssetWithURL:_url options:nil];
        _duration=CMTimeGetSeconds(_asset.duration);
        if (!isfinite(_duration) || _duration<=0 || [_asset tracksWithMediaType:AVMediaTypeAudio].count ||
            [_asset tracksWithMediaType:AVMediaTypeVideo].count!=1) return NO;
    }
    AVAssetTrack *video=[_asset tracksWithMediaType:AVMediaTypeVideo].firstObject;
    if (!video || atomic_load(&_stopped)) return NO;
    float fps=video.nominalFrameRate;
    _period=fps>=1 && fps<=60?1./fps:1./30;
    _reader=[[AVAssetReader alloc] initWithAsset:_asset error:nil];
    if (!_reader) return NO;
    // Imports are already normalized for orientation. Native NV12 buffers go
    // straight to the compositor. No per-frame UIKit drawing or RGB conversion.
    NSDictionary *opts=@{(id)kCVPixelBufferPixelFormatTypeKey:@(kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange),
                         (id)kCVPixelBufferIOSurfacePropertiesKey:@{}};
    _output=[[AVAssetReaderTrackOutput alloc] initWithTrack:video outputSettings:opts];
    _output.alwaysCopiesSampleData=NO;
    if (![_reader canAddOutput:_output]) return NO;
    [_reader addOutput:_output];
    double t=CCPMBGResume(offset,_duration);
    if (t>0) _reader.timeRange=CMTimeRangeFromTimeToTime(CMTimeMakeWithSeconds(t,600),_asset.duration);
    _produced=NO;
    return !atomic_load(&_stopped) && [_reader startReading];
}
- (void)fail {
    dispatch_async(dispatch_get_main_queue(),^{
        if (atomic_load(&self->_stopped)) return;
        // A rejection may synchronously stop us and clear the owner block.
        void (^callback)(CCPMFramePump *,BOOL)=self->_event;
        if (callback) callback(self,NO);
    });
}
- (void)decode {
    @autoreleasepool {
        if (atomic_load(&_stopped)) return;
        CMSampleBufferRef frame=NULL;
        BOOL loop=NO;
        @try {
            if (!_reader && ![self open:_offset]) { [self fail];return; }
            frame=[_output copyNextSampleBuffer];
            if (!frame && _reader.status==AVAssetReaderStatusCompleted && (_produced || _offset>0)) {
                _reader=nil;_output=nil;_offset=0;loop=YES;
                if ([self open:0]) frame=[_output copyNextSampleBuffer];
            }
        } @catch (__unused NSException *err) { [self fail];return; }
        if (!frame) { [self fail];return; }
        if (atomic_load(&_stopped)) { CFRelease(frame);return; }
        _produced=YES;
        double pts=CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(frame));
        double dt=CMTimeGetSeconds(CMSampleBufferGetDuration(frame));
        double due=CCPMPlanFrame(&_clock,CACurrentMediaTime(),pts,dt>0?dt:_period,loop);
        // The display layer has no custom timebase, so output PTS uses
        // the same host clock as CACurrentMediaTime. Give the compositor
        // lead time instead of racing the main queue at each deadline.
        // The shallow wrapper retains the original NV12 pixel buffer.
        CMSampleBufferRef copy=NULL;
        CMSampleTimingInfo timing={CMSampleBufferGetDuration(frame),
            CMTimeMakeWithSeconds(due,1000000000),kCMTimeInvalid};
        OSStatus code=CMSampleBufferCreateCopyWithNewTiming(kCFAllocatorDefault,frame,1,&timing,&copy);
        BOOL timed=code==noErr && copy;
        if (!timed) code=CMSampleBufferCreateCopy(kCFAllocatorDefault,frame,&copy);
        CFRelease(frame);
        if (code!=noErr || !copy) { [self fail];return; }
        CFArrayRef flags=CMSampleBufferGetSampleAttachmentsArray(copy,true);
        if (!flags || !CFArrayGetCount(flags)) { CFRelease(copy);[self fail];return; }
        CFMutableDictionaryRef hints=(CFMutableDictionaryRef)CFArrayGetValueAtIndex(flags,0);
        if (timed) CFDictionaryRemoveValue(hints,kCMSampleAttachmentKey_DisplayImmediately);
        else CFDictionarySetValue(hints,kCMSampleAttachmentKey_DisplayImmediately,kCFBooleanTrue);
        // ARC releases the single pending frame even if the owner cancels.
        id owned=CFBridgingRelease(copy);
        dispatch_block_t delivery=^{
            if (atomic_load(&self->_stopped)) return;
            [self submit:(__bridge CMSampleBufferRef)owned at:pts];
        };
        double wait=(timed?CCPMSubmitAt93(due,_clock.period):due)-CACurrentMediaTime();
        if (wait<=.0005) dispatch_async(dispatch_get_main_queue(),delivery);
        else dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(wait*NSEC_PER_SEC)),
                            dispatch_get_main_queue(),delivery);
    }
}
- (void)submit:(CMSampleBufferRef)frame at:(double)pts {
    if (atomic_load(&_stopped)) return;
    if (_detached) {
        _held=(__bridge id)frame;_heldPTS=pts;
        return;
    }
    AVSampleBufferDisplayLayer *layer=_layer;
    if (!layer || !layer.superlayer) { [self fail];return; }
    double now=CACurrentMediaTime();
    BOOL bad=layer.status==AVQueuedSampleBufferRenderingStatusFailed || layer.requiresFlushToResumeDecoding;
    CCPMSinkAction action=CCPMSinkPlan(&_sink,now,bad,layer.readyForMoreMediaData);
    if (action==CCPMReplace) { [self fail];return; }
    if (action==CCPMFlush) [layer flush];
    BOOL sent=NO;
    if (action!=CCPMWait && layer.readyForMoreMediaData) {
        if (_misses || _realign || action==CCPMFlush) CCPMResumeFrame93(frame);
        [layer enqueueSampleBuffer:frame];
        sent=layer.status!=AVQueuedSampleBufferRenderingStatusFailed;
    }
    if (!sent) {
        // Backpressure must reach the decoder. Reuse the single pending
        // image instead of decoding and discarding each following frame.
        if (_misses>=18 || self.stalled) { [self fail];return; }
        double wait=CCPMWaitForSurface(_misses++);
        id pending=(__bridge id)frame;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(wait*NSEC_PER_SEC)),
                       dispatch_get_main_queue(),^{
            [self submit:(__bridge CMSampleBufferRef)pending at:pts];
        });
        return;
    }
    BOOL anchor=_misses || _realign || action==CCPMFlush;
    _misses=0;_realign=NO;
    _position=isfinite(pts)?fmax(0,pts):0;
    _last=now;
    if (!_shown && (++_submitted>=2 || layer.status==AVQueuedSampleBufferRenderingStatusRendering)) {
        _shown=YES;
        void (^callback)(CCPMFramePump *,BOOL)=_event;
        if (callback) callback(self,YES);
    }
    if (!atomic_load(&_stopped)) dispatch_async(_queue,^{
        if (anchor) self->_clock.due=now;
        [self decode];
    });
}
@end
