#import "AnimationRate93.h"
#import "VolumeDismiss.h"
#import "SliderTheme.h"
#import "VolumeHealth.h"
#import "VideoTintView.h"
#import "VolumeFace.h"
#import "VolumeVisual.h"
#import "PanelHealth.h"
#import "VideoImage.h"
#import "VideoPlan.h"
#import "VideoCadence119.h"
#import "MusicCover119.h"
#import "VideoLoop119.h"
#import "VideoExit116.h"
#import "VideoPanel117.h"
#import "VideoResources.h"
#import "PowerSync.h"
#import "VideoStatus.h"
#import "VideoSplitCache113.h"
#import "ConnectionVideo119.h"
#import "GroupAppearance.h"
#import "ModuleGlow.h"
#import <limits.h>
#import <stdatomic.h>
#import "VideoBackdrop.h"
#import "VideoStore.h"
#import "WideTrack.h"
#import "VideoTargets.h"
#import "Split.h"
#import <AVFoundation/AVFoundation.h>

static void schedule(void);
static void reconcile(void);
static BOOL configured,queued,busy,hasModules,nativeProgress;
static CCVTransition flow;
static __weak UIViewController *currentController;
static unsigned liveSurfaces;
static void finishHidden(void);
static __weak UIView *root,*musicCover119;
static NSMutableDictionary<NSString *,NSNumber *> *identifiers;
static NSString *choice[CCVCount];
static CCVMask sourceBit[CCVCount];
static BOOL tileRefreshPending;
static void reloadTiles(void);
static NSMapTable<UIView *,UIView *> *contents;
static __weak UIView *levelSliders[2];
static NSHashTable<UIView *> *volumeTracks;
static CCVolumeState volumeHealth;
static void reportVolume(CCVolumeState value) {
    if (volumeHealth==value) return;
    volumeHealth=value;
    CCVolumeWrite(value);
}
static CGFloat rawProgress;
static BOOL haveProgress;
static __weak UIView *moduleContents[CCVCount],*expandedContent,*orientationButton;
static __weak id expandedOwner;
static int expandedSlot;
static BOOL nativeSheet,sheetSettled;
static CGSize compactSize;
static dispatch_queue_t mediaQueue,panelQueue;
static CCPanelStatus health;
static CFTimeInterval pullStart;
// Settings diagnostics only. Serial snapshots keep rapid reopen events
// ordered without a notifyd round trip inside an appearance callback.
// Volume grants and visibility handoffs stay on their original paths.
static dispatch_queue_t statusQueue116(void) {
    static dispatch_queue_t queue;
    static dispatch_once_t once;
    dispatch_once(&once,^{
        queue=dispatch_queue_create("com.saoqiang.controllcenter.video.status",
            dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL,QOS_CLASS_UTILITY,0));
    });
    return queue;
}
static void publishHealth116(CCPanelStatus status) {
    dispatch_async(statusQueue116(),^{CCPanelWrite(status);});
}
static void publishCodes116(int page,uint64_t snapshot) {
    dispatch_async(statusQueue116(),^{CCVPublishCodes(page,snapshot);});
}
static void beginPanel(void) {
    pullStart=CACurrentMediaTime();
    health=(CCPanelStatus){CCPanelPreparing,0,false};
    publishHealth116(health);
}
static void reportPanel(CCPanelState state) {
    if (!pullStart || health.removed || health.state==state) return;
    if (state==CCPanelMovie && !health.ms)
        health.ms=MAX(1u,CCPanelMilliseconds(CACurrentMediaTime()-pullStart));
    health.state=state;
    publishHealth116(health);
}

// MediaRemoteUI can own the actual volume slider. Only SpringBoard knows
// when the panel closes. Pass visibility and a single decoder grant, never
// file paths, asset IDs, or user data across the process boundary.
#import <notify.h>
#define CCV_VOLUME_GRANT "com.saoqiang.controllcenter.volume.grant25"
#define CCV_VOLUME_NEED "com.saoqiang.controllcenter.volume.need25"
static BOOL remoteVolume,preferVolumeTile;
static uint64_t slotCodes[CCVPages112];
static BOOL splitVideo112,splitLayout118;
static NSDictionary<NSString *,NSNumber *> *splitProfiles113;
static CFTimeInterval exitHeartbeat113;
static unsigned openingStep113;
static NSDictionary<NSString *,NSNumber *> *deviceSlots112;
static void slotResult(int i,CCVSlotState result) {
    if (remoteVolume || i==0 || i==3) return;
    if ((unsigned)i>=CCVCount) return;
    int page=i/16;
    uint64_t next=CCVSetCode(slotCodes[page],i%16,result);
    if (slotCodes[page]==next) return;
    slotCodes[page]=next;publishCodes116(page,next);
}
static int outToken=-1,inToken=-1;
static unsigned lastPublished=UINT_MAX,peerState;
static CCVVolumeDismiss volumeExit;
static __weak UIView *heldVolume;
static CCVRoute volumeRoute;
static uint64_t routeTicket;
static BOOL retryTile,allowTile;
static void releaseVolumeExit(BOOL returning);
static void beginVolumeExit(void);
static void checkVolumeExit(void);
static void resetVolumeRoute(void) {
    volumeRoute=CCVNoTrack;routeTicket++;retryTile=allowTile=NO;
}
BOOL CCVHoldVolumeArtwork(UIView *track) {
    return volumeExit.held && track && (track==heldVolume || track==levelSliders[1]);
}

static void remoteRefresh(void);
static void publishVolume(unsigned value) {
    if (outToken<0 || value==lastPublished) return;
    if (notify_set_state(outToken,value)!=NOTIFY_STATUS_OK) return;
    lastPublished=value;
    notify_post(remoteVolume?CCV_VOLUME_NEED:CCV_VOLUME_GRANT);
}
static void installVolumeBridge(void) {
    if (inToken>=0) return;
    if (notify_register_check(remoteVolume?CCV_VOLUME_NEED:CCV_VOLUME_GRANT,&outToken)!=NOTIFY_STATUS_OK) {
        outToken=-1;return;
    }
    publishVolume(CCVRemoteOff);
    if (notify_register_dispatch(remoteVolume?CCV_VOLUME_GRANT:CCV_VOLUME_NEED,&inToken,
        dispatch_get_main_queue(),^(int token){
            uint64_t state=0;
            if (notify_get_state(token,&state)!=NOTIFY_STATUS_OK || state>(remoteVolume?CCVRemoteParked:CCVRemoteMovie)) state=0;
            peerState=(unsigned)state;
            if (remoteVolume) remoteRefresh(); else schedule();
        })!=NOTIFY_STATUS_OK) {
        notify_cancel(outToken);inToken=outToken=-1;lastPublished=UINT_MAX;return;
    }
    uint64_t state=0;
    if (notify_get_state(inToken,&state)==NOTIFY_STATUS_OK && state<=CCVRemoteMovie) peerState=(unsigned)state;
}

// Decode small posters off the interaction path. Cache one entry per
// selected ID. No picker, file enumeration or AV export runs in SpringBoard.
@interface CCVClip : NSObject
@property(nonatomic,strong) id thumbnail,poster;
@property(nonatomic) CGSize videoSize119;
@property(nonatomic,strong) id landingFrame119;
@property(nonatomic,weak) AVURLAsset *landingAsset119;
@property(nonatomic,strong) AVURLAsset *asset;
@property(nonatomic,strong) NSURL *movieURL,*originalURL;
@property(nonatomic) BOOL compact,prefersOriginal;
@property(atomic) BOOL retired;
@property(nonatomic) unsigned retries;
@property(nonatomic) BOOL loaded,large,failed,preparing,expectedMovie;
@end
@implementation CCVClip
@end
static BOOL memoryPressure,trimPending;
static NSUInteger idleTicket;
static NSMutableDictionary<NSString *,CCVClip *> *clips;
// Only the main thread owns clips. Queued workers can check this counter
// before file access, even when the same asset is selected again after OFF.
static atomic_uint_fast64_t mediaEpoch;
static void discardClips(void) {
    atomic_fetch_add(&mediaEpoch,1);
    [clips removeAllObjects];
}
static void prepareAsset(NSString *key,CCVClip *clip);
// Selective trims never invalidate the global epoch. The other readers,
// including a shared clip, retain their own work and playback timeline.
static void retireClip(NSString *key) {
    CCVClip *old=clips[key];
    if (!old) return;
    old.retired=YES;
    old.poster=nil;old.thumbnail=nil;old.asset=nil;
    [clips removeObjectForKey:key];
}
static void trimSources(CCVMask keep) {
    for (int i=0;i<CCVCount;i++)
        if (choice[i] && sourceBit[i]==CCVBit(i) && !(keep&sourceBit[i])) retireClip(choice[i]);
}
// Keep a fast close/reopen free of new disk I/O. One delayed check after a
// long close drops surplus optional posters. Do not touch a subsequent pull.
static void trimAfterIdle(void) {
    NSUInteger ticket=++idleTicket;
    if (remoteVolume || !clips.count) return;
    BOOL secondary=NO;
    for (int i=4;i<CCVCount;i++) if (sourceBit[i]==CCVBit(i)) {secondary=YES;break;}
    if (!secondary) return;
    uint64_t generation=flow.generation;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,20*NSEC_PER_SEC),dispatch_get_main_queue(),^{
        if (ticket!=idleTicket || generation!=flow.generation || flow.phase!=CCVHidden || !configured) return;
        size_t cost[CCVCount]={0};
        for (int i=4;i<CCVCount;i++) if (choice[i] && sourceBit[i]==CCVBit(i)) {
            CGImageRef image=(__bridge CGImageRef)clips[choice[i]].thumbnail;
            if (image) cost[i]=CGImageGetBytesPerRow(image)*CGImageGetHeight(image);
        }
        trimSources(CCVIdleSources(sourceBit,cost,8u*1024*1024));
    });
}

static void prepare(NSString *key,BOOL large) {
    if (!key) return;
    CCVClip *clip=clips[key];
    NSNumber *profile=splitProfiles113[key];
    unsigned columns=profile.unsignedIntValue;
    BOOL isVolume=[key isEqual:choice[3]],shared=NO;
    if (isVolume) for (int i=0;i<CCVCount;i++) if (i!=3 && [key isEqual:choice[i]]) {shared=YES;break;}
    NSProcessInfo *power=NSProcessInfo.processInfo;
    BOOL saving=power.lowPowerModeEnabled,hot=power.thermalState>=NSProcessInfoThermalStateSerious;
    BOOL full=CCVVolumeOriginal(isVolume,shared,saving,hot) ||
        CCVConnectionOriginal([key isEqual:choice[1]],remoteVolume,saving,hot);
    // Do not replace a shared stream or change resolution during a drag.
    if (clip && (!large || clip.large) && (!clip.loaded || clip.thumbnail) &&
        (clip.large || full==clip.prefersOriginal || flow.phase!=CCVHidden)) return;
    NSString *dir=CCVDirectory(key);
    if (!dir) return;
    if (clip) retireClip(key);
    clip=[CCVClip new];clip.large=large;clip.prefersOriginal=full;clips[key]=clip;
    // Do not queue the full-screen poster behind the other fourteen slots.
    // Publish a decoded thumbnail first, then refine it. The reader may
    // start as soon as metadata and a visible target are both available.
    NSUInteger posterEdge=power.physicalMemory>=5ULL*1024*1024*1024?960:768;
    if (profile) posterEdge=columns==1?360:540;
    uint64_t epoch=atomic_load(&mediaEpoch);
    dispatch_block_t load=^{
        if (clip.retired) return;
        @autoreleasepool {
            if (epoch!=atomic_load(&mediaEpoch)) return;
            NSURL *posterURL=CCVURL(dir,@"poster.jpg");
            // Use the poster directly on modules, not an enlarged JPEG thumbnail.
            // Keep the fast thumbnail path for the full-screen reveal.
            id thumb=full?CCVDecodeImage(posterURL,1280):large?nil:CCVDecodeImage(posterURL,posterEdge);
            if (!thumb && epoch==atomic_load(&mediaEpoch)) thumb=CCVDecodeImage(CCVURL(dir,@"thumb.jpg"),360);
            if (!thumb && epoch==atomic_load(&mediaEpoch)) thumb=CCVDecodeImage(posterURL,360);
            if (epoch!=atomic_load(&mediaEpoch)) return;
            NSURL *url=CCVURL(dir,@"clip.mp4");
            NSFileManager *fm=NSFileManager.defaultManager;
            BOOL movie=thumb && [fm isReadableFileAtPath:url.path] &&
                [fm attributesOfItemAtPath:url.path error:nil].fileSize>0;
            NSURL *proxy=movie && columns?CCVCheckedTile(dir,CCVCacheName113(columns)):nil;
            if (!proxy && movie && !large && !full) proxy=CCVPlaybackTile(dir);
            BOOL expected=movie;
            if (!movie) {
                id flag=[NSDictionary dictionaryWithContentsOfURL:CCVURL(dir,@"info.plist")][@"movie"];
                expected=[flag isKindOfClass:NSNumber.class] && [flag boolValue];
            }
            dispatch_async(dispatch_get_main_queue(),^{
                if (clips[key]!=clip) return;
                clip.thumbnail=thumb;clip.expectedMovie=expected;
                clip.originalURL=movie?url:nil;
                clip.movieURL=proxy ?: clip.originalURL;
                clip.loaded=YES;
                if (movie && !memoryPressure && (profile || [key isEqual:choice[0]] || [key isEqual:choice[1]] ||
                    [key isEqual:choice[2]] || [key isEqual:choice[3]]))
                    prepareAsset(key,clip);
                if (remoteVolume) remoteRefresh();
                schedule();
            });
            if (clip.retired) return;
            if (large && thumb) {
                if (epoch!=atomic_load(&mediaEpoch)) return;
                id full=CCVDecodeImage(posterURL,2048);
                if (full) dispatch_async(dispatch_get_main_queue(),^{
                    if (clips[key]!=clip || !clip.large || ![key isEqual:choice[0]]) return;
                    clip.poster=full;
                    schedule();
                });
            }
        }
    };
    if (large) dispatch_async(panelQueue,load);
    else dispatch_async(mediaQueue,load);
}
// Cache track metadata without decoding video frames while hidden.
// A finished asset load can populate its cache, never revive a view.
static void prepareAsset(NSString *key,CCVClip *clip) {
    NSURL *url=clip.movieURL;
    if (clip.preparing || clip.asset || !url || clip.failed) return;
    clip.preparing=YES;
    uint64_t epoch=atomic_load(&mediaEpoch);
    dispatch_async(clip.large?dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0):mediaQueue,^{
        if (epoch!=atomic_load(&mediaEpoch)) return;
        AVURLAsset *asset=clip.retired?nil:[AVURLAsset URLAssetWithURL:url options:nil];
        if (!asset) {
            if (!clip.retired) dispatch_async(dispatch_get_main_queue(),^{
                if (clips[key]!=clip || ![clip.movieURL isEqual:url]) return;
                clip.preparing=NO;clip.failed=YES;
                if (remoteVolume) remoteRefresh();
                schedule();
            });
            return;
        }
        NSArray *keys=@[@"playable",@"duration",@"tracks"];
        [asset loadValuesAsynchronouslyForKeys:keys completionHandler:^{
            if (epoch!=atomic_load(&mediaEpoch) || clip.retired) return;
            BOOL valid=YES;
            for (NSString *k in keys) {
                if ([asset statusOfValueForKey:k error:nil]!=AVKeyValueStatusLoaded) {valid=NO;break;}
            }
            valid=valid && asset.playable && CMTIME_IS_NUMERIC(asset.duration) &&
                CMTimeGetSeconds(asset.duration)>0 && [asset tracksWithMediaType:AVMediaTypeVideo].count &&
                ![asset tracksWithMediaType:AVMediaTypeAudio].count;
            AVAssetTrack *track=valid?[asset tracksWithMediaType:AVMediaTypeVideo].firstObject:nil;
            CGSize size=track.naturalSize;
            BOOL compact=valid && CCVCompactTrack(size.width,size.height,track.nominalFrameRate);
            dispatch_async(dispatch_get_main_queue(),^{
                if (clips[key]!=clip || ![clip.movieURL isEqual:url]) return;
                clip.preparing=NO;
                if ((!compact || !valid) && ![url isEqual:clip.originalURL]) {
                    clip.movieURL=clip.originalURL;
                    prepareAsset(key,clip);return;
                }
                clip.compact=compact;
                if (valid) {clip.asset=asset;clip.videoSize119=size;}
                else clip.failed=YES;
                if (remoteVolume) remoteRefresh();
                schedule();
                if (tileRefreshPending && flow.phase==CCVHidden && splitProfiles113[key]) reloadTiles();
            });
        }];
    });
}
// One video track and one pending frame per distinct movie. No sound
// session, audio renderer, queue player or background playback request.
#import <CoreVideo/CoreVideo.h>
#import "VideoGeometry.h"
@interface CCVStream : NSObject {
    dispatch_queue_t _worker;
    AVAssetReader *_reader;
    AVAssetReaderTrackOutput *_output;
    CMTime _resume119;
    atomic_bool _stopped;
    atomic_uint _ceiling;
    double _origin,_lastPTS,_lastDeadline,_hold,_rate;
    CCVLoopClock114 _admission;
    CCVPhaseClock119 _presentation119;
    CCVLoopStore119 *_loop119;
    BOOL _considerLoop119,_replaying119;
    BOOL _hadFrames,_parked;
    unsigned _delivered;
    uint64_t _probe;
}
@property(nonatomic,strong) AVURLAsset *asset;
- (instancetype)initWithAsset:(AVURLAsset *)asset landing119:(id)frame;
- (void)stop;
- (void)resumeIfParked;
- (void)checkProgressOnce;
- (void)fail;
- (void)setOutputRate:(unsigned)rate;
- (void)shedLoop119;
@property(nonatomic) CCVMask sinks;
@property(nonatomic,strong) id connectionSample118;
@end
static NSMutableDictionary<NSString *,CCVStream *> *streams;
static char scrollContext;
@interface CCVSurface : NSObject
@property(nonatomic,strong) CALayer *base,*shade;
@property(nonatomic,strong) CAShapeLayer *connectionMask;
@property(nonatomic,strong) CCVTileTint *tint;
@property(nonatomic,strong) CALayer *meter;
@property(nonatomic,weak) UIView *meterFill;
@property(nonatomic) BOOL meterExpanded;
- (void)clearMeter;
- (void)updateMeter:(double)value scale:(double)scale;
@property(nonatomic) BOOL movie;
@property(nonatomic,weak) UIView *readoutTrack;
@property(nonatomic,strong) AVSampleBufferDisplayLayer *video;
@property(nonatomic,weak) UIView *host,*dimmed,*anchor,*backing;
@property(nonatomic,strong) UIView *cover;
@property(nonatomic,strong) CCPVolumeFace *volumeFace;
@property(nonatomic,strong) id volumePoster;
@property(nonatomic) BOOL volumeLive;
- (void)removeFace;
@property(nonatomic,copy) NSString *key;
@property(nonatomic,strong) CCVStream *stream;
@property(nonatomic) CGFloat savedAlpha,appliedAlpha;
@property(nonatomic) BOOL blended,submitted,compactVideo,replacedLayer;
@property(nonatomic) unsigned slot,frames;
@property(nonatomic) double blockedAt,lastFlush;
- (void)dim:(UIView *)fill to:(CGFloat)alpha;
- (void)bind:(CCVStream *)stream;
- (void)bind:(CCVStream *)stream landing119:(id)frame;
- (void)detach;
@end
static CCVSurface *surfaces[CCVCount];
// A detached split button has no reader while its sheet is expanded. Only
// its last presented sample can survive the transfer, once per distinct
// clip (six at most). One shared deadline owns no clip, sample or reader.
static CFTimeInterval landingUntil119;
static BOOL landingCheck119;
static void dropLandings119(void) {
    if (!landingUntil119) return;
    landingUntil119=0;
    for (CCVClip *clip in clips.objectEnumerator) clip.landingFrame119=nil;
}
static void expireLandings119(void) {
    CFTimeInterval remaining=landingUntil119-CACurrentMediaTime();
    if (remaining<=0) {landingCheck119=NO;dropLandings119();return;}
    landingCheck119=YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(remaining*NSEC_PER_SEC)),
                   dispatch_get_main_queue(),^{ expireLandings119(); });
}
static void keepLanding119(void) {
    landingUntil119=CACurrentMediaTime()+15.;
    if (!landingCheck119) expireLandings119();
}
static CGSize frameSize119(CMSampleBufferRef sample) {
    CMFormatDescriptionRef format=sample?CMSampleBufferGetFormatDescription(sample):NULL;
    return format && CMFormatDescriptionGetMediaType(format)==kCMMediaType_Video ?
        CMVideoFormatDescriptionGetPresentationDimensions(format,true,true):CGSizeZero;
}
static BOOL holdable119(CMSampleBufferRef sample) {
    CVPixelBufferRef image=CMSampleBufferGetImageBuffer(sample);
    if (!image) return NO;
    size_t bytes=CVPixelBufferGetDataSize(image);
    if (!bytes && CVPixelBufferGetPlaneCount(image)==2) {
        // An IOSurface backed by separate planes need not be contiguous.
        for (size_t i=0;i<2;i++) {
            size_t row=CVPixelBufferGetBytesPerRowOfPlane(image,i);
            size_t lines=CVPixelBufferGetHeightOfPlane(image,i);
            if (!row || !lines || row>((2u<<20)-bytes)/lines) return NO;
            bytes+=row*lines;
        }
    }
    return CCVCanHold119(CVPixelBufferGetWidth(image),CVPixelBufferGetHeight(image),bytes);
}
// Never read from disk, capture UIKit, or open a decoder for a transition.
// A copy starts with the cached poster and, when available, the most recent
// uncompressed frame from the same source. It follows subsequent deliveries.
@interface CCVConnectionCopy : NSObject
@property(nonatomic,strong) CALayer *base;
@property(nonatomic,strong) AVSampleBufferDisplayLayer *display;
@property(nonatomic,copy) NSString *key;
@property(nonatomic) int slot;
@end
@implementation CCVConnectionCopy
@end
static __weak UIView *connectionPanel118;
static NSMutableArray<CCVConnectionCopy *> *connectionCopies118;

static id landingFor119(CCVClip *clip,int slot) {
    if (!CCVIsSplit112(slot) || memoryPressure || !clip.landingFrame119) return nil;
    return clip.asset && !clip.failed && clip.landingAsset119==clip.asset ? clip.landingFrame119:nil;
}

void CCVEndConnection118(UIView *panel) {
    if (panel && panel!=connectionPanel118) return;
    for (CCVConnectionCopy *copy in connectionCopies118) {
        [copy.base removeFromSuperlayer];
        [copy.base removeAllAnimations];
    }
    connectionCopies118=nil;
    connectionPanel118=nil;
}
BOOL CCVBeginConnection118(UIView *panel) {
    if (!panel || !NSThread.isMainThread || remoteVolume || !configured || !splitLayout118 ||
        !CCVCanLayout(flow) || panel.window!=root.window || !root.window ||
        (!choice[1] && !splitVideo112)) return NO;
    CCVEndConnection118(nil);
    connectionPanel118=panel;
    connectionCopies118=[NSMutableArray array];
    return splitVideo112;
}
static void submitCopy118(CCVConnectionCopy *copy,CMSampleBufferRef sample) {
    AVSampleBufferDisplayLayer *layer=copy.display;
    if (!sample || !layer || !copy.base.superlayer) return;
    if (layer.requiresFlushToResumeDecoding || layer.status==AVQueuedSampleBufferRenderingStatusFailed)
        [layer flush];
    if (!layer.readyForMoreMediaData) return;
    [layer enqueueSampleBuffer:sample];
    if (CCVIsSplit112(copy.slot) && !memoryPressure && layer.status!=AVQueuedSampleBufferRenderingStatusFailed) {
        NSString *key=copy.key;
        CCVClip *clip=clips[key];
        if (!clip.asset || clip.failed || !holdable119(sample)) return;
        clip.landingFrame119=(__bridge id)sample;
        clip.landingAsset119=clip.asset;
        keepLanding119();
    }
}
CALayer *CCVConnectionCopy118(UIView *panel,UIView *host,int kind) {
    if (!panel || panel!=connectionPanel118 || host.window!=panel.window || !panel.window) return nil;
    int slot=kind==-1?1:CCVConnectionSource118(splitVideo112,kind);
    if (slot<0 || !choice[slot]) return nil;
    NSString *key=choice[slot];
    CCVClip *clip=clips[key];
    CGImageRef image=(__bridge CGImageRef)clip.thumbnail;
    if (!image) return nil;
    CGFloat w=CGImageGetWidth(image),h=CGImageGetHeight(image);
    if (!(w>0 && h>0)) return nil;
    BOOL movie=clip.movieURL && !clip.failed;
    CCVStream *stream=streams[key];
    id seed=(stream.asset==clip.asset?stream.connectionSample118:nil) ?: landingFor119(clip,slot);
    CGSize pixels=frameSize119((__bridge CMSampleBufferRef)seed);
    CGSize track=clip.videoSize119;
    CCVSource119 size=CCVFlightSource119((CCVSource119){w,h},
        (CCVSource119){pixels.width,pixels.height},(CCVSource119){track.width,track.height},
        movie && !memoryPressure && (seed || stream));
    CCVConnectionCopy *copy=[CCVConnectionCopy new];
    copy.key=key;copy.slot=slot;
    CALayer *base=copy.base=[CALayer layer];
    base.name=@"CCPConnectionFlight118";
    base.bounds=CGRectMake(0,0,size.width,size.height);
    base.opacity=movie?1.f:.84f;
    base.contents=clip.thumbnail;
    base.contentsGravity=kCAGravityResizeAspectFill;
    if (movie && !memoryPressure) {
        AVSampleBufferDisplayLayer *display=copy.display=[AVSampleBufferDisplayLayer layer];
        display.preventsDisplaySleepDuringVideoPlayback=NO;
        display.videoGravity=AVLayerVideoGravityResizeAspectFill;
        display.frame=base.bounds;
        [base addSublayer:display];
    }
    CALayer *shade=[CALayer layer];
    shade.frame=base.bounds;
    shade.backgroundColor=UIColor.blackColor.CGColor;
    shade.opacity=movie?(slot==1?.085f:.26f):.28f;
    [base addSublayer:shade];
    [host.layer insertSublayer:base atIndex:0];
    [connectionCopies118 addObject:copy];
    submitCopy118(copy,(__bridge CMSampleBufferRef)seed);
    return base;
}
static void deliverConnection118(CCVStream *stream,CMSampleBufferRef sample) {
    if (memoryPressure) {stream.connectionSample118=nil;return;}
    if (splitLayout118 && (stream.sinks&(CCVBit(1)|CCVSplitMask113())))
        stream.connectionSample118=(__bridge id)sample;
    else if (stream.connectionSample118) stream.connectionSample118=nil;
    for (CCVConnectionCopy *copy in connectionCopies118) {
        NSString *key=copy.key;
        if (streams[copy.key]==stream && [key isEqual:choice[copy.slot]] && clips[key].asset==stream.asset)
            submitCopy118(copy,sample);
    }
}

static NSMutableArray<CCVSurface *> *moreActivities;
// Keep the existing volume owner, its actual meter and its single glyph.
// Do not replace it with the fallback output level while dismissing.
static void beginVolumeExit(void) {
    CCVSurface *s=surfaces[3];
    if (remoteVolume || !CCVHoldVolume(&volumeExit,flow.phase,choice[3]!=nil,
        nativeSheet || expandedSlot,s.host.window && !s.base.hidden,lastPublished)) return;
    heldVolume=levelSliders[1];
    s.volumeFace.holdPresentation=YES;
    if (volumeExit.resumeGrant) publishVolume(CCVRemoteParked);
}
static void releaseVolumeExit(BOOL returning) {
    if (!volumeExit.held) return;
    UIView *v=heldVolume;
    unsigned grant=CCVReleaseVolume(&volumeExit,returning);
    heldVolume=nil;
    CCPVolumeFace *face=surfaces[3].volumeFace;
    face.holdPresentation=NO;
    if (!remoteVolume && lastPublished==CCVRemoteParked) publishVolume(grant);
    if (returning) {
        // Preserve the previous owner while an interrupted swipe reconnects.
        // A pre-swipe fallback timer cannot authorize an immediate switch.
        ++routeTicket;retryTile=allowTile=NO;
        [v setNeedsLayout];
        [levelSliders[1] setNeedsLayout];
        if (face && face.window) [face refreshArtwork];
        // A theme edit or system volume change may have arrived during
        // the swipe. Rebind the active track on the next ordinary layout.
        if (v.window) CCRefreshThemeView(v);
        schedule();
    }
}


static void trimActivities(NSUInteger count);
// A system tile, its content container and the real module can animate
// independently. Resolve two separate paths during layout. Never search
// for views on a movie frame or sample our own video as the signal.
static __weak UIView *panelWitness[2],*panelContent[2],*panelAnim[2];
static __weak UIView *panelGrid;

static __weak CCVStream *panelClock;
static CADisplayLink *motionLink;
static CFTimeInterval motionUntil;
static BOOL awaitingDismissal;
static CCVFadeHistory panelHistory;
static CCVPanel117 panelExit;
static void sampleMotion(BOOL animated);
static void invalidateFocus(void);
static UIView *findContent(UIView *v,int depth);
static CGFloat visualAlpha(UIView *v) {
    if (!v || v.hidden) return 0;
    CALayer *p=v.layer.presentationLayer;
    return p?p.opacity:v.layer.opacity;
}
static CGFloat visualSignal(UIView *v,BOOL wrapper) {
    if (v.hidden) return 0;
    CALayer *l=v.layer,*p=l.presentationLayer ?: l;
    CATransform3D m=p.transform;
    // Only a transient contraction from a normal, unscaled layout counts.
    // Fixed scaling from the theme or a 2x3 group is not a dismissal.
    CGFloat scale=1;
    if ((wrapper || (p!=l && CATransform3DIsIdentity(l.transform))) && CATransform3DIsAffine(m))
        scale=sqrt(fabs(m.m11*m.m22-m.m12*m.m21));
    // Look for a translation relative to this view's final position.
    // Scrolling changes bounds.origin, not position. Avoid interpreting
    // a normal scroll as a dismissal of Control Center.
    CGFloat visibility=1;
    if (p!=l && l.bounds.size.height>=24 && l.bounds.size.width>=24) {
        CGFloat dy=fabs(p.position.y-l.position.y)/l.bounds.size.height;
        CGFloat dx=fabs(p.position.x-l.position.x)/l.bounds.size.width;
        visibility=CCVProgress(2.-MAX(dx,dy));
    }
    return CCVControlSignal(p.opacity,scale,visibility);
}
static CGFloat tileSignal(int i,UIView *grid) {
    UIView *tile=panelWitness[i],*inner=panelContent[i];
    if (!tile || tile.superview!=grid) return NAN;
    CGFloat value=visualSignal(tile,NO);
    if (!inner || inner==tile || ![inner isDescendantOfView:tile]) return value;
    // An inner view that is normally hidden (e.g. the other state of
    // a toggle) was never selected as a witness.
    UIView *motion=panelAnim[i];
    for (UIView *v=inner;v && v!=tile;v=v.superview) value*=visualSignal(v,v==motion);
    return value;
}
static CGFloat gridOpacity(void) {
    UIView *grid=panelGrid,*stop=surfaces[0].cover.superview;
    if (!grid || !stop || !grid.window || grid.window!=stop.window) return 1;
    CGFloat common=1;
    for (UIView *v=grid;v && v!=stop;v=v.superview) common*=visualSignal(v,NO);
    return CCVGridSignal(common,tileSignal(0,grid),tileSignal(1,grid),nativeSheet);
}
static void rememberPanel(UIView *grid) {
    if (panelGrid==grid && panelWitness[0].superview==grid && panelWitness[1].superview==grid &&
        !panelWitness[0].hidden && !panelWitness[1].hidden &&
        panelContent[0] && panelContent[1] &&
        [panelContent[0] isDescendantOfView:panelWitness[0]] &&
        [panelContent[1] isDescendantOfView:panelWitness[1]]) return;
    panelGrid=grid;panelWitness[0]=panelWitness[1]=panelContent[0]=panelContent[1]=nil;
    Class cls=objc_lookUpClass("CCUIContentModuleContainerView");
    // First visible row and the middle of the screen cover the
    // staggered fade without reacting to just one row changing state.
    CGRect viewport=[root convertRect:root.bounds toView:grid];
    CGFloat first=CGFLOAT_MAX,middle=CGFLOAT_MAX;
    for (UIView *view in grid.subviews) {
        if (![view isKindOfClass:cls] || view.hidden ||
            view.bounds.size.height<24 || view.bounds.size.width<24 || CCPGroupedView(view)) continue;
        UIView *candidate=view;CGRect rect=view.frame;
        if (!CGRectIntersectsRect(viewport,rect)) continue;
        CGFloat y=CGRectGetMidY(rect);
        if (y<first) {
            UIView *old=panelWitness[0];panelWitness[0]=view;first=y;
            if (!old) continue;
            candidate=old;y=CGRectGetMidY(old.frame);
        }
        CGFloat distance=fabs(y-CGRectGetMidY(viewport));
        if (distance<middle) {middle=distance;panelWitness[1]=candidate;}
    }
    for (int i=0;i<2;i++) {
        UIView *tile=panelWitness[i];
        UIView *wrapper=CCPAnimationHost(tile);
        panelAnim[i]=wrapper;
        if (!tile) continue;
        UIView *content=findContent(tile,0);
        if (!content || (wrapper && ![content isDescendantOfView:wrapper])) content=wrapper;
        if (content && content!=wrapper && content.subviews.count==1) {
            UIView *v=content.subviews.firstObject;
            if (!v.hidden && v.alpha>.9 && CCVMatches(content.bounds.size.width,content.bounds.size.height,
                v.bounds.size.width,v.bounds.size.height)) content=v;
        }
        panelContent[i]=content ?: tile;
    }
}
static void updatePanel(BOOL returning) {
    CCVSurface *s=surfaces[0];
    if (!s.cover.superview || flow.phase==CCVHidden) return;
    BOOL expanded=nativeSheet || expandedSlot;
    double now=CACurrentMediaTime();
    if (panelExit.committed && panelExit.last==0 && s.base.opacity==0 && !returning && !expanded) return;
    BOOL observe=!expanded && !returning && flow.phase!=CCVOpening && (panelClock || motionLink);
    CGFloat measured=observe?gridOpacity():1;
    BOOL falling=panelHistory.seen && measured<panelHistory.last-.01;
    BOOL interactive=flow.phase==CCVClosing && currentController.transitionCoordinator.isInteractive;
    CCVPhase samplePhase=interactive?CCVPresented:flow.phase;
    CGFloat prior=panelHistory.seen?panelHistory.last:1;
    CGFloat desired=CCVPanelSignal(&panelHistory,samplePhase,measured,now,expanded,returning);
    if ((samplePhase==CCVPresented && !nativeProgress && (returning || prior!=desired)) ||
        (samplePhase==CCVClosing && prior>.13 && desired<=.13))
        CCPGlowGridVisibility(currentController,desired);
    if (motionLink && panelHistory.until>motionUntil && flow.phase==CCVPresented &&
        (awaitingDismissal || !panelClock)) motionUntil=panelHistory.until;
    // A movie can notice the start of a system-driven animation before
    // the appearance callbacks arrive. Sample only that short transition.
    if (!motionLink && falling && flow.phase==CCVPresented && !expanded) sampleMotion(YES);
    // The glow's history can contain a reset guard from an earlier row.
    // Do not feed it back into the wallpaper, including on the first pull.
    CGFloat opacity=returning?1:CCVFrame117(&panelExit,flow.phase,expanded,observe?measured:NAN,now);
    if (fabs(s.base.opacity-opacity)>.002 || (!opacity && s.base.opacity)) {
        [CATransaction begin];[CATransaction setDisableActions:YES];
        s.base.opacity=opacity;
        [CATransaction commit];
    }
}
static void followPanel(void) { updatePanel(NO); }
static void renderSample(CCVSurface *s,CCVStream *stream,CMSampleBufferRef sample) {
    if (!s || s.stream!=stream || s.base.hidden || !s.host.window) return;
    // Still decode the one next frame so a cancelled swipe can resume,
    // but skip compositing an invisible wallpaper during the hidden tail.
    if (s==surfaces[0] && flow.phase!=CCVOpening &&
        (s.base.opacity<=.001 || !s.cover.superview || visualAlpha(s.cover)<=.001)) return;
    AVSampleBufferDisplayLayer *layer=s.video;
    if (!layer) return;
    BOOL failed=layer.status==AVQueuedSampleBufferRenderingStatusFailed;
    BOOL needsFlush=layer.requiresFlushToResumeDecoding;
    if (failed || needsFlush || !layer.readyForMoreMediaData) {
        double now=CACurrentMediaTime();
        if (!s.blockedAt) s.blockedAt=now;
        if (!CCVRetryLayer(failed,needsFlush,now-s.blockedAt,now-s.lastFlush)) return;
        // Every sample is an uncompressed frame. Recover this sink only.
        if (!s.replacedLayer && s.lastFlush && now-s.lastFlush<1.6) {
            // A second rapid fault after a flush can indicate a detached
            // render target. Only this view gets a replacement layer.
            [CATransaction begin];[CATransaction setDisableActions:YES];
            [s bind:nil];[s bind:stream];
            [CATransaction commit];
            layer=s.video;s.replacedLayer=YES;
        } else [layer flush];
        s.lastFlush=now;s.blockedAt=0;
        s.frames=0;s.submitted=NO;
        slotResult(s.slot,CCVBlocked);
        if (s==surfaces[3]) reportVolume(CCVolumePreparing);
        if (!layer.readyForMoreMediaData) return;
    }
    if (s.blockedAt) s.blockedAt=0;
    {
        [layer enqueueSampleBuffer:sample];
        if (s.frames<2 && layer.status!=AVQueuedSampleBufferRenderingStatusFailed) {
            if (!s.frames && !connectionCopies118 && CCVIsSplit112(s.slot) && s.key)
                clips[s.key].landingFrame119=nil;
            s.frames++;
            if (s.frames==2) slotResult(s.slot,s.compactVideo?CCVSmallFrames:CCVFullFrames);
        }
        if (s==surfaces[0] && !s.submitted && layer.status!=AVQueuedSampleBufferRenderingStatusFailed) {
            s.submitted=YES;
            reportPanel(CCPanelMovie);
        }
        if ((s==surfaces[3] || s.movie) && !s.volumeLive &&
            CCVVolumeLive(layer.status==AVQueuedSampleBufferRenderingStatusRendering,
                          layer.status==AVQueuedSampleBufferRenderingStatusFailed,s.frames)) {
            // Never composite a stationary subject beneath a moving one.
            [CATransaction begin];[CATransaction setDisableActions:YES];
            s.volumeLive=YES;s.base.contents=nil;
            [CATransaction commit];
        }
        if (s==surfaces[3] && !s.submitted && layer.status!=AVQueuedSampleBufferRenderingStatusFailed) {
            s.submitted=YES;
            reportVolume(s.blended?CCVolumeBlend:remoteVolume?CCVolumeService:
                CCWideFillView(s.host)?CCVolumeWide:CCVolumeNative);
        }
    }
}

@implementation CCVStream
- (instancetype)initWithAsset:(AVURLAsset *)asset landing119:(id)frame {
    if ((self=[super init])) {
        atomic_init(&_stopped,false);atomic_init(&_ceiling,30);
        _asset=asset;
        NSString *leaf=asset.URL.lastPathComponent;
        _considerLoop119=!memoryPressure && ([leaf isEqual:CCVSmall113] || [leaf isEqual:CCVWide113]);
        _resume119=frame?CMSampleBufferGetPresentationTimeStamp((__bridge CMSampleBufferRef)frame):kCMTimeInvalid;
        _worker=dispatch_queue_create("com.saoqiang.ccplus.video",
            dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL,QOS_CLASS_USER_INITIATED,0));
        dispatch_async(_worker,^{ [self readFrame]; });
    }
    return self;
}
- (void)setOutputRate:(unsigned)rate {
    atomic_store_explicit(&_ceiling,rate,memory_order_relaxed);
}
// One main-queue check per start or disruptive event. No polling while
// playing or while hidden. Worker reads never wait on a main-thread lock.
- (void)checkProgressOnce {
    unsigned before=_delivered;
    uint64_t probe=++_probe,ticket=flow.generation;
    __weak CCVStream *weakSelf=self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,1800*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
        CCVStream *s=weakSelf;
        if (!s || s->_probe!=probe || atomic_load(&s->_stopped)) return;
        if (CCVReaderSilent(flow,ticket,s->_parked,before,s->_delivered,
                s.sinks && root.window && !root.window.hidden && !root.hidden)) [s fail];
    });
}
- (void)resumeIfParked {
    // _parked is owned solely by the main queue, unlike _stopped.
    BOOL onExit=flow.phase==CCVClosing && !memoryPressure &&
        ((splitVideo112 && (self.sinks&CCVSplitMask113())) ||
         ((self.sinks&CCVBit(0)) && panelExit.tracking && !panelExit.committed &&
          surfaces[0].base.opacity>.01 && surfaces[0].cover.alpha>.01));
    if (!_parked || atomic_load(&_stopped) || (!CCVCanLayout(flow) && !onExit)) return;
    _parked=NO;
    dispatch_async(_worker,^{ [self readFrame]; });
}
- (void)stop {
    if (atomic_exchange(&_stopped,true)) return;
    self.connectionSample118=nil;
    dispatch_async(_worker,^{
        [self->_reader cancelReading];self->_output=nil;self->_reader=nil;
        self->_loop119=nil;
    });
}
- (BOOL)openTrack {
    AVAssetTrack *track=[_asset tracksWithMediaType:AVMediaTypeVideo].firstObject;
    if (!track) return NO;
    _rate=track.nominalFrameRate;
    _reader=[[AVAssetReader alloc] initWithAsset:_asset error:nil];
    if (!_reader) return NO;
    NSDictionary *options=@{(id)kCVPixelBufferPixelFormatTypeKey:@(kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange),
                            (id)kCVPixelBufferIOSurfacePropertiesKey:@{}};
    _output=[[AVAssetReaderTrackOutput alloc] initWithTrack:track outputSettings:options];
    _output.alwaysCopiesSampleData=NO;
    if (![_reader canAddOutput:_output]) return NO;
    [_reader addOutput:_output];_hadFrames=NO;
    // Resume only the first pass of a returning split tile. The following
    // loop starts normally at zero, even after a short or failed seek.
    if (CMTIME_IS_NUMERIC(_resume119)) {
        CMTime start=_resume119;
        _resume119=kCMTimeInvalid;
        CMTimeRange range=track.timeRange;
        if (CMTIMERANGE_IS_VALID(range) && CMTimeRangeContainsTime(range,start) &&
            CMTimeCompare(start,range.start)>0 && CMTIME_IS_NUMERIC(range.duration)) {
            _reader.timeRange=CMTimeRangeFromTimeToTime(start,CMTimeRangeGetEnd(range));
            if ([_reader startReading]) return YES;
            _output=nil;_reader=nil;
            return !atomic_load(&_stopped) && [self openTrack];
        }
    }
    // Only a complete pass from zero is eligible. A resumed tail skips
    // this block. Refuse a second attempt if the first reservation failed.
    if (_considerLoop119) {
        _considerLoop119=NO;
        _loop119=[CCVLoopStore119 storeForTrack:track];
    }
    return [_reader startReading];
}
// Only the stream worker owns the loop cache, including eviction. Release
// the decoded planes immediately and resume the next PTS on a real reader.
- (void)shedLoop119 {
    dispatch_async(_worker,^{
        self->_considerLoop119=NO;
        if (self->_replaying119 && ![self->_loop119 beginning]) {
            CMSampleBufferRef next=[self->_loop119 copyNext];
            if (next) {
                self->_resume119=CMSampleBufferGetPresentationTimeStamp(next);
                CFRelease(next);
            }
        }
        self->_loop119=nil;self->_replaying119=NO;
    });
}
- (void)fail {
    dispatch_async(dispatch_get_main_queue(),^{
        if (atomic_load(&self->_stopped)) return;
        NSString *key=[streams allKeysForObject:self].firstObject;
        CCVClip *c=key?clips[key]:nil;
        if (!key || !c || c.asset!=self.asset) return;
        [self stop];[streams removeObjectForKey:key];
        if (![c.movieURL isEqual:c.originalURL]) {
            c.movieURL=c.originalURL;c.asset=nil;c.compact=NO;
            prepareAsset(key,c);
        } else if (c.retries<2) {
            c.retries++;c.failed=YES;
            unsigned delay=c.retries==1?160:550;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,delay*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
                if (clips[key]!=c || streams[key] || !c.failed) return;
                c.failed=NO;
                if (remoteVolume) remoteRefresh();
                schedule();
            });
        } else {
            c.failed=YES;
            if (remoteVolume) publishVolume(CCVRemoteOff);
        }
        schedule();
    });
}
- (void)readFrame { [self readFrameAllowBatch:YES]; }
- (void)readFrameAllowBatch:(BOOL)batch {
    @autoreleasepool {
        if (atomic_load(&_stopped)) return;
        CMSampleBufferRef sample=NULL;
        @try {
            if (!_replaying119) {
                if (!_reader && ![self openTrack]) { [self fail];return; }
                sample=[_output copyNextSampleBuffer];
                if (!sample && _hadFrames && _reader.status==AVAssetReaderStatusCompleted) {
                    _output=nil;_reader=nil;
                    _replaying119=[_loop119 complete];
                    if (!_replaying119) {
                        _loop119=nil;
                        if ([self openTrack]) sample=[_output copyNextSampleBuffer];
                    }
                }
                if (sample && _loop119 && !atomic_load(&_stopped)) [_loop119 record:sample];
            }
            if (_replaying119) {
                if ([_loop119 beginning]) _hadFrames=NO;
                sample=[_loop119 copyNext];
                if (!sample) {
                    _loop119=nil;_replaying119=NO;
                    if ([self openTrack]) sample=[_output copyNextSampleBuffer];
                }
            }
        } @catch (NSException *exception) {
            if (sample) CFRelease(sample);
            [self fail];return;
        }
        if (!sample) { [self fail];return; }
        if (atomic_load(&_stopped)) { CFRelease(sample);return; }
        double pts=CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sample));
        double now=CACurrentMediaTime();
        if (!isfinite(pts)) pts=_hadFrames?_lastPTS+_hold:0.;
        BOOL first=!_hadFrames || pts<_lastPTS;
        double previous=_lastPTS,previousHold=_hold;
        if (first) _origin=fmax(now,_lastDeadline+_hold)-pts;
        _hold=CCVFrameHold(CMTimeGetSeconds(CMSampleBufferGetDuration(sample)),_rate);
        double deadline=CCVDeadline(_origin+pts,now,_lastDeadline);
        _origin=CCVFrameAnchor(_origin+pts,deadline,_hold)-pts;_lastDeadline=deadline;_lastPTS=pts;_hadFrames=YES;
        unsigned target=atomic_load_explicit(&_ceiling,memory_order_relaxed);
        if (!CCVSubmitLoop114(&_admission,pts,previous,previousHold,_rate,target,first)) {
            CFRelease(sample);
            // Do not create display buffers or bounce through the main
            // queue for discarded frames. Still honor their presentation time.
            double wait=CCVWaitForFrame(deadline,CACurrentMediaTime());
            if (CCVBatchDiscard(batch,wait,target)) {
                [self readFrameAllowBatch:NO];
                return;
            }
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(wait*NSEC_PER_SEC)),
                           _worker,^{ [self readFrame]; });
            return;
        }
        deadline=CCVPresent119(&_presentation119,_admission.last,deadline,now,_hold,_rate,target);
        CMSampleBufferRef owned=NULL;
        if (CMSampleBufferCreateCopy(kCFAllocatorDefault,sample,&owned)!=noErr || !owned) {
            CFRelease(sample);[self fail];return;
        }
        CFRelease(sample);sample=owned;
        CFArrayRef attachments=CMSampleBufferGetSampleAttachmentsArray(sample,true);
        if (attachments && CFArrayGetCount(attachments))
            CFDictionarySetValue((CFMutableDictionaryRef)CFArrayGetValueAtIndex(attachments,0),
                kCMSampleAttachmentKey_DisplayImmediately,kCFBooleanTrue);
        // A stalled main queue cannot accumulate decoded frames. The next
        // read starts only once all currently bound sinks saw this frame.
        double wait=CCVWaitForFrame(deadline,CACurrentMediaTime());
        dispatch_block_t deliver=^{
            // A detached window can miss didDisappear during a lock or
            // host replacement. Never keep reading an invisible movie.
            if (!atomic_load(&self->_stopped) && (!root.window || root.window.hidden ||
                (remoteVolume && (!peerState || root.hidden || root.alpha<.01)))) {
                if (remoteVolume) publishVolume(0);
                finishHidden();
            }
            if (!atomic_load(&self->_stopped)) {
                if (panelClock==self && !motionLink) followPanel();
                // Only active split sinks follow the swipe out. Do not
                // restart a reader, scan the grid, or wake unrelated tiles.
                BOOL closing=flow.phase==CCVClosing || (remoteVolume && volumeExit.held);
                CCVMask bits=self.sinks;
                if (connectionCopies118 || self.connectionSample118 || (splitLayout118 && (bits&(CCVBit(1)|CCVSplitMask113()))))
                    deliverConnection118(self,sample);
                if (closing) {
                    CCVMask visibleParts=0,parts=bits&CCVSplitMask113();
                    if (parts && splitVideo112 && !memoryPressure && !root.hidden &&
                        CACurrentMediaTime()-exitHeartbeat113<=1.25) {
                        while (parts) {
                            int slot=(int)CCVFirst(parts);
                            parts&=parts-1;
                            UIView *host=surfaces[slot].host;
                            if (host.window && host.window==root.window && !host.hidden)
                                visibleParts|=CCVBit(slot);
                        }
                    }
                    BOOL wallpaper=surfaces[0].stream==self &&
                        !CCVShouldPark(YES,YES,visualAlpha(surfaces[0].cover),surfaces[0].base.opacity);
                    bits=CCVExitMask113(bits,visibleParts,wallpaper);
                }
                if (closing && !bits) {
                    self->_parked=YES;
                } else {
                    self->_delivered++;
                    while (bits) {
                        unsigned index=CCVFirst(bits);
                        bits&=bits-1;
                        renderSample(surfaces[index],self,sample);
                    }
                    if (!closing && surfaces[4].stream==self) for (CCVSurface *s in moreActivities)
                        renderSample(s,self,sample);
                    dispatch_async(self->_worker,^{ [self readFrame]; });
                }
            }
            CFRelease(sample);
        };
        if (wait<=.0005) dispatch_async(dispatch_get_main_queue(),deliver);
        else dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(wait*NSEC_PER_SEC)),
                            dispatch_get_main_queue(),deliver);
    }
}
@end
@implementation CCVSurface
- (instancetype)init {
    if ((self=[super init])) {
        _base=[CALayer layer];_base.name=@"CCPVideoBackground";
        _base.masksToBounds=YES;_base.contentsGravity=kCAGravityResizeAspectFill;
        _base.cornerCurve=kCACornerCurveContinuous;
        _shade=[CALayer layer];_shade.backgroundColor=UIColor.blackColor.CGColor;
        [_base addSublayer:_shade];
    }
    return self;
}
- (void)dim:(UIView *)fill to:(CGFloat)alpha {
    UIView *prior=_dimmed;
    if (prior && prior!=fill && CCVCanRestore(prior.alpha,_appliedAlpha)) prior.alpha=_savedAlpha;
    if (fill) {
        if (fill!=prior || !CCVCanRestore(fill.alpha,_appliedAlpha)) _savedAlpha=fill.alpha;
        _appliedAlpha=CCVTintDim(_savedAlpha,alpha);
        if (fill.alpha!=_appliedAlpha) fill.alpha=_appliedAlpha;
    }
    _dimmed=fill;
}
// For ordered, native vertical controls the original fill can itself
// be translucent or entirely clear. Draw the measured amount on the video
// instead of multiplying two opacities. Leave the system glyph above it.
- (void)clearMeter {
    if (_meterFill && _dimmed==_meterFill) [self dim:nil to:1];
    _meterFill=nil;[_meter removeFromSuperlayer];_meter=nil;
}
- (void)updateMeter:(double)value scale:(double)scale {
    UIView *plate=_meterFill;
    if (!plate) { [self clearMeter];return; }
    CGSize size=_base.bounds.size;
    CCVolumeMeter level=CCVVolumeMeter(size.width,size.height,scale,value,NO,_meterExpanded);
    if (!level.valid) {
        // Wait for a readable system level. Never draw a guessed value.
        [self dim:nil to:1];[_meter removeFromSuperlayer];_meter=nil;return;
    }
    if (!_meter) {
        _meter=[CALayer layer];_meter.name=@"CCPVideoLevel35";
        _meter.backgroundColor=UIColor.whiteColor.CGColor;
        [_base addSublayer:_meter];
    }
    [self dim:plate to:0];
    CGRect rect=CGRectMake(level.fill.x,level.fill.y,level.fill.width,level.fill.height);
    if (!CGRectEqualToRect(_meter.frame,rect)) _meter.frame=rect;
    if (_meter.opacity!=(float)level.alpha) _meter.opacity=level.alpha;
}
- (void)bind:(CCVStream *)stream {
    [self bind:stream landing119:nil];
}
- (void)bind:(CCVStream *)stream landing119:(id)frame {
    if (_stream==stream && (stream || (!!_video==!!frame))) return;
    // Keep the already displayed hand-off image while the real reader
    // starts. Replacing this layer here would expose the first poster.
    BOOL reuse=stream && !_stream && _video && frame;
    _stream=stream;_replacedLayer=NO;_frames=0;_submitted=NO;_lastFlush=0;_blockedAt=0;
    if (reuse) return;
    if (_video) {
        // On final dismissal this private layer is discarded permanently.
        // Do not synchronously flush every sink in didDisappear. Retain the
        // explicit flush for live replacements and decoder recovery.
        if (flow.phase!=CCVHidden) [_video flushAndRemoveImage];
        [_video removeFromSuperlayer];_video=nil;
    }
    if (_slot==3 || _movie) {_volumeLive=NO;_base.contents=_volumePoster;}
    if (!stream && !frame) return;
    _video=[AVSampleBufferDisplayLayer layer];_video.videoGravity=AVLayerVideoGravityResizeAspectFill;
    _video.preventsDisplaySleepDuringVideoPlayback=NO;
    _video.contentsScale=UIScreen.mainScreen.scale;
    _video.frame=_base.bounds;
    if (_slot==3 || _movie) {_video.opaque=YES;_video.opacity=1;}
    [_base insertSublayer:_video below:_shade];
    if (frame && _video.readyForMoreMediaData) [_video enqueueSampleBuffer:(__bridge CMSampleBufferRef)frame];
}
- (void)removeFace {
    if (!_volumeFace) return;
    [_volumeFace disconnect];
    if (_base.superlayer==_volumeFace.layer) [_base removeFromSuperlayer];
    [_volumeFace removeFromSuperview];_volumeFace=nil;
}
- (void)detach {
    [self clearMeter];
    [_tint clear];_tint=nil;
    [_readoutTrack setNeedsLayout];_readoutTrack=nil;
    [self removeFace];_volumePoster=nil;
    CCWideVideoBackground(_anchor,nil);
    _anchor=nil;_backing=nil;
    [self dim:nil to:1];[self bind:nil];[_base removeFromSuperlayer];_base.contents=nil;_host=nil;_key=nil;
    [_cover.layer removeAllAnimations];[_cover removeFromSuperview];_cover=nil;
}
@end
// Observe only the system scroll view, only while presented. Changes that
// leave the same rows on screen do not start or stop players.
static void stopMotion(void) {
    [motionLink invalidate];motionLink=nil;
    awaitingDismissal=NO;
}
@interface CCVEvents : NSObject
@property(nonatomic,weak) UIScrollView *scroll;
@property(nonatomic) CGFloat lastOffset;
@property(nonatomic,strong) NSHashTable<UIPanGestureRecognizer *> *pans;
@property(nonatomic,weak) UIPanGestureRecognizer *closingPan,*gridPan,*headerPan;
@property(nonatomic,weak) UIView *observedRoot,*observedGrid;
- (void)observeDismissal:(UIView *)view;
- (void)watch:(UIScrollView *)view;
@end
static CCVEvents *events;
static uint64_t volumeWatchEpoch;
static double volumeWatchTime;
static void checkVolumeExit(void) {
    if (!volumeExit.held || remoteVolume || flow.phase!=CCVPresented) return;
    // Coalesce native progress callbacks into a single outstanding check.
    volumeWatchTime=CACurrentMediaTime();
    if (volumeWatchEpoch==volumeExit.epoch) return;
    uint64_t epoch=volumeWatchEpoch=volumeExit.epoch;
    // Only an unconfirmed pan may time out. Never unlock a confirmed close
    // or an unrelated later presentation.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,350*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
        if (volumeWatchEpoch!=epoch) return;
        volumeWatchEpoch=0;
        if (!CCVReleasePending(volumeExit,epoch,flow.phase)) return;
        UIPanGestureRecognizer *pan=events.closingPan;
        if (CACurrentMediaTime()-volumeWatchTime<.34 ||
            (pan && (pan.state==UIGestureRecognizerStateChanged || pan.state==UIGestureRecognizerStateBegan)))
            checkVolumeExit();
        else releaseVolumeExit(YES);
    });
}
// A UIKit warning can arrive without a Dispatch pressure event. A visible
// panel defers removal until its actual hosts, including scroll position and
// shared slots, are known. A hidden panel has no active surfaces to protect.
static void trimVideoMemory(void) {
    if (!configured) return;
    if (flow.phase==CCVHidden) {
        discardClips();trimPending=NO;
        if (remoteVolume) publishVolume(0);
    } else {
        trimPending=YES;
        schedule();
    }
}
@implementation CCVEvents
- (instancetype)init {
    if ((self=[super init])) {
        NSNotificationCenter *n=NSNotificationCenter.defaultCenter;
        static dispatch_source_t pressure;
        pressure=dispatch_source_create(DISPATCH_SOURCE_TYPE_MEMORYPRESSURE,0,
            DISPATCH_MEMORYPRESSURE_NORMAL|DISPATCH_MEMORYPRESSURE_WARN|DISPATCH_MEMORYPRESSURE_CRITICAL,
            dispatch_get_main_queue());
        if (pressure) {
            dispatch_source_set_event_handler(pressure,^{
                memoryPressure=!!(dispatch_source_get_data(pressure)&
                    (DISPATCH_MEMORYPRESSURE_WARN|DISPATCH_MEMORYPRESSURE_CRITICAL));
                if (memoryPressure) {
                    for (CCVStream *stream in streams.allValues) [stream shedLoop119];
                    dropLandings119();trimVideoMemory();
                }
            });
            dispatch_resume(pressure);
        }
        int token;
        notify_register_dispatch(CCVTileReady,&token,dispatch_get_main_queue(),^(int t){
            tileRefreshPending=YES;
            if (flow.phase==CCVHidden) reloadTiles();
        });
        for (NSString *event in @[CCPMusicCoverChanged119,UIScreenCapturedDidChangeNotification,NSProcessInfoPowerStateDidChangeNotification,
             NSProcessInfoThermalStateDidChangeNotification,UIAccessibilityReduceMotionStatusDidChangeNotification,
             UIApplicationDidReceiveMemoryWarningNotification,UIApplicationDidEnterBackgroundNotification,
             UIApplicationProtectedDataWillBecomeUnavailable,UIWindowDidBecomeHiddenNotification,UIWindowDidBecomeVisibleNotification,UIApplicationDidBecomeActiveNotification]) {
            [n addObserver:self selector:@selector(changed:) name:event object:nil];
        }
    }
    return self;
}
- (void)motionFrame:(CADisplayLink *)link {
    if (link!=motionLink) return;
    if (!root.window || root.window.hidden || flow.phase==CCVHidden || !choice[0] ||
        UIAccessibilityIsReduceMotionEnabled()) {stopMotion();return;}
    followPanel();
    if (panelExit.tracking && !panelExit.committed && flow.phase==CCVClosing)
        [surfaces[0].stream resumeIfParked];
    if (CACurrentMediaTime()<motionUntil) return;
    // Only an unconfirmed drag can time out. A confirmed exit stays
    // invisible through late controller teardown and model-layer resets.
    BOOL cancelled=panelExit.tracking && !panelExit.committed && flow.phase==CCVPresented &&
        !_closingPan && !currentController.transitionCoordinator && !CCPOverlayBusy116(currentController) &&
        !nativeSheet && !expandedSlot && root.alpha>.97 && gridOpacity()>.97;
    stopMotion();
    if (cancelled) CCVSystemReturn116(currentController);
}
- (void)changed:(NSNotification *)n {
    if ([n.name isEqual:CCPMusicCoverChanged119]) {
        if (remoteVolume || !NSThread.isMainThread || ![n.object isKindOfClass:UIView.class]) return;
        UIView *cover=n.object;
        if (!cover.hidden && cover.window) musicCover119=cover;
        else if (cover==musicCover119) musicCover119=nil;
        if (choice[16] && CCVCanLayout(flow)) schedule();
        return;
    }
    if ([n.name isEqual:UIApplicationDidBecomeActiveNotification]) {
        dispatch_async(dispatch_get_main_queue(),^{
            if (remoteVolume) remoteRefresh();
            else if (configured && choice[0] && !memoryPressure && flow.phase==CCVHidden)
                prepare(choice[0],YES);
        });
        return;
    }
    if (remoteVolume && ([n.name isEqual:UIWindowDidBecomeHiddenNotification] ||
        [n.name isEqual:UIWindowDidBecomeVisibleNotification])) {
        dispatch_async(dispatch_get_main_queue(),^{ remoteRefresh(); });return;
    }
    if ([n.name isEqual:UIWindowDidBecomeVisibleNotification]) return;
    // UIKit lifecycle notifications normally arrive on the main thread.
    // Handle them before a new presentation can replace the one being closed.
    if ([n.name isEqual:UIApplicationDidEnterBackgroundNotification] ||
        [n.name isEqual:UIApplicationProtectedDataWillBecomeUnavailable] ||
        [n.name isEqual:UIWindowDidBecomeHiddenNotification]) {
        if (!NSThread.isMainThread) {
            dispatch_async(dispatch_get_main_queue(),^{ [self changed:n]; });
            return;
        }
        if ([n.name isEqual:UIWindowDidBecomeHiddenNotification]) {
            if (n.object && n.object==root.window && root.window.hidden) finishHidden();
            return;
        }
        publishVolume(0);finishHidden();discardClips();return;
    }
    dispatch_async(dispatch_get_main_queue(),^{
        if ([n.name isEqual:UIAccessibilityReduceMotionStatusDidChangeNotification] &&
            UIAccessibilityIsReduceMotionEnabled() && flow.phase==CCVPresented) {
            stopMotion();panelExit=(CCVPanel117){0};
            updatePanel(YES);
        }
        if (motionLink) CCPTransitionRate114(motionLink,root.window.screen,NO);
        if ([n.name isEqual:UIScreenCapturedDidChangeNotification] && flow.phase==CCVPresented)
            for (CCVStream *stream in streams.allValues) [stream checkProgressOnce];
        // The volume exit hold and the service handoff may defer a grid
        // pass. Neither may block a live power change or thermal shutdown.
        if ([n.name isEqual:NSProcessInfoPowerStateDidChangeNotification]) {
            CCVRefreshPowerTint();
            if (NSProcessInfo.processInfo.lowPowerModeEnabled && streams.count) {
                // A long interactive swipe may postpone the allocation pass.
                // Lower the budget now, once per source, including shared tiles.
                CCVEnvironment saving={true,root.window.screen.isCaptured,true,false,false};
                for (CCVStream *stream in streams.allValues) {
                    unsigned first=CCVFirst(stream.sinks);
                    if (first>=CCVCount) continue;
                    BOOL focus=expandedSlot>0 && (stream.sinks & CCVBit(expandedSlot));
                    [stream setOutputRate:CCVDeliveryRate(saving,(int)first,focus,(unsigned)streams.count)];
                }
            }
        }
        if (([n.name isEqual:NSProcessInfoThermalStateDidChangeNotification] &&
             NSProcessInfo.processInfo.thermalState>=NSProcessInfoThermalStateSerious) ||
            ([n.name isEqual:UIAccessibilityReduceMotionStatusDidChangeNotification] &&
             UIAccessibilityIsReduceMotionEnabled())) {
            dropLandings119();
            for (CCVStream *stream in streams.allValues) [stream stop];
            [streams removeAllObjects];
        }
        if (!memoryPressure && flow.phase==CCVHidden && ([n.name isEqual:NSProcessInfoPowerStateDidChangeNotification] ||
             [n.name isEqual:NSProcessInfoThermalStateDidChangeNotification])) {
            for (int i=1;i<=3;i+=2) if (choice[i] && clips[choice[i]])
                prepare(choice[i],[choice[i] isEqual:choice[0]]);
        }
        if ([n.name isEqual:UIApplicationDidReceiveMemoryWarningNotification]) {
            for (CCVStream *stream in streams.allValues) [stream shedLoop119];
            dropLandings119();
            trimVideoMemory();
            return;
        }
        schedule();
    });
}
// A few builds send viewWillDisappear only after the controls have
// faded. Observe an existing edge pan on the overlay or window in that
// case. Do not add a recognizer, change a delegate, or track module pans.
- (void)observeDismissal:(UIView *)view {
    if (view && _observedRoot==view && _pans.count && _observedGrid==panelGrid) return;
    for (UIPanGestureRecognizer *pan in _pans)
        [pan removeTarget:self action:@selector(dismissal:)];
    _pans=nil;_closingPan=_gridPan=_headerPan=nil;_observedRoot=view;_observedGrid=view?panelGrid:nil;
    if (!view || !view.window) return;
    _pans=[NSHashTable weakObjectsHashTable];
    if (choice[0]) {
        _gridPan=CCPSystemDismissPan116(currentController,NO);
        _headerPan=CCPSystemDismissPan116(currentController,YES);
        for (int i=0;i<2;i++) {
            UIPanGestureRecognizer *pan=i?_headerPan:_gridPan;
            if (!pan || [_pans containsObject:pan] || pan.view.window!=view.window) continue;
            if ([pan.view isKindOfClass:UIScrollView.class] &&
                [(UIScrollView *)pan.view panGestureRecognizer]==pan) continue;
            [pan addTarget:self action:@selector(dismissal:)];
            [_pans addObject:pan];
        }
    }
    // The actual edge recognizer may live between the grid and the
    // overlay. Never observe a slider or take ownership of a gesture.
    UIView *start=[panelGrid isDescendantOfView:view]?panelGrid:view;
    for (UIView *v=start;v;v=v.superview) {
        for (UIGestureRecognizer *g in v.gestureRecognizers) {
            if (![g isKindOfClass:UIPanGestureRecognizer.class]) continue;
            if ([v isKindOfClass:UIScrollView.class] && g==[(UIScrollView *)v panGestureRecognizer]) continue;
            if ([_pans containsObject:(UIPanGestureRecognizer *)g]) continue;
            [g addTarget:self action:@selector(dismissal:)];
            [_pans addObject:(UIPanGestureRecognizer *)g];
        }
    }
}
- (void)dismissal:(UIPanGestureRecognizer *)pan {
    UIView *cover=surfaces[0].cover,*overlay=root;
    if ((!cover && !choice[3]) || !overlay || flow.phase!=CCVPresented || nativeSheet || expandedSlot) return;
    CGFloat height=overlay.bounds.size.height;
    if (height<=0) return;
    CGPoint delta=[pan translationInView:overlay];
    if (pan.state==UIGestureRecognizerStateBegan) {
        if (_closingPan && _closingPan!=pan) return;
        CGFloat origin=[pan locationInView:overlay].y-delta.y;
        CGPoint direction=CGPointEqualToPoint(delta,CGPointZero)?[pan velocityInView:overlay]:delta;
        if (!CCVExitDirection116(pan==_gridPan || pan==_headerPan,
            CGRectGetMaxY(overlay.bounds)-origin,height,direction.x,direction.y)) return;
        nativeProgress=NO;
        awaitingDismissal=NO;
        _closingPan=pan;
        if (cover && !UIAccessibilityIsReduceMotionEnabled()) CCVArm117(&panelExit,flow.phase,NO);
        beginVolumeExit();
        checkVolumeExit();
    }
    if (pan!=_closingPan) return;
    BOOL moving=pan.state==UIGestureRecognizerStateBegan || pan.state==UIGestureRecognizerStateChanged;
    if (moving) {
        if (cover && !nativeProgress && !UIAccessibilityIsReduceMotionEnabled()) {
            CCVDrag117(&panelExit,CCVProgress(1.+delta.y/(height*.32)));
            sampleMotion(YES);
        }
        return;
    }
    _closingPan=nil;
    BOOL ended=pan.state==UIGestureRecognizerStateEnded;
    BOOL likely=CCVEndDismiss(ended,delta.y,[pan velocityInView:overlay].y,height);
    if (likely) checkVolumeExit();
    else releaseVolumeExit(YES);
    if (!cover || UIAccessibilityIsReduceMotionEnabled()) return;
    // A native dismissal pan may be the only early signal. Use its end
    // only when no coordinator or transition owns the decision. Never
    // commit an arbitrary edge gesture from a velocity estimate alone.
    BOOL standalone=!currentController.transitionCoordinator && !CCPOverlayBusy116(currentController);
    if (likely && standalone && (pan==_gridPan || pan==_headerPan))
        CCVSystemExit116(currentController,0,NO);
    if (!likely && !panelExit.committed && standalone) {
        CCVSystemReturn116(currentController);
        return;
    }
    awaitingDismissal=likely;
    sampleMotion(YES);
}
- (void)watch:(UIScrollView *)view {
    if (_scroll==view) return;
    [_scroll removeObserver:self forKeyPath:@"contentOffset" context:&scrollContext];
    _scroll=view;_lastOffset=view.contentOffset.y;
    [view addObserver:self forKeyPath:@"contentOffset" options:0 context:&scrollContext];
}
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context!=&scrollContext) {[super observeValueForKeyPath:path ofObject:object change:change context:context];return;}
    if (flow.phase!=CCVPresented || object!=_scroll) return;
    CGFloat y=_scroll.contentOffset.y;
    if (fabs(y-_lastOffset)>=12) {_lastOffset=y;schedule();}
}
@end
// Observe the rendered transition at display cadence rather than using
// the clip frame rate. No display link survives a settled or hidden panel.
static void sampleMotion(BOOL animated) {
    if (!animated || !events || !choice[0] || remoteVolume || !root.window ||
        root.window.hidden || UIAccessibilityIsReduceMotionEnabled()) return;
    motionUntil=CACurrentMediaTime()+.48;
    if (motionLink) return;
    motionLink=[CADisplayLink displayLinkWithTarget:events selector:@selector(motionFrame:)];
    // Even a still image needs the short cancellation watchdog.
    CCPTransitionRate114(motionLink,root.window.screen,NO);
    [motionLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
}
// All three input paths (native state, legacy progress, pan) write to
// the same state. None of them sets opacity on the UIView wrapper.
void CCVSystemExit116(UIViewController *owner,double p,BOOL interactive) {
    if (!NSThread.isMainThread || !owner || owner!=currentController || !configured ||
        !choice[0] || !root.window || nativeSheet || expandedSlot || !panelExit.tracking ||
        UIAccessibilityIsReduceMotionEnabled() || !isfinite(p) || p<0 || p>1) return;
    if (interactive) {
        if (!CCVDrag117(&panelExit,p)) return;
        nativeProgress=p>.001 && p<.999;
    } else {
        if (p>.001 || !CCVCommit117(&panelExit,CACurrentMediaTime(),surfaces[0].base.opacity)) return;
    }
    sampleMotion(YES);
}
void CCVSystemBegin116(UIViewController *owner,BOOL interactive) {
    if (!NSThread.isMainThread || !owner || owner!=currentController || !configured ||
        !choice[0] || !root.window || UIAccessibilityIsReduceMotionEnabled() ||
        !CCVArm117(&panelExit,flow.phase,nativeSheet || expandedSlot)) return;
    if (interactive) sampleMotion(YES);
    else CCVSystemExit116(owner,0,NO);
}
void CCVSystemReturn116(UIViewController *owner) {
    if (!NSThread.isMainThread || !owner || owner!=currentController || !panelExit.tracking) return;
    panelExit=(CCVPanel117){0};
    haveProgress=nativeProgress=awaitingDismissal=NO;
    updatePanel(YES);
    if (flow.phase!=CCVPresented) return;
    releaseVolumeExit(YES);
    [surfaces[0].stream resumeIfParked];
}
static void clearAll(void) {
    CCVEndConnection118(nil);
    dropLandings119();
    releaseVolumeExit(NO);resetVolumeRoute();
    stopMotion();
    [events watch:nil];[events observeDismissal:nil];
    [CATransaction begin];[CATransaction setDisableActions:YES];
    // Stop producers first. Already queued deliveries check _stopped.
    for (CCVStream *stream in streams.allValues) [stream stop];
    for (int i=0;i<CCVCount;i++) if (surfaces[i]) {[surfaces[i] detach];surfaces[i]=nil;}
    trimActivities(0);
    panelClock=nil;panelGrid=nil;panelWitness[0]=panelWitness[1]=nil;
    panelContent[0]=panelContent[1]=panelAnim[0]=panelAnim[1]=nil;
    panelHistory=(CCVFadeHistory){0};
    liveSurfaces=0;
    [streams removeAllObjects];
    [CATransaction commit];
}
static void schedule(void) {
    if (queued || !configured || !CCVCanLayout(flow) || busy) return;
    queued=YES;
    uint64_t ticket=flow.generation;
    dispatch_async(dispatch_get_main_queue(),^{
        if (!CCVCurrentWork(flow,ticket)) return;
        queued=NO;
        if (configured) reconcile();
    });
}
static void finishHidden(void) {
    // Window loss, coordinator completion and didDisappear may all report
    // one close. Invalidate scheduled work before mutating any UIKit view.
    if (!CCVMoveTo(&flow,CCVHidden)) return;
    panelExit=(CCVPanel117){0};
    releaseVolumeExit(NO);
    if (!remoteVolume) {
        CCWatchTheme(nil,NO);
        UIView *cover=surfaces[0].cover;
        cover.hidden=YES;
        [cover.layer removeAllAnimations];
        publishVolume(0);
    }
    if (!remoteVolume) CCVRecognitionSheet(nil);
    invalidateFocus();
    nativeSheet=sheetSettled=NO;
    root=nil;
    currentController=nil;nativeProgress=haveProgress=NO;rawProgress=0;
    expandedSlot=0;expandedOwner=nil;expandedContent=nil;compactSize=CGSizeZero;
    queued=NO;
    if (!configured) return;
    clearAll();
    if (pullStart && !remoteVolume) {
        health.removed=YES;pullStart=0;publishHealth116(health);
    }
    if (memoryPressure || trimPending) {
        discardClips();trimPending=NO;
        if (remoteVolume) publishVolume(0);
        return;
    }
    trimAfterIdle();
    for (CCVClip *clip in clips.allValues) {clip.failed=NO;clip.retries=0;}
    for (int i=1;i<=3;i+=2) if (choice[i] && clips[choice[i]])
        prepare(choice[i],[choice[i] isEqual:choice[0]]);
    if (tileRefreshPending) reloadTiles();
}
// Spacing applies only to construction of distinct players. There is no
// periodic clock. Every wake rechecks current slots, exposure and power.
static BOOL startSplit113(CCVEnvironment env,uint64_t now,unsigned admitted,BOOL scarce) {
    CCVStartDecision action=CCVSplitStart113(&flow,env,now,(unsigned)streams.count,admitted,scarce);
    if (action==CCVSchedule) {
        uint64_t ticket=flow.generation;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(flow.nextStartNS-now)),dispatch_get_main_queue(),^{
            if (CCVSplitWake113(&flow,ticket)) schedule();
        });
    }
    return action==CCVStart;
}
static BOOL mayStart(CCVEnvironment env,uint64_t now,unsigned admitted) {
    CCVStartDecision action=CCVAdmitPlayer(&flow,env,now,(unsigned)streams.count,admitted);
    if (action==CCVSchedule) {
        uint64_t ticket=flow.generation;
        int64_t delay=(int64_t)(flow.nextStartNS-now);
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,delay),dispatch_get_main_queue(),^{
            if (CCVConsumeWake(&flow,ticket)) schedule();
        });
    }
    return action==CCVStart;
}
// Cache publication must never tear down an active reader. Discover new
// representations off-main, then adopt only while the panel is hidden.
static void reloadTiles(void) {
    if (flow.phase!=CCVHidden || !mediaQueue || memoryPressure) return;
    tileRefreshPending=NO;
    uint64_t epoch=atomic_load(&mediaEpoch);
    for (NSString *key in clips.allKeys) {
        CCVClip *clip=clips[key];
        unsigned columns=[splitProfiles113[key] unsignedIntValue];
        BOOL previous=(columns && ![clip.movieURL.lastPathComponent isEqual:CCVCacheName113(columns)]) ||
            [clip.movieURL.lastPathComponent isEqual:CCVPreviousTile] ||
            [clip.movieURL.lastPathComponent isEqual:CCVLegacyTile];
        if (columns && !clip.loaded) tileRefreshPending=YES;
        if (clip.large || clip.prefersOriginal || !clip.originalURL ||
            (!previous && (clip.compact || ![clip.movieURL isEqual:clip.originalURL]))) continue;
        dispatch_async(mediaQueue,^{
            if (epoch!=atomic_load(&mediaEpoch)) return;
            NSURL *file=CCVTileURL(CCVDirectory(key));
            if (columns) file=CCVCheckedTile(CCVDirectory(key),CCVCacheName113(columns));
            if (clip.retired) return;
            if (!file) return;
            dispatch_async(dispatch_get_main_queue(),^{
                if (clips[key]!=clip || clip.large || clip.prefersOriginal ||
                    [clip.movieURL isEqual:file] || (clip.compact && !previous)) return;
                if (flow.phase!=CCVHidden || streams[key] || clip.preparing) {
                    tileRefreshPending=YES;return;
                }
                clip.asset=nil;clip.movieURL=file;clip.compact=NO;clip.failed=NO;clip.retries=0;
                prepareAsset(key,clip);
            });
        });
    }
}
void CCVConfigure(NSDictionary *settings) {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(),^{CCVConfigure(CCActive());});return; }
    NSString *bundle=NSBundle.mainBundle.bundleIdentifier;
    remoteVolume=[bundle isEqual:@"com.apple.MediaRemoteUI"] ||
        [NSProcessInfo.processInfo.processName isEqual:@"MediaRemoteUI"];
    if (!remoteVolume && ![bundle isEqual:@"com.apple.springboard"]) return;
    // An OFF transition must still reconcile all slots and detach live layers.
    BOOL enabled=CCVPlaybackEnabled(settings);
    BOOL nextTile=enabled && !remoteVolume && [settings[CCVolumePreferTile] boolValue];
    BOOL split=CCVSplitActive112(settings) && !remoteVolume;
    BOOL layout=!remoteVolume && CCFlag(settings,CCPSplitEnabled);
    BOOL changed=nextTile!=preferVolumeTile || split!=splitVideo112 || layout!=splitLayout118;
    splitLayout118=layout;
    splitVideo112=split;
    NSDictionary *priorProfiles=splitProfiles113 ?: @{};
    splitProfiles113=split?CCVProfiles113(settings):@{};
    BOOL resized=![priorProfiles isEqual:splitProfiles113];
    NSMutableDictionary *extra=[NSMutableDictionary dictionary];
    for (int i=CCVDevice112;i<CCVCount;i++) {
        NSString *identifier=settings[CCVSystemKey112(i)];
        if ([identifier isKindOfClass:NSString.class] && CCPAppleID(identifier.UTF8String))
            extra[identifier]=@(i);
    }
    if (![deviceSlots112 isEqual:extra]) {
        deviceSlots112=[extra copy];changed=YES;
    }
    preferVolumeTile=nextTile;
    hasModules=NO;
    BOOL addDisplay=NO,addVolume=NO,volumeChanged=changed;
    changed|=resized;
    NSMutableSet *keep=[NSMutableSet set];
    unsigned hidden114=split?CCVHidden114(settings):0;
    for (NSInteger i=0;i<CCVCount;i++) {
        NSString *key=((!remoteVolume || i==3) && CCVVisible114((int)i,hidden114) && CCVEnabled112(settings,(int)i))?CCVSelection(settings,i):nil;
        if (choice[i]!=key && ![choice[i] isEqual:key]) {
            changed=YES;
            slotResult((int)i,CCVNoResult);
            if (i==2 && key) addDisplay=YES;
            if (i==3) {volumeChanged=YES;addVolume=key!=nil;}
            if (!i && !remoteVolume) {
                pullStart=0;health=(CCPanelStatus){0};
                if (key && CCVCanLayout(flow)) beginPanel();
                else publishHealth116(health);
            }
        }
        choice[i]=key;
        sourceBit[i]=key?CCVBit((int)i):0;
        for (NSInteger j=0;key && j<i;j++) if ([choice[j] isEqual:key]) {
            sourceBit[i]=sourceBit[j];break;
        }
        if (key && i>0) hasModules=YES;
        if (key) [keep addObject:key];
    }
    if (!remoteVolume) CCVRecognitionRefresh();
    if (!changed) return;
    CCVEndConnection118(nil);
    dropLandings119();
    if (volumeChanged) {releaseVolumeExit(NO);resetVolumeRoute();}
    else if (volumeExit.held && flow.phase==CCVPresented && !remoteVolume)
        releaseVolumeExit(YES);
    configured=keep.count>0;
    if (!choice[4]) invalidateFocus();
    if (!choice[3]) {
        publishVolume(0);[volumeTracks removeAllObjects];levelSliders[1]=nil;
    }
    else installVolumeBridge();
    if (!configured) {
        panelExit=(CCVPanel117){0};
        if (remoteVolume) finishHidden();
        clearAll();discardClips();[contents removeAllObjects];[identifiers removeAllObjects];
        levelSliders[0]=levelSliders[1]=nil;
        expandedSlot=0;expandedOwner=nil;expandedContent=nil;orientationButton=nil;
        for (int i=0;i<CCVCount;i++) moduleContents[i]=nil;
        return;
    }
    if (!events) {
        events=[CCVEvents new];contents=[NSMapTable weakToWeakObjectsMapTable];
        clips=[NSMutableDictionary new];streams=[NSMutableDictionary new];
        identifiers=[NSMutableDictionary new];
        panelQueue=dispatch_queue_create("com.saoqiang.controllcenter.wallpaper",
            dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL,QOS_CLASS_USER_INITIATED,0));
        mediaQueue=dispatch_queue_create("com.saoqiang.controllcenter.posters",
            dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL,QOS_CLASS_UTILITY,0));
    }
    if (flow.phase==CCVHidden) trimPending=NO;
    // A switch can turn on after iOS built the module grid. Read the
    // already-loaded instances once, without forcing a new native layout.
    id loaded=remoteVolume?nil:CCField(CCPActiveModuleManager(),@"moduleInstances");
    if ([loaded isKindOfClass:NSDictionary.class]) loaded=[loaded allValues];
    if ([loaded isKindOfClass:NSArray.class] || [loaded isKindOfClass:NSSet.class]) {
        for (id instance in loaded) {
            id meta=CCField(instance,@"metadata");
            NSString *name=CCField(meta,@"moduleIdentifier");
            if ([name isKindOfClass:NSString.class] && name.length) CCVNoteModules(@[name],@{name:instance});
        }
    }
    for (NSString *key in clips.allKeys) {
        NSNumber *old=priorProfiles[key],*next=splitProfiles113[key];
        if (![keep containsObject:key] || (resized && old!=next && ![old isEqual:next])) retireClip(key);
        else if (![key isEqual:choice[0]] && clips[key].large) {
            clips[key].poster=nil;clips[key].large=NO;tileRefreshPending=YES;
        }
    }
    for (int i=0;i<CCVCount;i++) if (choice[i] && (i<15 ||
        (CCVIsSplit112(i) && splitProfiles113[choice[i]] && sourceBit[i]==CCVBit(i))) && CCVPreloadSlot(i,memoryPressure))
        prepare(choice[i],i==0);
    if (flow.phase==CCVHidden) trimAfterIdle();
    CCRegisterVideoSliders(addDisplay,addVolume);
    if (volumeChanged && flow.phase==CCVPresented)
        for (CCVStream *stream in streams.allValues) [stream checkProgressOnce];
    if (remoteVolume) remoteRefresh();
    schedule();
}
// The wrapper is ours and carries only the full-screen background. Never
// animate the native panel, module hit regions or the existing wallpaper.
void CCVProgressChanged(UIViewController *owner,CGFloat value) {
    if (!NSThread.isMainThread || owner!=currentController || !configured ||
        flow.phase==CCVHidden || !isfinite(value)) return;
    CGFloat raw=CCVProgress(value);
    BOOL opening=flow.phase==CCVOpening;
    if (splitProfiles113.count && !remoteVolume) {
        // Retry a cold grid at a few presentation milestones, not on every frame.
        unsigned step=(raw>.05)+(raw>.33)+(raw>.7);
        if (opening && step>openingStep113) { openingStep113=step;schedule(); }
        if (flow.phase==CCVClosing && (!haveProgress || fabs(raw-rawProgress)>.0001)) {
            CFTimeInterval now=CACurrentMediaTime();
            if (now-exitHeartbeat113>1.25) {
                for (CCVStream *stream in streams.allValues)
                    if (stream.sinks&CCVSplitMask113()) [stream resumeIfParked];
            }
            exitHeartbeat113=now;
        }
    }
    if (flow.phase==CCVPresented && choice[3] && !nativeSheet && !expandedSlot) {
        // Do not hold reconciliation (including a newly loaded panel
        // poster) for an isolated initial zero from the progress setter.
        if (raw<.997 && (panelExit.tracking || events.closingPan ||
            (haveProgress && raw<rawProgress-.0001))) beginVolumeExit();
        if (volumeExit.held) {
            if (raw>=.999) releaseVolumeExit(YES);
            else if (!events.closingPan) checkVolumeExit();
        }
    }
    if (haveProgress && raw>rawProgress+.005) panelHistory.until=0;
    rawProgress=raw;
    haveProgress=YES;
    // A resting zero, a late opening callback and a sheet transition must
    // never be allowed to hide the panel. No per-frame UIView animations.
    if (choice[0] && !surfaces[0].cover && opening && root.window && !root.window.hidden) schedule();
    if (opening || !choice[0] || nativeSheet || expandedSlot || !panelExit.tracking ||
        UIAccessibilityIsReduceMotionEnabled()) return;
    if (CCVDrag117(&panelExit,raw)) {
        nativeProgress=raw>0 && raw<1;
        sampleMotion(YES);
    }
}
static void transitionCover(UIViewController *owner,BOOL animated) {
    const uint64_t ticket=flow.generation;
    BOOL entering=flow.phase==CCVOpening;
    UIView *cover=surfaces[0].cover;
    __weak UIViewController *weakOwner=owner;
    id<UIViewControllerTransitionCoordinator> coordinator=animated?owner.transitionCoordinator:nil;
    BOOL interactive=coordinator.isInteractive;
    if (!entering && cover && animated && !UIAccessibilityIsReduceMotionEnabled()) {
        CCVSystemBegin116(owner,interactive);
        if (interactive) {
            [coordinator notifyWhenInteractionChangesUsingBlock:^(id<UIViewControllerTransitionCoordinatorContext> context){
                UIViewController *controller=weakOwner;
                if (!controller || controller!=currentController || ticket!=flow.generation ||
                    flow.phase!=CCVClosing || surfaces[0].cover!=cover) return;
                if (context.isCancelled) CCVSystemReturn116(controller);
                else CCVSystemExit116(controller,0,NO);
            }];
        }
    }
    [coordinator animateAlongsideTransition:nil completion:^(id<UIViewControllerTransitionCoordinatorContext> context){
        UIViewController *controller=weakOwner;
        if (!controller || currentController!=controller || flow.generation!=ticket) return;
        CCVPhase result=CCVCompletionPhase(flow,ticket,context.isCancelled);
        if (result!=flow.phase) CCVOverlayEvent(controller,result,NO);
    }];
    if (!cover || flow.generation!=ticket || currentController!=owner) return;
    if (entering) updatePanel(YES);
    else if (!animated || UIAccessibilityIsReduceMotionEnabled()) {
        panelExit=(CCVPanel117){.tracking=true,.committed=true};
        followPanel();
    }
}
void CCVOverlayLayout(UIViewController *owner) {
    if (!NSThread.isMainThread || !configured || owner!=currentController ||
        !CCVCanLayout(flow) || busy) return;
    UIView *view=owner.viewIfLoaded;
    if (!view.window || view.window.hidden) return;
    BOOL replaced=root!=view;
    if (replaced) root=view;
    if (!choice[0]) {
        if (replaced || !liveSurfaces) schedule();
        return;
    }
    UIView *cover=surfaces[0].cover;
    if (!cover || !cover.superview || !CGRectEqualToRect([cover convertRect:cover.bounds toView:view],view.bounds))
        schedule();
}
void CCVOverlayEvent(UIViewController *owner,CCVPhase phase,BOOL animated) {
    if (!NSThread.isMainThread || remoteVolume || !owner) return;
    if (currentController && currentController!=owner) {
        if (phase!=CCVOpening) return;
        finishHidden();
    }
    if (phase==CCVHidden) {finishHidden();return;}
    if (phase==CCVClosing && flow.phase==CCVHidden) return;
    if (phase==CCVPresented && flow.phase==CCVHidden &&
        (!owner.viewIfLoaded.window || owner.viewIfLoaded.window.hidden)) return;
    currentController=owner;
    root=owner.viewIfLoaded;
    CCVPhase previous=flow.phase;
    BOOL confirmed=CCVConfirmPanel(previous,phase,haveProgress,rawProgress,awaitingDismissal);
    BOOL changed=CCVMoveTo(&flow,phase);
    if (phase==CCVOpening || phase==CCVPresented) {
        if (phase==CCVPresented && panelExit.tracking) confirmed=YES;
        panelExit=(CCVPanel117){0};
    }
    if (!changed && confirmed) {
        haveProgress=nativeProgress=awaitingDismissal=NO;
        updatePanel(YES);
    }
    if (configured && hasModules && changed && previous==CCVHidden && !remoteVolume) {
        for(int j=0;j<CCVPages112;j++) {slotCodes[j]=0;publishCodes116(j,0);}
    }
    if (changed && choice[0] && (phase==CCVOpening || phase==CCVPresented) &&
        (previous==CCVHidden || !pullStart)) beginPanel();
    if (changed) {
        openingStep113=0;
        exitHeartbeat113=phase==CCVClosing?CACurrentMediaTime():0;
        queued=NO;haveProgress=nativeProgress=NO;awaitingDismissal=NO;
        rawProgress=phase==CCVOpening?0:1;
        if (phase==CCVOpening || phase==CCVPresented) panelHistory=(CCVFadeHistory){0};
        if (phase==CCVOpening || phase==CCVClosing) sampleMotion(animated);
    }
    if (!configured) return;
    if (phase==CCVClosing) {
        beginVolumeExit();
        // Revoke the service only in finishHidden, after the last visible
        // frame. A cancelled dismissal reuses the same owner and its theme.
        [events observeDismissal:nil];
        // Register the close first so the initial sample can already
        // follow disappearing rows. Keep the reader for cancellation.
        if (changed) {
            transitionCover(owner,animated);
            if (flow.phase==CCVClosing) followPanel();
        }
        return;
    }
    if (phase==CCVPresented || (phase==CCVOpening && previous==CCVHidden))
        releaseVolumeExit(YES);
    if (changed && phase==CCVOpening && choice[3]) {
        volumeHealth=CCVolumeUnknown;
        surfaces[3].submitted=NO;
    }
    if (changed && phase==CCVPresented) {
        nativeProgress=NO;
        if (motionLink) motionUntil=CACurrentMediaTime()+.09;
        updatePanel(YES);
        // Ask an already loaded service to re-evaluate its cached track
        // after a hidden window, a memory warning, or an interrupted pull.
        if (choice[3] && outToken>=0) notify_post(CCV_VOLUME_GRANT);
        for (CCVStream *stream in streams.allValues) [stream checkProgressOnce];
    }
    if (changed) for (CCVStream *stream in streams.allValues) [stream resumeIfParked];
    if (phase==CCVOpening || !liveSurfaces) {
        for (int i=0;i<CCVCount;i++) if (choice[i] && (i<15 ||
            (CCVIsSplit112(i) && splitProfiles113[choice[i]] && sourceBit[i]==CCVBit(i))) && CCVPreloadSlot(i,memoryPressure))
            prepare(choice[i],i==0);
    }
    if (phase==CCVOpening) {
        if (changed && !liveSurfaces) reconcile();
        if (changed) transitionCover(owner,animated);
    } else {
        schedule();
    }
}
void CCVNoteModules(NSArray *ids,NSDictionary *instances) {
    if (!NSThread.isMainThread || !hasModules || ![instances isKindOfClass:NSDictionary.class]) return;
    for (NSString *key in ids) {
        if (![key isKindOfClass:NSString.class] || identifiers[key]) continue;
        BOOL apple=CCPAppleID(key.UTF8String);
        int index=apple || CCPVPN112(key.UTF8String)?CCVModule(key.UTF8String):-1;
        if (index<0 || index==23 || index==26) {
            NSURL *url=CCField(CCField(instances[key],@"metadata"),@"moduleBundleURL");
            if ([url isKindOfClass:NSURL.class] && url.fileURL) {
                if (CCPVPN112(url.lastPathComponent.UTF8String)) index=CCVVPN112;
                else if (apple && [url.path.stringByStandardizingPath hasPrefix:@"/System/Library/"]) {
                    int bundle=CCVModule(url.lastPathComponent.UTF8String);
                    if (bundle>0) index=bundle;
                }
            }
        }
        if (index>0) identifiers[key]=@(index);
    }
}
// Track the system's actual views across reparenting during expansion.
// Only weak references are kept. No module is constructed or selected here.
static int slotFor(id owner) {
    NSString *name=CCField(owner,@"moduleIdentifier");
    if (![name isKindOfClass:NSString.class]) return -1;
    NSNumber *slot=identifiers[name] ?: deviceSlots112[name];
    if (!slot && !CCPAppleID(name.UTF8String) && !CCPVPN112(name.UTF8String) &&
        ![name isEqual:@"com.saoqiang.controllcenter.musicplus"]) return -1;
    int i=slot?slot.intValue:CCVModule(name.UTF8String);
    if (!slot && i>0 && i<CCVCount && i!=23 && i!=26) identifiers[name]=@(i);
    return i;
}
static UIView *childView(UIView *view,NSString *key) {
    if (!view || (![view respondsToSelector:NSSelectorFromString(key)] &&
        !class_getInstanceVariable(view.class,[@"_" stringByAppendingString:key].UTF8String))) return nil;
    id child=CCField(view,key);
    return [child isKindOfClass:UIView.class] && child!=view && [child isDescendantOfView:view]?child:nil;
}
static BOOL sameSize(UIView *a,UIView *b) {
    CGSize p=a.bounds.size,q=b.bounds.size;
    return CCVMatches(p.width,p.height,q.width,q.height);
}
static UIView *tileFor(UIView *content) {
    Class tile=objc_lookUpClass("CCUIContentModuleContainerView");
    UIView *v=content.superview;
    for (int d=0;v && d<12;d++,v=v.superview) if ([v isKindOfClass:tile]) return v;
    return nil;
}
static UIView *activeMaterial(UIView *content) {
    UIView *material=childView(content,@"moduleMaterialView");
    if (!material || material.hidden || material.alpha<=.01) return nil;
    if (content==expandedContent && !sameSize(material,content) &&
        material.bounds.size.width>=compactSize.width && material.bounds.size.height>=compactSize.height &&
        material.bounds.size.width<=root.bounds.size.width+1 &&
        material.bounds.size.height<=root.bounds.size.height+1 &&
        (material.bounds.size.width>compactSize.width+1 || material.bounds.size.height>compactSize.height+1))
        return material;
    if (!sameSize(material,content)) return nil;
    CGRect r=[material convertRect:material.bounds toView:content];
    return fabs(CGRectGetMinX(r)-CGRectGetMinX(content.bounds))<=1 &&
           fabs(CGRectGetMinY(r)-CGRectGetMinY(content.bounds))<=1?material:nil;
}
static UIView *moduleHost(UIView *content,int slot) {
    if (!content || content.hidden || !CCVValidBounds(content.bounds.size.width,content.bounds.size.height)) return nil;
    UIView *material=activeMaterial(content);
    // Focus may replace a tile with an unbacked full-screen list.
    // Never decorate that list with the old compact tile at its origin.
    if (slot==4 && (expandedSlot==4 || CCExpanded(content))) return nil;
    if (slot==2 || slot==3) {
        UIView *slider=levelSliders[slot-2];
        if (slider && !slider.hidden && ([slider isDescendantOfView:content] ||
            (slider.window==content.window && tileFor(slider) && tileFor(slider)==tileFor(content))) &&
            CCVValidBounds(slider.bounds.size.width,slider.bounds.size.height)) return slider;
        // A missing or split control is never a reason to cover its header.
        if (expandedSlot==slot || CCExpanded(content)) return nil;
    }
    return material ?: content;
}
// The selected Orientation Lock background is slightly inset on some
// themes. Clip our image to that actual rect without moving the button,
// changing its own mask, or altering the outer corners of a joined row.
static UIView *orientationHighlight(UIView *host,CGRect *rect) {
    UIView *content=moduleContents[5],*button=orientationButton;
    if (!button || !content || !host || button.window!=host.window ||
        !CCVTintVisibleIn(button,content) || CCPGroupedView(button) ||
        ![button isKindOfClass:UIControl.class] || ![(UIControl *)button isSelected]) return nil;
    UIView *fill=childView(button,@"highlightedBackgroundView");
    if (!fill || fill.hidden || fill.superview!=button || [fill isKindOfClass:UIControl.class]) return nil;
    CGRect target=[fill convertRect:fill.bounds toView:host];
    CGRect b=host.bounds;
    if (!CCVValidBounds(target.size.width,target.size.height) || !isfinite(target.origin.x) ||
        !isfinite(target.origin.y) || target.size.width<b.size.width*.80 ||
        target.size.height<b.size.height*.80 || target.size.width>b.size.width+2 ||
        target.size.height>b.size.height+2 || fabs(CGRectGetMidX(target)-CGRectGetMidX(b))>4 ||
        fabs(CGRectGetMidY(target)-CGRectGetMidY(b))>4) return nil;
    if (rect) *rect=CGRectIntersection(target,b);
    return fill;
}
static BOOL expandedVideo(int slot,UIView *host) {
    if (expandedSlot==slot || CCExpanded(moduleContents[slot])) return YES;
    if (slot!=2 && slot!=3) return NO;
    return host==levelSliders[slot-2] && (CCVolumeTrackExpanded(host) || host.bounds.size.height>210);
}
BOOL CCVFrontReadout(UIView *slider,BOOL bright) {
    int index=bright?0:1;
    CCPVolumeFace *face=surfaces[index+2].volumeFace;
    if (!face || !face.superview || face.hidden || slider!=levelSliders[index]) return NO;
    return slider==face.superview || [slider isDescendantOfView:face.superview];
}
BOOL CCVSliderMovie(UIView *slider,BOOL brightness) {
    CCVSurface *s=surfaces[brightness?2:3];
    return s.movie && s.host==slider && !s.base.hidden && s.base.superlayer!=nil;
}
static void updateNativeLevel(CCVSurface *s,UIView *slider) {
    if (!s.meterFill) { if (s.meter) [s clearMeter];return; }
    if (s.host!=slider || ![s.meterFill isDescendantOfView:slider]) {
        [s clearMeter];schedule();return;
    }
    id level=CCField(slider,@"value");
    double raw=[level isKindOfClass:NSNumber.class]?[level doubleValue]:NAN;
    [s updateMeter:raw scale:slider.window.screen.scale];
}
static void styleLevel(CCVSurface *surface,int slot,UIView *host) {
    if (host!=levelSliders[slot-2]) return;
    BOOL expanded=surface.movie && expandedVideo(slot,host);
    UIView *wide=CCWideFillView(host);
    if (wide && surface.anchor==wide) CCWideVideoTint(wide,surface.movie,expanded);
    if (surface.meterFill || surface.meter) {
        surface.meterExpanded=expanded;
        updateNativeLevel(surface,host);
    }
}
static void syncGeometry(CCVSurface *surface,int slot) {
    UIView *host=surface.cover ?: surface.host;
    if (!host) return;
    CALayer *layer=surface.base;
    CGRect frame=host.bounds;
    CCPVolumeFace *face=surface.volumeFace;
    if (face && (slot==2 || slot==3)) {
        if (!CGRectEqualToRect(face.frame,frame)) face.frame=frame;
        UIView *track=levelSliders[slot-2];
        [face connectTrack:track expanded:expandedVideo(slot,host)];
    }
    if (surface.backing && surface.backing!=host &&
        [surface.backing isDescendantOfView:host]) frame=surface.backing.bounds;
    UIView *active=slot==5?orientationHighlight(host,&frame):nil;
    CGFloat w=frame.size.width,h=frame.size.height;
    if (!CCVValidBounds(w,h)) {layer.hidden=YES;face.hidden=YES;return;}
    if (layer.hidden) layer.hidden=NO;
    if (surface.slot && layer.contentsScale!=UIScreen.mainScreen.scale) layer.contentsScale=UIScreen.mainScreen.scale;
    if (!CGRectEqualToRect(layer.frame,frame)) layer.frame=frame;
    if (!CGRectEqualToRect(surface.shade.frame,layer.bounds)) surface.shade.frame=layer.bounds;
    if (surface.video && !CGRectEqualToRect(surface.video.frame,layer.bounds)) surface.video.frame=layer.bounds;
    if (!slot) return;
    UIView *content=moduleContents[slot];
    BOOL custom=CCFlag(CCActive(),@"ccbRadiusEnabled");
    CGFloat radius=host.layer.cornerRadius;
    unsigned outer=15;
    if (sameSize(content,host)) {
        outer=(unsigned)content.layer.maskedCorners;
        if (!radius) radius=content.layer.cornerRadius;
    }
    if (!radius && sameSize(host,host.superview)) radius=host.superview.layer.cornerRadius;
    if ((slot==2 || slot==3) && host==levelSliders[slot-2]) {
        styleLevel(surface,slot,host);
        UIView *wide=CCWideFillView(host);
        if (wide) radius=wide.layer.cornerRadius;
        else if (!custom && [host respondsToSelector:sel_registerName("continuousSliderCornerRadius")]) {
            id value=CCField(host,@"continuousSliderCornerRadius");
            if ([value isKindOfClass:NSNumber.class] && [value doubleValue]>0) radius=[value doubleValue];
        }
        if (!radius && !custom) radius=childView(host,@"backgroundView").layer.cornerRadius ?: MIN(w,h)*.26;
    }
    if (custom) radius=CCNumber(CCActive()[@"ccbRadiusValue"],19,0,38);
    if (!custom && !radius && !host.layer.mask && !content.layer.mask)
        radius=MIN(19,MIN(w,h)*.26);
    if (active && active.layer.cornerRadius>0) radius=active.layer.cornerRadius;
    CCVShape shape=CCVClipShape(w,h,radius,(unsigned)host.layer.maskedCorners,outer);
    if (layer.cornerRadius!=shape.radius) layer.cornerRadius=shape.radius;
    if (layer.maskedCorners!=shape.corners) layer.maskedCorners=shape.corners;
    NSString *curve=active?active.layer.cornerCurve:(custom?kCACornerCurveContinuous:host.layer.cornerCurve);
    if (curve && ![layer.cornerCurve isEqual:curve]) layer.cornerCurve=curve;
    if (face) {
        if (face.layer.cornerRadius!=layer.cornerRadius) face.layer.cornerRadius=layer.cornerRadius;
        if (face.layer.maskedCorners!=layer.maskedCorners) face.layer.maskedCorners=layer.maskedCorners;
        if (![face.layer.cornerCurve isEqual:layer.cornerCurve]) face.layer.cornerCurve=layer.cornerCurve;
        [face updateLevel];
    }
}
static void relayout(int slot,UIView *host) {
    if (!CCVCanLayout(flow) || busy || !choice[slot]) return;
    CCVSurface *s=surfaces[slot];
    if (slot==4 && expandedSlot==4) {schedule();return;}
    if ((slot==2 || slot==3) && s && s.host!=host) {schedule();return;}
    if (s) {
        [CATransaction begin];[CATransaction setDisableActions:YES];
        if (!host || s.host!=host) s.base.hidden=YES;
        else syncGeometry(s,slot);
        [CATransaction commit];
    }
    schedule();
}
void CCVExpansion(id owner,BOOL opening) {
    if (!NSThread.isMainThread || !owner || remoteVolume) return;
    nativeSheet=opening;
    if (!opening) sheetSettled=NO;
    if (opening) {invalidateFocus();followPanel();}
    if (!opening) CCVRecognitionSheet(nil);
    else if (slotFor(owner)==10) {
        UIView *container=moduleContents[10];
        if (!container && [owner isKindOfClass:UIViewController.class])
            container=findContent([owner viewIfLoaded],0);
        if (container) CCVRecognitionSheet(container);
    }
    if (!hasModules) return;
    if (!opening) {
        if (expandedOwner && expandedOwner!=owner) return;
        expandedOwner=nil;expandedSlot=0;expandedContent=nil;compactSize=CGSizeZero;
        schedule();return;
    }
    int slot=slotFor(owner);
    if (splitVideo112 && slot==1) schedule();
    if (slot<=0 || slot>=CCVCount || !choice[slot]) return;
    UIView *content=moduleContents[slot];
    if (!content && [owner isKindOfClass:UIViewController.class])
        content=findContent([owner viewIfLoaded],0);
    expandedOwner=owner;expandedSlot=slot;expandedContent=content;
    compactSize=content.bounds.size;
    relayout(slot,moduleHost(content,slot));
}
// Some system modules move the content container out of the collection
// before the collection delegate is called. Use the native container
// transition as a second source of identity in that short window.
void CCVContentTransition(UIView *content,BOOL expanded,BOOL completed) {
    if (!NSThread.isMainThread || remoteVolume || !CCVCanLayout(flow)) return;
    if (expanded || completed) nativeSheet=expanded;
    sheetSettled=completed && expanded;
    if (completed || !expanded) schedule();
    if (expanded) {invalidateFocus();followPanel();}
    if (!expanded && completed) CCVRecognitionSheet(nil);
    else if (expanded && (slotFor(tileFor(content))==10 || moduleContents[10]==content)) CCVRecognitionSheet(content);
    else if (expanded && completed) CCVRecognitionRefresh();
    if (!hasModules) return;
    if (!expanded && !completed) return;
    if (!expanded) {
        if (expandedContent==content) {
            expandedSlot=0;expandedOwner=nil;expandedContent=nil;compactSize=CGSizeZero;
        }
        CCVContentLayout(content);schedule();return;
    }
    int slot=slotFor(tileFor(content));
    if (slot<=0) for (int i=1;i<CCVCount;i++) if (moduleContents[i]==content) {slot=i;break;}
    if (slot<=0 || slot>=CCVCount || !choice[slot]) return;
    if (content!=expandedContent && !completed) compactSize=content.bounds.size;
    if (expandedSlot!=slot || !expandedOwner)
        expandedOwner=CCController(content,@"CCUIContentModuleContainer");
    expandedSlot=slot;expandedContent=content;moduleContents[slot]=content;
    relayout(slot,moduleHost(content,slot));
}
// Candidates are populated only by the two known CC slider paths. iOS
// can lay out a hidden compact track after the expanded control appears.
static BOOL serviceTrackVisible(UIView *slider) {
    if (!slider || !slider.window || slider.window.hidden ||
        !CCVValidBounds(slider.bounds.size.width,slider.bounds.size.height)) return NO;
    BOOL volume=NO;
    for (UIView *a=slider;a;a=a.superview) {
        if (a.hidden || a.alpha<.005 || CCNamed(a,@"HUD") || CCNamed(a,@"LockScreen") ||
            CCNamed(a,@"NowPlaying") || CCNamed(a,@"TransportControl")) return NO;
        if (CCNamed(a,@"MRUVolumeView") || CCNamed(a,@"MRUControlCenter") ||
            CCNamed(a,@"VolumeModule") || CCNamed(a,@"MediaControlsVolumeSliderView")) volume=YES;
    }
    return (volume || CCController(slider,@"MRUVolumeViewController")) &&
        CGRectIntersectsRect([slider convertRect:slider.bounds toView:slider.window],slider.window.bounds);
}
static BOOL detachedVolume(UIView *track,UIView *overlay);
static BOOL visible(UIView *view,UIView *overlay);
static int rankTrack(UIView *track,UIView *overlay,UIView *grid) {
    if (!track || !track.window || track.window.hidden || track.hidden || track.alpha<.005) return 0;
    BOOL service=serviceTrackVisible(track);
    BOOL detached=!remoteVolume && service && detachedVolume(track,overlay);
    if (remoteVolume && !service) return 0;
    if (!remoteVolume && !detached && (!overlay || !visible(track,overlay))) return 0;
    UIView *content=moduleContents[3],*expanded=expandedContent;
    BOOL inside=content && [track isDescendantOfView:content];
    BOOL primary=grid && [track isDescendantOfView:grid];
    BOOL zoomed=expandedSlot==3 && expanded && [track isDescendantOfView:expanded];
    BOOL inPanel=overlay && [track isDescendantOfView:overlay];
    if (!remoteVolume && !inside && !zoomed && !detached && !inPanel) return 0;
    for (UIView *v=track;v && v!=overlay;v=v.superview) {
        if (v.hidden || v.alpha<.005 || CCNamed(v,@"HUD") || CCNamed(v,@"LockScreen") ||
            CCNamed(v,@"NowPlaying") || CCNamed(v,@"TransportControl")) return 0;
    }
    UIView *tile=tileFor(track);
    if (tile) {
        int slot=slotFor(tile);
        if (slot>0 && slot!=3) return 0;
        if (slot==3) inside=YES;
    }
    CCVTrackInfo info={YES,NO,inside,primary,zoomed,detached,service,CCWideFillView(track)!=nil,
        track.bounds.size.width,track.bounds.size.height};
    return CCVTrackScore(info);
}
static UIView *bestVolume(UIView *overlay,UIView *grid) {
    UIView *best=nil;
    int highest=0;
    for (UIView *track in volumeTracks.allObjects) {
        int score=rankTrack(track,overlay,grid);
        if (score>highest || (score>0 && score==highest && track==levelSliders[1])) {
            highest=score;best=track;
        }
    }
    return best;
}
static void remoteRefresh(void) {
    if (!remoteVolume || busy) return;
    if (peerState==CCVRemoteParked) {
        // A late notification must not create a remote surface by itself.
        if (!choice[3] || !root.window || root.window.hidden) {
            if (flow.phase!=CCVHidden) finishHidden();
            return;
        }
        if (CCVHoldVolume(&volumeExit,flow.phase,YES,NO,YES,0)) {
            heldVolume=levelSliders[1];surfaces[3].volumeFace.holdPresentation=YES;
        }
        return;
    }
    BOOL resume=volumeExit.held && peerState!=0;
    releaseVolumeExit(resume);
    if (resume) for (CCVStream *stream in streams.allValues) [stream resumeIfParked];
    UIView *track=bestVolume(nil,nil);
    levelSliders[1]=track;
    BOOL ready=choice[3] && configured && serviceTrackVisible(track);
    CCVClip *clip=choice[3]?clips[choice[3]]:nil;
    if (ready && !clip) prepare(choice[3],NO);
    publishVolume(!ready || !clip.thumbnail || clip.failed?CCVRemoteOff:
        clip.movieURL && !clip.failed?CCVRemoteMovie:CCVRemotePoster);
    if (!ready || !peerState || clip.failed) {
        // A failed remote reader must not reopen solely because its own
        // "off" message was acknowledged. Retry only on a fresh request.
        if (ready && clip.failed && peerState) {
            reportVolume(CCVolumeReaderError);
            schedule();return;
        }
        if (flow.phase!=CCVHidden) finishHidden();
        return;
    }
    root=track;
    if (CCVMoveTo(&flow,CCVPresented)) {queued=NO;volumeHealth=CCVolumeUnknown;}
    schedule();
}
void CCVSliderRemoved(UIView *slider) {
    if (!NSThread.isMainThread || !slider) return;
    [volumeTracks removeObject:slider];
    for (int i=0;i<2;i++) if (levelSliders[i]==slider) {
        levelSliders[i]=nil;
        if (remoteVolume) remoteRefresh();
        else relayout(i+2,nil);
    }
}

void CCLevelThemeRefreshFaces(void) {
    if (!NSThread.isMainThread) return;
    for (int slot=2;slot<=3;slot++) [surfaces[slot].volumeFace refreshArtwork];
}
void CCVVolumeValueChanged(UIView *slider) {
    if (!NSThread.isMainThread || busy || !slider || !CCVCanLayout(flow) || CCVHoldVolumeArtwork(slider)) return;
    int slot=slider==levelSliders[0]?2:slider==levelSliders[1]?3:0;
    if (!slot || !choice[slot]) return;
    CCVSurface *s=surfaces[slot];
    [s.volumeFace updateLevel];
    if (s.meterFill || s.meter) {
        [CATransaction begin];[CATransaction setDisableActions:YES];
        updateNativeLevel(s,slider);
        [CATransaction commit];
    }
}
void CCVSliderLayout(UIView *slider,BOOL bright,BOOL singleTrack) {
    if (!NSThread.isMainThread || !hasModules) return;
    int index=bright?0:1,slot=2+index;
    if (!choice[slot] || (!bright && volumeExit.held)) return;
    UIView *prior=levelSliders[index];
    if (!singleTrack || !slider.window) {
        CCVSliderRemoved(slider);return;
    }
    if (!bright) {
        if (!volumeTracks) volumeTracks=[NSHashTable weakObjectsHashTable];
        BOOL added=![volumeTracks containsObject:slider];
        if (added) [volumeTracks addObject:slider];
        if (remoteVolume) {
            if (added || prior!=slider || flow.phase==CCVHidden || !serviceTrackVisible(slider)) remoteRefresh();
            if (flow.phase==CCVHidden || root!=slider) return;
        } else if (slider!=prior) {
            // Do not hide the active track on a callback from a second
            // volume view. Re-evaluate the set in one coalesced pass.
            if (added || !prior.window || prior.hidden || prior.alpha<=.005 ||
                (expandedSlot==3 && expandedContent && [slider isDescendantOfView:expandedContent] &&
                 ![prior isDescendantOfView:expandedContent])) schedule();
            return;
        }
    } else {
        if (root && slider.window!=root.window) return;
        UIView *owner=moduleContents[slot];
        if (prior!=slider && prior.window && owner && [prior isDescendantOfView:owner] &&
            ![slider isDescendantOfView:owner] && expandedSlot!=slot) return;
        levelSliders[index]=slider;
    }
    // Value changes must not rescan all tiles during a drag. A change of
    // backing, size, corner style or host still receives a fresh layout.
    CCVSurface *surface=surfaces[slot];
    if (slot==3 && surface.volumeFace && preferVolumeTile && surface.host!=slider)
        CCVVolumeValueChanged(slider);
    if (slot==3 && preferVolumeTile && surface.blended && surface.host.window &&
        prior==slider && !nativeSheet && !expandedSlot && !slider.hidden &&
        [slider isDescendantOfView:surface.host]) return;
    if (surface.meterFill && surface.meterFill!=childView(slider,@"backgroundFillView")) {
        [surface clearMeter];schedule();return;
    }
    if (prior==slider && surface.host==slider && !surface.base.hidden &&
        !slider.hidden && slider.alpha>.005 &&
        CGRectEqualToRect((surface.backing ?: slider).bounds,surface.base.frame) &&
        surface.base.superlayer==(surface.backing ?: slider).layer && !busy && CCVCanLayout(flow)) {
        UIView *wide=CCWideFillView(slider);
        UIView *fill=surface.dimmed;
        if (((wide && wide==surface.anchor) || (!wide && !CCNamed(surface.anchor,@"HorizontalFill"))) &&
            (!fill || fabs(fill.alpha-surface.appliedAlpha)<.001 || CCWideIsTracking(slider))) {
            [CATransaction begin];[CATransaction setDisableActions:YES];
            syncGeometry(surface,slot);
            [CATransaction commit];
            return;
        }
    }
    relayout(slot,slider);
}
void CCVTintControlChanged(void) {
    if (NSThread.isMainThread && hasModules) schedule();
}
void CCVConnectionChanged(void) {
    if (NSThread.isMainThread && (choice[1] || choice[4] || splitVideo112)) schedule();
}
void CCVButtonLayout(UIView *button) {
    if (!NSThread.isMainThread || !hasModules || !CCVCanLayout(flow) || busy) return;
    int slot=slotFor(tileFor(button));
    if (slot<4 || slot>=CCVCount || !choice[slot]) {
        slot=0;
        for (int i=4;i<CCVCount;i++) if (choice[i] && moduleContents[i] &&
            [button isDescendantOfView:moduleContents[i]]) {slot=i;break;}
        if (!slot) return;
    }
    if (slot==5) orientationButton=button;
    UIView *content=moduleContents[slot];
    if (slot==5 && content && [button isDescendantOfView:content])
        relayout(slot,moduleHost(content,slot));
    else schedule();
}
void CCVContentLayout(UIView *content) {
    if (!NSThread.isMainThread || !hasModules) return;
    UIView *tile=tileFor(content);
    if (tile && [contents objectForKey:tile]!=content) [contents setObject:content forKey:tile];
    int slot=content==expandedContent?expandedSlot:slotFor(tile);
    if (slot<=0 && expandedSlot && expandedOwner && CCController(content,@"CCUIContentModuleContainer")==expandedOwner)
        slot=expandedSlot;
    if (slot<=0 || slot>=CCVCount || !choice[slot]) return;
    if (expandedSlot==slot && (!tile || CCExpanded(content) || !expandedContent)) expandedContent=content;
    moduleContents[slot]=content;
    relayout(slot,moduleHost(content,slot));
}
void CCVGridLayout(UIView *collection) {
    if (!NSThread.isMainThread || !configured || !CCVCanLayout(flow)) return;
    // A wallpaper-only grid can relayout repeatedly during a swipe.
    // Geometry and window changes still go through CCVOverlayLayout.
    if (!hasModules && choice[0] && collection && collection==panelGrid &&
        flow.phase==CCVPresented && surfaces[0].cover.window &&
        surfaces[0].cover.window==collection.window &&
        panelWitness[0].superview==collection && panelWitness[1].superview==collection &&
        !panelWitness[0].hidden && !panelWitness[1].hidden &&
        [collection isDescendantOfView:surfaces[0].cover.superview]) {
        CCVOverlayLayout(currentController);
        return;
    }
    schedule();
}
static UIView *findContent(UIView *v,int depth) {
    if (depth>8 || [v isKindOfClass:UIControl.class] || [v isKindOfClass:UIImageView.class]) return nil;
    if ([v isKindOfClass:objc_lookUpClass("CCUIContentModuleContentContainerView")]) return v;
    for (UIView *child in v.subviews) {
        UIView *found=findContent(child,depth+1);
        if (found) return found;
    }
    return nil;
}
// Start from the nearest candidate. Discard it if a clipping, translated
// or scrolling ancestor could hide part of the full Control Center.
static UIView *backgroundHost(UIView *overlay,UIView *grid,UIView **below,UIScrollView **scroll) {
    UIView *host=nil;
    for (UIView *v=grid;v && v!=overlay;v=v.superview) {
        UIView *parent=v.superview;
        if ([v isKindOfClass:UIScrollView.class] && !*scroll) *scroll=(UIScrollView *)v;
        if (!parent) break;
        if (parent==overlay) {
            if (!host) {host=parent;*below=v;}
            break;
        }
        CGRect box=parent.bounds;
        CGRect target=[overlay convertRect:overlay.bounds toView:parent];
        if ([parent isKindOfClass:UIScrollView.class] || parent.layer.mask ||
            (parent.clipsToBounds && parent.layer.cornerRadius>0) ||
            !CATransform3DIsIdentity(parent.layer.transform) ||
            !CATransform3DIsIdentity(parent.layer.sublayerTransform) ||
            !CCVCoversPanel(box.origin.x,box.origin.y,box.size.width,box.size.height,
                            target.origin.x,target.origin.y,target.size.width,target.size.height)) {
            host=nil;*below=nil;continue;
        }
        if (!host) {host=parent;*below=v;}
    }
    return host;
}
@interface CCVPanelCover : UIView
@property(nonatomic,weak) CCVSurface *surface;
@end
@implementation CCVPanelCover
- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (self.window || !self.superview || flow.phase==CCVHidden || busy) return;
    // A still poster has no reader to report a vanished window. Wait one
    // main-loop turn in case this is just a move to another UIKit host.
    uint64_t ticket=flow.generation;
    __weak CCVPanelCover *weakCover=self;
    dispatch_async(dispatch_get_main_queue(),^{
        CCVPanelCover *cover=weakCover;
        if (CCVWindowLost(flow,ticket,cover && surfaces[0].cover==cover,
                         cover.window!=nil,root.window && !root.window.hidden)) finishHidden();
    });
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CCVSurface *s=self.surface;
    if (!s || s.cover!=self) return;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    syncGeometry(s,0);
    [CATransaction commit];
}
@end
static BOOL visible(UIView *view,UIView *overlay) {
    if (!view || view.hidden || !view.window || view.window!=overlay.window || CGRectIsEmpty(view.bounds)) return NO;
    // Clip only to the scroll view we actually observe. Include the next
    // 12 pt on either edge so crossing the scroll threshold never flashes.
    UIScrollView *watched=(flow.phase==CCVPresented && !nativeSheet && !expandedSlot)?events.scroll:nil;
    for (UIView *p=view.superview;p && p!=overlay;p=p.superview) {
        if (p.hidden) return NO;
        if (p==watched && p.clipsToBounds &&
            !CGRectIntersectsRect([view convertRect:view.bounds toView:p],CGRectInset(p.bounds,-12,-12))) return NO;
    }
    CGRect rect=[view convertRect:view.bounds toView:overlay];
    return CGRectIntersectsRect(rect,overlay.bounds);
}
// Only skip the redundant reader when MusicPlus actually covers the full
// lower plane. Keep both for transparency, separate windows, clipped corners,
// expanded sheets and transitions. No assumptions based on settings alone.
static BOOL coveredMusic119(UIView *host) {
    UIView *cover=musicCover119;
    if (!host || !cover || flow.phase!=CCVPresented || nativeSheet || expandedSlot ||
        host!=moduleContents[16] || !cover.window || cover.window!=host.window ||
        ![cover isDescendantOfView:host] || cover==host || cover.layer.cornerRadius>0 ||
        !CGRectContainsRect([cover convertRect:cover.bounds toView:host],host.bounds)) return NO;
    for (UIView *v=cover;v && v!=host;v=v.superview) {
        CALayer *l=v.layer;
        if (v.hidden || v.alpha<1 || l.mask || l.hidden || l.opacity<1 || l.zPosition<0 ||
            !CATransform3DIsIdentity(l.transform) || l.animationKeys.count ||
            (v.clipsToBounds && (l.cornerRadius>0 ||
             !CGRectContainsRect([v convertRect:v.bounds toView:host],host.bounds)))) return NO;
    }
    return YES;
}
// System Focus owns both the items and their order. Track their views
// weakly, including entries created/reused while the sheet scrolls.
static __weak UIView *focusRoot;
static NSHashTable<UIView *> *activityControls;
static BOOL focusDirty;
static void invalidateFocus(void) { focusDirty=YES; }
static __weak UIView *activityTree;
void CCVFocusLayout(UIView *view,BOOL controller) {
    if (!NSThread.isMainThread || !view || remoteVolume) return;
    if (controller) focusRoot=view;
    else if (choice[4]) {
        if (!activityControls) activityControls=[NSHashTable weakObjectsHashTable];
        [activityControls addObject:view];
    }
    focusDirty=YES;
    if (!choice[4] || !CCVCanLayout(flow)) return;
    // Fallback for a differently named bundle with a real Focus controller.
    if (!expandedSlot && nativeSheet && view.window==root.window) {
        UIView *v=view;
        while (v && !CCNamed(v,@"CCUIContentModuleContentContainerView")) v=v.superview;
        if (v && (CCExpanded(v) || v.bounds.size.height>160)) {
            expandedSlot=4;expandedContent=v;moduleContents[4]=v;
            expandedOwner=CCController(v,@"CCUIContentModuleContainer");
        }
    }
    schedule();
}
static BOOL focusCandidate(UIView *v,UIView *panel) {
    BOOL activity=CCNamed(v,@"ActivityControl") || CCNamed(v,@"ActivityCell") ||
        CCNamed(v,@"ActivityView") || CCNamed(v,@"FocusMode") || CCNamed(v,@"ModeControl");
    BOOL generic=[v isKindOfClass:UIControl.class] || [v isKindOfClass:UITableViewCell.class] ||
        [v isKindOfClass:UICollectionViewCell.class];
    CGSize size=v.bounds.size;
    return CCVActivityFits(size.width,size.height,panel.bounds.size.width,activity,generic,
        CCNamed(v,@"AddActivity") || CCNamed(v,@"Create") || CCNamed(v,@"AddFocus"));
}
static NSHashTable<UIView *> *activityCandidates;
static void collectActivities(UIView *v,UIView *panel,int depth,int *remaining) {
    if (!v || depth<0 || --*remaining<0 || [v isKindOfClass:UILabel.class] ||
        [v isKindOfClass:UIImageView.class]) return;
    if (focusCandidate(v,panel)) [activityCandidates addObject:v];
    for (UIView *child in v.subviews) collectActivities(child,panel,depth-1,remaining);
}
static NSArray<UIView *> *visibleActivities(UIView *overlay,UIScrollView **watch) {
    if (expandedSlot!=4 || !choice[4]) {activityTree=nil;activityCandidates=nil;return nil;}
    UIView *tree=focusRoot;
    if (!tree || tree.window!=overlay.window || tree.bounds.size.height<128) tree=expandedContent;
    if (!activityCandidates.count || tree!=activityTree || focusDirty) {
        activityTree=tree;focusDirty=NO;
        activityCandidates=[NSHashTable weakObjectsHashTable];
        int remaining=560;
        collectActivities(tree,overlay,15,&remaining);
        for (UIView *row in activityControls.allObjects)
            if (row && row.window==overlay.window && focusCandidate(row,overlay)) [activityCandidates addObject:row];
    }
    NSMutableArray *rows=[NSMutableArray array];
    // Pin this pass only. A reused or released control must never turn
    // into a nil argument for a UIKit ancestor check or an array insert.
    for (UIView *item in activityCandidates.allObjects) {
        if (!item || !visible(item,overlay) || !focusCandidate(item,overlay)) continue;
        BOOL skip=NO;
        for (UIView *a=item;a && a!=overlay;a=a.superview) {
            if (a.hidden || a.alpha<.005) {skip=YES;break;}
            if ([a isKindOfClass:UIScrollView.class]) {
                *watch=(UIScrollView *)a;
                if (!CGRectIntersectsRect([item convertRect:item.bounds toView:a],a.bounds)) {skip=YES;break;}
            }
        }
        if (skip) continue;
        // A cell and its inner control may represent the same mode.
        // Prefer the innermost full-size foreground control.
        for (NSUInteger n=0;n<rows.count;n++) {
            UIView *other=rows[n];
            if ([other isDescendantOfView:item]) {skip=YES;break;}
            if ([item isDescendantOfView:other]) {rows[n]=item;skip=YES;break;}
        }
        if (!skip) [rows addObject:item];
    }
    [rows sortUsingComparator:^NSComparisonResult(UIView *a,UIView *b) {
        CGFloat y1=[a convertPoint:a.bounds.origin toView:overlay].y;
        CGFloat y2=[b convertPoint:b.bounds.origin toView:overlay].y;
        return y1<y2?NSOrderedAscending:y1>y2?NSOrderedDescending:NSOrderedSame;
    }];
    return rows;
}
static void tintTile(CCVSurface *s,UIView *content,int slot,BOOL expanded) {
    CCVTintKind mode=CCVTintFor(slot,s.movie);
    if (mode!=CCVTintToggle) {
        [s.tint clear];s.tint=nil;return;
    }
    if (!s.tint) s.tint=[CCVTileTint new];
    [s.tint applyTo:content video:s.base slot:slot expanded:expanded];
}
void CCVRefreshPowerTint(void) {
    if (remoteVolume || !configured || !choice[CCPPowerSlot] || !CCVCanLayout(flow)) return;
    CCVSurface *s=surfaces[CCPPowerSlot];
    UIView *content=moduleContents[CCPPowerSlot];
    if (!s.movie || !content.window || s.base.hidden || !s.base.superlayer ||
        !s.host.window || s.host.window!=content.window) return;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    tintTile(s,content,CCPPowerSlot,expandedVideo(CCPPowerSlot,s.host));
    [CATransaction commit];
}
static void placeActivity(CCVSurface *s,UIView *item,id poster) {
    s.slot=4;
    [s dim:nil to:1];
    UIView *host=[item isKindOfClass:UITableViewCell.class]?[(UITableViewCell *)item contentView]:
        [item isKindOfClass:UICollectionViewCell.class]?[(UICollectionViewCell *)item contentView]:item;
    CGRect frame=host.bounds;
    UIView *material=nil;
    for (UIView *v in host.subviews) {
        if (v.hidden || v.alpha<.01 || [v isKindOfClass:UIControl.class]) continue;
        if (!(CCNamed(v,@"Background") || CCNamed(v,@"Material") ||
              [v isKindOfClass:UIVisualEffectView.class])) continue;
        if (v.bounds.size.width<frame.size.width*.76 || v.bounds.size.height<frame.size.height*.6) continue;
        CGRect r=CGRectIntersection(frame,[v convertRect:v.bounds toView:host]);
        if (CGRectIsEmpty(r)) continue;
        __block BOOL hasText=NO;
        CCVisit(v,4,^(UIView *child){
            if ([child isKindOfClass:UILabel.class] || [child isKindOfClass:UIControl.class] ||
                [child isKindOfClass:UIImageView.class]) hasText=YES;
        });
        frame=r;
        if (!hasText) material=v;
        break;
    }
    CALayer *layer=s.base;
    layer.name=@"CCPFocusRowVideo";
    if (layer.superlayer!=host.layer || s.anchor!=material ||
        (!material && host.layer.sublayers.firstObject!=layer)) {
        [layer removeFromSuperlayer];
        if (material && material.layer.superlayer==host.layer) [host.layer insertSublayer:layer above:material.layer];
        else [host.layer insertSublayer:layer atIndex:0];
    }
    s.anchor=material;s.host=host;layer.hidden=NO;
    layer.frame=frame;
    s.volumePoster=s.movie?poster:nil;
    layer.contents=s.movie && s.volumeLive?nil:poster;
    layer.cornerCurve=material.layer.cornerCurve ?: kCACornerCurveCircular;
    layer.cornerRadius=CCVPill(frame.size.width,frame.size.height,material.layer.cornerRadius ?: host.layer.cornerRadius);
    layer.maskedCorners=15;layer.opacity=s.movie?1:.78;
    s.shade.frame=layer.bounds;s.shade.opacity=s.movie?.085:.38;
    tintTile(s,item,4,YES);
    if (s.video) s.video.frame=layer.bounds;
}
static void trimActivities(NSUInteger count) {
    while (moreActivities.count>count) {
        [moreActivities.lastObject detach];
        [moreActivities removeLastObject];
    }
}
static void shareActivities(NSArray<UIView *> *rows,CCVSurface *first,CCVClip *clip) {
    trimActivities(rows.count?rows.count-1:0);
    if (rows.count<2 || !first) return;
    if (!moreActivities) moreActivities=[NSMutableArray array];
    for (NSUInteger n=1;n<rows.count;n++) {
        if (moreActivities.count<n) [moreActivities addObject:[CCVSurface new]];
        CCVSurface *s=moreActivities[n-1];
        if (![s.key isEqual:first.key]) {[s bind:nil];s.key=first.key;}
        if (s.movie!=first.movie) { [s bind:nil];s.volumeLive=NO;s.movie=first.movie; }
        placeActivity(s,rows[n],clip.thumbnail);
        [s bind:first.stream];
    }
}

static BOOL detachedVolume(UIView *track,UIView *overlay) {
    UIView *container=moduleContents[3];
    if (remoteVolume || !track || !overlay || !track.window || track.window==overlay.window ||
        track.window.screen!=overlay.window.screen || !visible(container,overlay) ||
        !serviceTrackVisible(track)) return NO;
    id<UICoordinateSpace> screen=overlay.window.screen.coordinateSpace;
    CGRect a=[track convertRect:track.bounds toCoordinateSpace:screen];
    CGRect b=[container convertRect:container.bounds toCoordinateSpace:screen];
    return CCVDetachedTrack(CGRectGetMidX(a)-CGRectGetMidX(b),CGRectGetMidY(a)-CGRectGetMidY(b),
        a.size.width,a.size.height,b.size.width,b.size.height);
}
static void place(CCVSurface *surface,UIView *host,UIView *below,id poster,int slot) {
    CALayer *layer=surface.base;
    if (slot && host && layer.superlayer!=host.layer) CCPPrepareVideoHost93(host.layer);
    BOOL frontVolume=NO;
    if (!slot && below && below.superview==host) {
        UIView *cover=surface.cover;
        if (!cover) {
            cover=[[CCVPanelCover alloc] initWithFrame:host.bounds];
            ((CCVPanelCover *)cover).surface=surface;
            cover.userInteractionEnabled=NO;
            cover.accessibilityElementsHidden=YES;
            cover.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
            // Inherit UIKit's own opening transition. A new view starts
            // fully opaque, including a poster delivered after the first layout.
            surface.cover=cover;
        }
        if (cover.superview!=host) [host insertSubview:cover belowSubview:below];
        UIView *panel=root;
        CGRect target=(panel && panel!=host)?[panel convertRect:panel.bounds toView:host]:host.bounds;
        if (CCVValidBounds(target.size.width,target.size.height) && isfinite(target.origin.x) &&
            isfinite(target.origin.y) && !CGRectEqualToRect(cover.frame,target)) cover.frame=target;
        if (layer.superlayer!=cover.layer) [cover.layer addSublayer:layer];
    } else {
        UIView *fill=nil,*anchor=nil;
        BOOL slider=(slot==2 || slot==3) && host==levelSliders[slot-2];
        UIView *wide=slider?CCWideFillView(host):nil,*background=nil;
        if (surface.anchor!=wide) CCWideVideoBackground(surface.anchor,nil);
        if (surface.meter && (!surface.movie || !slider || wide)) [surface clearMeter];
        if (!surface.movie || !slider || wide) surface.meterFill=nil;
        surface.backing=nil;
        if (slider) {
            UIView *clip=childView(host,@"valueIndicatorClippingView");
            UIView *material=childView(host,@"backgroundFillView");
            UIView *glyph=childView(host,@"activeGlyphView") ?: childView(host,@"glyphContainerView");
            background=childView(host,@"backgroundView");
            fill=wide?nil:material;
            if (fill && (fill==glyph || [glyph isDescendantOfView:fill] || [fill isKindOfClass:UIControl.class])) fill=nil;
            anchor=wide ?: clip ?: material ?: glyph;
            while (anchor && anchor.superview!=host) anchor=anchor.superview;
            if (slot==2 && !surface.movie) [surface dim:fill to:.48];
        } else {
            // Preserve the v33 Orientation Lock treatment for photos.
            if (slot==5 && !surface.movie) fill=orientationHighlight(host,NULL);
            [surface dim:fill to:.72];
        }
        BOOL aboveMaterial=slider && background && background!=fill && !background.hidden &&
            sameSize(background.superview,host) && ![background isKindOfClass:UIControl.class] &&
            background.layer.superlayer==background.superview.layer &&
            (!anchor || [background isDescendantOfView:anchor] || anchor==background ||
             background.superview==host);
        // If the elastic view owns both an opaque material and the glyph,
        // inserting a movie under it makes an otherwise healthy stream invisible.
        BOOL opaqueWrapper=background && !background.hidden && anchor &&
            (background==anchor || [background isDescendantOfView:anchor]);
        CCVolumePlane plane=CCVNative;
        BOOL levelFace=slot==3 || (slot==2 && slider && surface.movie);
        if (!levelFace && surface.volumeFace) [surface removeFace];
        if (levelFace) {
            // Only put opaque video behind the native level when the two
            // layers can be ordered reliably within the same parent.
            UIView *bar=slider?childView(host,@"valueIndicatorClippingView"):nil;
            UIView *barRoot=bar;
            while (barRoot && barRoot.superview!=background.superview) barRoot=barRoot.superview;
            BOOL separate=barRoot && aboveMaterial && barRoot!=background &&
                [background.superview.subviews indexOfObjectIdenticalTo:barRoot]>
                [background.superview.subviews indexOfObjectIdenticalTo:background];
            BOOL clearStack=slider && !background && bar && anchor && !opaqueWrapper &&
                anchor.layer.superlayer==host.layer && bar==anchor;
            BOOL request=!slider;
            BOOL native=(separate || clearStack) && fill && [fill isDescendantOfView:bar] &&
                fill!=bar && ![fill isKindOfClass:UIControl.class];
            BOOL horizontal=wide && wide.superview==host;
            BOOL needFace=request || (!horizontal && !native);
            if (needFace && !surface.volumeFace)
                surface.volumeFace=[[CCPVolumeFace alloc] initWithFrame:host.bounds];
            surface.volumeFace.brightness=slot==2;
            UIView *track=levelSliders[slot-2];
            BOOL expanded=expandedVideo(slot,host);
            BOOL measured=needFace && [surface.volumeFace connectTrack:track expanded:expanded];
            plane=CCVVolumePlane(horizontal,native,measured,request);
            frontVolume=plane==CCVFront;
            if (!frontVolume) [surface removeFace];
            UIView *nativeFill=plane==CCVNative?fill:nil;
            if (surface.movie && nativeFill) {
                if (surface.meterFill!=nativeFill) [surface clearMeter];
                surface.meterFill=nativeFill;
            } else {
                [surface clearMeter];
                [surface dim:nativeFill to:.36];
            }
        }
        if (frontVolume) {
            CCPVolumeFace *face=surface.volumeFace;
            if (face.superview!=host) [host addSubview:face];
            if (layer.superlayer!=face.layer) [face.layer insertSublayer:layer atIndex:0];
            surface.backing=face;anchor=nil;
        } else if (levelFace && plane==CCVUnderlay) {
            // If no live value can be read, preserve the native control.
            if (layer.superlayer!=host.layer || host.layer.sublayers.firstObject!=layer)
                [host.layer insertSublayer:layer atIndex:0];
            anchor=nil;
        } else if (wide && wide.superview==host) {
            CCWideVideoBackground(wide,layer);
            surface.backing=wide;
            anchor=wide;
        } else if (aboveMaterial) {
            // Some MRU views put a fully opaque background in the same
            // wrapper as the level. Inserting below the wrapper hides video.
            UIView *back=background.superview;
            surface.backing=back;
            NSArray *siblings=back.layer.sublayers;
            NSUInteger idx=[siblings indexOfObjectIdenticalTo:background.layer];
            if (idx==NSNotFound || idx+1>=siblings.count || siblings[idx+1]!=layer)
                [back.layer insertSublayer:layer above:background.layer];
        } else if (anchor && anchor.layer.superlayer==host.layer) {
            NSArray *siblings=host.layer.sublayers;
            NSUInteger index=[siblings indexOfObjectIdenticalTo:anchor.layer];
            if (layer.superlayer!=host.layer || !index || index==NSNotFound || siblings[index-1]!=layer)
                [host.layer insertSublayer:layer below:anchor.layer];
        } else if (layer.superlayer!=host.layer || surface.anchor) {
            [layer removeFromSuperlayer];
            if (slider || host==moduleContents[slot]) [host.layer insertSublayer:layer atIndex:0];
            else [host.layer addSublayer:layer];
        }
        surface.anchor=anchor;
    }
    BOOL faceChanged=surface.blended!=frontVolume;
    if ((slot==2 || slot==3) && (surface.host!=host || faceChanged)) surface.submitted=NO;
    surface.blended=frontVolume;
    surface.host=host;
    syncGeometry(surface,slot);
    if (slot==2 || slot==3) {
        UIView *track=(surface.movie || frontVolume)?levelSliders[slot-2]:nil;
        if (faceChanged || surface.readoutTrack!=track) {
            [surface.readoutTrack setNeedsLayout];surface.readoutTrack=track;
            [track setNeedsLayout];
        }
    }
    if (!CCVIsSplit112(slot) && (slot==1 || slot>=4)) tintTile(surface,moduleContents[slot],slot,expandedVideo(slot,host));
    float opacity=slot?.84f:1.f,shade=slot?.28f:.36f;
    if (slot==3 || surface.movie) {
        CCVolumePicture picture=CCVVolumePicture(surface.stream!=nil,surface.volumeLive);
        opacity=picture.opacity;
        // Keep the split tile's white labels and connection status legible.
        shade=CCVIsSplit112(slot)?.26f:picture.shade;
        surface.volumePoster=poster;
        if (!picture.poster) poster=nil;
        if (!layer.opaque) {layer.backgroundColor=UIColor.blackColor.CGColor;layer.opaque=YES;}
    }
    else if (slot) {surface.volumePoster=nil;layer.opaque=NO;layer.backgroundColor=nil;}
    if (layer.contents!=poster) layer.contents=poster;
    // The panel's gain is owned by updatePanel for both images and movies.
    if (slot && layer.opacity!=opacity) layer.opacity=opacity;
    if (surface.shade.opacity!=shade) surface.shade.opacity=shade;
}
// The module-wide media layer may live outside Apple's material mask.
// Clip our layer only. Keep one continuous image and one decoder across
// visible tiles, leaving gaps and hidden cells transparent.
static void maskConnection118(CCVSurface *s,NSArray<CCPConnectionTile *> *parts) {
    if (!s) return;
    CALayer *base=s.base;
    if (!parts) {
        if (s.connectionMask && base.mask==s.connectionMask) base.mask=nil;
        s.connectionMask=nil;
        return;
    }
    if (base.mask && base.mask!=s.connectionMask) return;
    CAShapeLayer *mask=s.connectionMask;
    if (!mask) {
        mask=s.connectionMask=[CAShapeLayer layer];
        mask.name=@"CCPConnectionCutouts118";
        mask.fillColor=UIColor.blackColor.CGColor;
        base.mask=mask;
    }
    CGMutablePathRef path=CGPathCreateMutable();
    for (CCPConnectionTile *part in parts) {
        if (!part.window || part.hidden || part.window!=s.host.window || CGRectIsEmpty(part.bounds)) continue;
        CGRect box=[part.layer convertRect:part.layer.bounds toLayer:base];
        if (!isfinite(box.origin.x+box.origin.y+box.size.width+box.size.height) || CGRectIsEmpty(box)) continue;
        CGFloat r=MIN(part.layer.cornerRadius,.5*MIN(box.size.width,box.size.height));
        CGPathAddRoundedRect(path,NULL,box,MAX(0,r),MAX(0,r));
    }
    mask.frame=base.bounds;
    if (!mask.path || !CGPathEqualToPath(mask.path,path)) mask.path=path;
    CGPathRelease(path);
}
void CCVConnectionLanded118(UIView *host) {
    if (!configured || remoteVolume || !CCVCanLayout(flow) || (!choice[1] && !splitVideo112)) return;
    if (expandedSlot==1 && expandedContent==host && !CCExpanded(host)) {
        expandedSlot=0;expandedContent=nil;expandedOwner=nil;compactSize=CGSizeZero;
        nativeSheet=sheetSettled=NO;
    }
    if (busy || volumeExit.held) {schedule();return;}
    // The live compact buttons replace the passive canvas in one CA commit.
    reconcile();
}
static uint64_t missingGridTicket;
static double missingGridSince;
static BOOL waitingForGrid;
static void reconcile(void) {
    if (busy || !configured || !CCVCanLayout(flow) || !NSThread.isMainThread || volumeExit.held) return;
    UIView *overlay=root,*grid=remoteVolume?nil:CCPVisibleModuleCollection();
    BOOL missingGrid=!remoteVolume && (!grid || ![grid isDescendantOfView:overlay]);
    if (missingGrid && overlay.window && !overlay.window.hidden && overlay.alpha>.005 && liveSurfaces) {
        double now=CACurrentMediaTime();
        if (!missingGridSince || missingGridTicket!=flow.generation) {
            missingGridSince=now;missingGridTicket=flow.generation;waitingForGrid=NO;
        }
        if (now-missingGridSince<.09) {
            if (!waitingForGrid) {
                waitingForGrid=YES;uint64_t ticket=flow.generation;
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW,30*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
                    if (ticket!=missingGridTicket || !CCVCurrentWork(flow,ticket)) return;
                    waitingForGrid=NO;schedule();
                });
            }
            return;
        }
    }
    if (!missingGrid) missingGridSince=0;
    if (!overlay.window || overlay.window.hidden || (remoteVolume?!serviceTrackVisible(overlay):missingGrid)) {
        if (remoteVolume) remoteRefresh();else {
            if (choice[0] && flow.phase==CCVPresented) reportPanel(CCPanelHost);
            if (choice[3] && flow.phase==CCVPresented) reportVolume(CCVolumeMissing);
            publishVolume(0);clearAll();
        }
        return;
    }
    busy=YES;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    @try {
        UIView *hosts[CCVCount]={nil},*below=nil;
        UIScrollView *scroll=nil;
        UIView *background=backgroundHost(overlay,grid,&below,&scroll);
        if (choice[0]) {hosts[0]=background;rememberPanel(grid);}
        if (remoteVolume) hosts[3]=overlay;
        else if (choice[3]) levelSliders[1]=bestVolume(overlay,grid);
        NSArray<UIView *> *rows=visibleActivities(overlay,&scroll);
        [events watch:hasModules?scroll:nil];
        if (flow.phase==CCVPresented)
            [events observeDismissal:(choice[3] || (choice[0] && !UIAccessibilityIsReduceMotionEnabled()))?overlay:nil];
        NSArray<CCPConnectionTile *> *compactParts=nil;
        BOOL maskShared=choice[1] && !splitVideo112 && !remoteVolume && CCPUseSplit(CCActive());
        Class tileClass=objc_lookUpClass("CCUIContentModuleContainerView");
        if (hasModules) for (UIView *tile in grid.subviews) {
            if (![tile isKindOfClass:tileClass] || tile.hidden) continue;
            int slot=slotFor(tile);
            if (maskShared && slot==1 && expandedSlot!=1 && !CCExpanded(tile)) {
                // nil means the split controller is not available yet.
                // Empty means all tiles are hidden or a transition owns them.
                compactParts=CCPSplitGlowTiles(tile);
            }
            if (splitVideo112 && (slot==1 || slot<0) && !CCExpanded(tile)) {
                NSArray *parts=CCPSplitGlowTiles(tile);
                if (parts) {
                    for (CCPConnectionTile *part in parts) {
                        int destination=CCVPart112(part.kind);
                        if (destination>=0 && choice[destination] && visible(part,overlay)) {
                            moduleContents[destination]=part;
                            hosts[destination]=part;
                        }
                    }
                    // Do not run a second, group-wide video under the gaps.
                    continue;
                }
            }
            if (slot<=0 || slot>=CCVCount || !choice[slot] || hosts[slot] || !visible(tile,overlay)) continue;
            UIView *content=[contents objectForKey:tile];
            if (!content || ![content isDescendantOfView:tile]) {
                content=findContent(tile,0);
                if (content) [contents setObject:content forKey:tile];
            }
            if (!content && slot==3 && !CCExpanded(tile)) content=tile;
            if (!content) continue;
            moduleContents[slot]=content;
            hosts[slot]=moduleHost(content,slot);
        }
        // For a renamed display or audio bundle, the matched system slider
        // is still authoritative if it belongs to this module grid.
        if (!remoteVolume) for (int i=2;i<=3;i++) {
            UIView *slider=levelSliders[i-2];
            if (choice[i] && slider && visible(slider,overlay) &&
                (([slider isDescendantOfView:grid] && tileFor(slider)) ||
                 (i==3 && [slider isDescendantOfView:overlay] && serviceTrackVisible(slider))))
                hosts[i]=slider;
        }
        if (expandedSlot && !expandedOwner && !expandedContent) expandedSlot=0;
        if (expandedSlot && choice[expandedSlot]) {
            UIView *expanded=expandedContent;
            if (!expanded.window && [expandedOwner isKindOfClass:UIViewController.class])
                expanded=findContent([expandedOwner viewIfLoaded],0);
            if (expanded && visible(expanded,overlay)) {
                expandedContent=expanded;
                moduleContents[expandedSlot]=expanded;
                hosts[expandedSlot]=moduleHost(expanded,expandedSlot);
            }
            if (expandedSlot==2 || expandedSlot==3) {
                UIView *track=levelSliders[expandedSlot-2];
                if (visible(track,overlay) && [track isDescendantOfView:overlay] &&
                    ((expanded && [track isDescendantOfView:expanded]) ||
                     (expandedOwner && CCController(track,@"CCUIContentModuleContainer")==expandedOwner))) hosts[expandedSlot]=track;
            }
        }
        UIView *track=choice[3]?levelSliders[1]:nil;
        BOOL separate=track && detachedVolume(track,overlay);
        if (track) hosts[3]=track;
        if (expandedSlot==4) hosts[4]=rows.firstObject;
        // Stop sending frames to occluded tiles. Re-enable them as soon
        // as collapse starts, before the sheet has finished disappearing.
        BOOL isolate=sheetSettled;
        if (choice[16] && coveredMusic119(hosts[16])) hosts[16]=nil;
        for (int i=1;i<CCVCount;i++) if (!CCVAllowsSlot(i,isolate,expandedSlot)) hosts[i]=nil;
        NSProcessInfo *power=NSProcessInfo.processInfo;
        CCVEnvironment env={CCVCanLayout(flow),overlay.window.screen.isCaptured,power.lowPowerModeEnabled,
            power.thermalState>=NSProcessInfoThermalStateSerious,UIAccessibilityIsReduceMotionEnabled()};
        CCVRequest request={0};
        CCVAction actions[CCVCount]={CCVHide};
        if (remoteVolume && peerState!=CCVRemoteMovie) env.reduce=YES;
        UIView *tileHost=moduleContents[3];
        BOOL compact=tileHost && expandedSlot!=3 && !CCExpanded(tileHost) &&
            visible(tileHost,overlay) && !tileHost.window.hidden;
        CCVClip *volumeClip=choice[3]?clips[choice[3]]:nil;
        BOOL sharedPanel=NO;
        if (choice[3] && compact) for (int i=0;i<CCVCount;i++) {
            if (i!=3 && hosts[i] && sourceBit[i]==sourceBit[3] && visible(hosts[i],overlay)) {
                sharedPanel=YES;break;
            }
        }
        BOOL service=!remoteVolume && CCVUseService(compact,expandedSlot==3,!tileHost,peerState,
            volumeClip.movieURL && !volumeClip.failed,sharedPanel);
        CCVRoute route=CCVResolveVolume(choice[3]!=nil,isolate && expandedSlot!=3,
            track!=nil,service,compact,preferVolumeTile,nativeSheet || expandedSlot!=0);
        // A remote view can disappear one run-loop before UIKit delivers
        // willDisappear. Coalesce that brief gap, without switching to the
        // session's unrelated output level or painting a second speaker.
        if (!remoteVolume && !allowTile && CCVTransientTile(volumeRoute,route,
            flow.phase,preferVolumeTile,nativeSheet || expandedSlot)) {
            if (!retryTile) {
                retryTile=YES;uint64_t ticket=++routeTicket;
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW,300*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
                    if (ticket!=routeTicket || !retryTile) return;
                    allowTile=YES;retryTile=NO;schedule();
                });
            }
            return;
        }
        if (!remoteVolume) {
            if (retryTile || allowTile) {++routeTicket;retryTile=allowTile=NO;}
            volumeRoute=route;
        }
        if (route==CCVTileTrack && preferVolumeTile) {
            UIView *tile=tileFor(tileHost);
            if (tile && slotFor(tile)==3 && sameSize(tileHost,tile)) tileHost=tile;
        }
        BOOL auxiliary=route==CCVServiceTrack;
        hosts[3]=route==CCVLocalTrack?track:route==CCVTileTrack?tileHost:nil;
        request.service=auxiliary;request.wantsMovie=peerState==CCVRemoteMovie;
        request.settled=flow.phase==CCVPresented;request.expanded=expandedSlot;
        int focus=CCVPriority(expandedSlot,choice[3] && (hosts[3] || auxiliary));
        CCVMask exposed=0;
        // Compute an immutable plan before touching any layer or reader.
        // Membership derives from the clip ID, not the highest priority slot.
        for (int i=0;i<CCVCount;i++) {
            NSString *key=choice[i];
            if (!key || !hosts[i] || !((i==3 && separate) || visible(hosts[i],overlay))) continue;
            CCVMask bit=CCVBit(i);
            exposed|=bit;
            CCVClip *clip=clips[key];
            // An offscreen source evicted under pressure must be eligible
            // again on the very first layout that reveals it.
            if (!clip) {prepare(key,[key isEqual:choice[0]]);continue;}
            if (!clip.loaded || !clip.thumbnail) continue;
            request.ready|=bit;request.sources[i]=sourceBit[i];
            if (!clip.movieURL || clip.failed) continue;
            if (clip.compact) request.compact|=bit;
            request.movie|=bit;
            if (streams[key]) request.running|=bit;
            if (CCVLimit(env) && !clip.asset) prepareAsset(key,clip);
        }
        CCVPlan plan=CCVAllocate(env,&request);
        if (!remoteVolume) publishVolume(plan.grant);
        NSMutableSet *playing=[NSMutableSet setWithCapacity:plan.total];
        unsigned admitted=0;
        for (int i=0;i<CCVCount;i++) {
            CCVMask bit=CCVBit(i);
            if (plan.leaders&bit) {
                [playing addObject:choice[i]];admitted++;
                actions[i]=CCVPlay;
            } else if (plan.live&bit) actions[i]=CCVShare;
            else if (request.ready&bit) actions[i]=CCVStill;
        }
        unsigned ordinaryReaders=0;
        for (NSString *key in streams.allKeys) {
            CCVStream *stream=streams[key];
            if (!CCVKeepReader(stream.asset==clips[key].asset,[playing containsObject:key],CCVCanLayout(flow))) {
                [stream stop];[streams removeObjectForKey:key];
            } else {
                if (stream.sinks & ~CCVSplitMask113()) ordinaryReaders++;
                stream.sinks=0;
            }
        }
        uint64_t now=(uint64_t)(CACurrentMediaTime()*NSEC_PER_SEC);
        BOOL scarce=memoryPressure || power.thermalState>=NSProcessInfoThermalStateFair;
        // Start distinct readers once, then bind all sinks, including those
        // ordered ahead of their source. A shared Volume cannot starve a peer.
        for (int rank=0;rank<CCVCount;rank++) {
            int i=CCVSlotAt(rank,focus,CCVCount);
            if (!(plan.leaders & CCVBit(i))) continue;
            NSString *key=choice[i];
            CCVClip *clip=clips[key];
            BOOL leading=CCVLeadingMovie(flow,env,i,actions[0]==CCVPlay,ordinaryReaders);
            CCVEnvironment startup=CCVStartBudget(env,scarce,(unsigned)streams.count);
            BOOL fast=CCVIsSplit112(i) && clip.compact && !memoryPressure;
            if (clip.asset && !streams[key] && (leading || (fast?
                startSplit113(env,now,admitted,scarce):mayStart(startup,now,admitted)))) {
                if (leading) flow.nextStartNS=now+((env.recording || env.saving)?33333334u:16666667u);
                CCVStream *stream=[[CCVStream alloc] initWithAsset:clip.asset landing119:landingFor119(clip,i)];
                if (stream) {
                    streams[key]=stream;
                    if (!CCVIsSplit112(i)) ordinaryReaders++;
                    if (flow.phase==CCVPresented) [stream checkProgressOnce];
                }
                else clip.failed=YES;
            }
            BOOL zoomed=expandedSlot>0 && sourceBit[i]==sourceBit[expandedSlot];
            unsigned fps=CCVIsSplit112(i)?CCVSplitRate113(env,plan.total,scarce):
                CCVDeliveryRate(env,i,zoomed,plan.total);
            [streams[key] setOutputRate:fps];
        }
        unsigned placed=0;
        for (int rank=0;rank<CCVCount;rank++) {
            int i=CCVSlotAt(rank,focus,CCVCount);
            CCVSurface *s=surfaces[i];
            if (!remoteVolume && i && i!=3 && choice[i] && flow.phase==CCVPresented &&
                !isolate && !expandedSlot && !nativeSheet) {
                CCVClip *c=clips[choice[i]];
                if (!(exposed & CCVBit(i))) slotResult(i,CCVNoHost);
                else if (!c.loaded) slotResult(i,CCVWaiting);
                else if (!c.thumbnail || c.failed || (!c.movieURL && c.expectedMovie)) slotResult(i,CCVBadFile);
                else if (!c.movieURL) slotResult(i,CCVPhoto);
                else if (env.hot) slotResult(i,CCVTooHot);
                else if (env.reduce) slotResult(i,CCVReduced);
                else if (actions[i]==CCVStill)
                    slotResult(i,(plan.sourceLimit&CCVBit(i))?CCVSourceLimit114:CCVNeedsTile);
                else if (s.stream!=streams[choice[i]] || (!s.frames && CCVCode112(slotCodes,i)!=CCVBlocked))
                    slotResult(i,CCVWaiting);
            }
            if (actions[i]==CCVHide) { [s detach];surfaces[i]=nil;continue; }
            if (!s) surfaces[i]=s=[CCVSurface new];
            NSString *key=choice[i];CCVClip *clip=clips[key];
            s.slot=i;s.compactVideo=clip.compact;
            if (![s.key isEqual:key]) {[s bind:nil];s.key=key;}
            BOOL movie=CCVTintFor(i,clip.movieURL!=nil && !clip.failed)!=CCVTintOff;
            if (s.movie!=movie) { [s bind:nil];s.volumeLive=NO;s.movie=movie; }
            if (i==4 && rows.count) placeActivity(s,rows.firstObject,clip.thumbnail);
            else place(s,hosts[i],i?nil:below,i?clip.thumbnail:(clip.poster ?: clip.thumbnail),i);
            if (i==1) maskConnection118(s,compactParts);
            placed++;
            CCVStream *stream=streams[key];
            if (plan.live & CCVBit(i)) stream.sinks|=CCVBit(i);
            BOOL playable=(actions[i]==CCVPlay || actions[i]==CCVShare) && !clip.failed;
            [s bind:playable?stream:nil landing119:playable?landingFor119(clip,i):nil];
        }
        panelClock=surfaces[0]?(surfaces[0].stream ?: streams.objectEnumerator.nextObject):nil;
        if (choice[0] && CCVCanLayout(flow)) {
            followPanel();
            CCVClip *c=clips[choice[0]];
            if (!hosts[0] && flow.phase==CCVPresented) reportPanel(CCPanelHost);
            else reportPanel(CCPanelCondition(c.loaded,c.thumbnail!=nil,c.movieURL!=nil,
                c.expectedMovie,c.failed,env.reduce,env.hot,surfaces[0].submitted));
        }
        if (choice[3] && flow.phase==CCVPresented && !auxiliary && !isolate) {
            CCVClip *c=clips[choice[3]];
            if (c.loaded && !c.thumbnail) reportVolume(CCVolumeFile);
            else if (c.failed) reportVolume(CCVolumeReaderError);
            else if (!hosts[3] && !expandedSlot) reportVolume(CCVolumeMissing);
            else if (actions[3]==CCVStill) reportVolume(c.movieURL?CCVolumeBudget:CCVolumeStill);
            else if (hosts[3] && !surfaces[3].submitted) reportVolume(CCVolumePreparing);
        }
        if (auxiliary) volumeHealth=CCVolumeUnknown;
        if (rows.count && surfaces[4] && choice[4]) shareActivities(rows,surfaces[4],clips[choice[4]]);
        else trimActivities(0);
        liveSurfaces=placed;
        if (trimPending || memoryPressure) {
            // Volume may use a remote surface. Keep its local route metadata
            // and the panel's full-resolution cover even during a transition.
            CCVMask keep=CCVNeededSources(sourceBit,exposed|CCVBit(0)|CCVBit(3));
            trimSources(keep);
            trimPending=NO;
        }
    } @finally {
        [CATransaction commit];busy=NO;
    }
}
