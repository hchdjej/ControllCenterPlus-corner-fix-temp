// R6 background semantics, adapted to the MusicPlus controller and its own
// immutable imports. A poster covers the video layer until the first frame.
#import "CCPMBackgroundView.h"
#import "MusicBackgroundPolicy.h"
#import "MusicCover119.h"
#import "MusicBackgroundStore.h"
#import "VideoImage.h"
#import <AVFoundation/AVFoundation.h>
#import <QuartzCore/QuartzCore.h>
#import "CCPMFramePump.h"
#import "CCPMFramePolicy.h"

static BOOL regular(NSFileManager *fm,NSURL *url) {
    NSDictionary *attrs=[fm attributesOfItemAtPath:url.path error:nil];
    return [attrs.fileType isEqual:NSFileTypeRegular] && attrs.fileSize>0;
}
@implementation CCPMBackgroundView {
    UIImageView *_still;
    UIView *_shade;
    AVSampleBufferDisplayLayer *_surface;
    dispatch_queue_t _videoQueue;
    CCPMFramePump *_pump;
    NSURL *_full,*_light;
    NSString *_token;
    NSOperationQueue *_files;
    NSUInteger _request,_retire,_transfer;
    BOOL _visible,_hasSong,_hide,_loading,_failed,_active,_suspended;
    BOOL _badLight,_badFull,_movingWindow;
    unsigned _attempt;
    double _position,_retryAt;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self=[super initWithFrame:frame])) return nil;
    self.userInteractionEnabled=NO;
    self.accessibilityElementsHidden=YES;
    self.opaque=NO;
    self.hidden=YES;
    self.clipsToBounds=YES;
    self.layer.cornerCurve=kCACornerCurveContinuous;

    _still=[[UIImageView alloc] initWithFrame:self.bounds];
    _still.contentMode=UIViewContentModeScaleAspectFill;
    _still.clipsToBounds=YES;
    [self addSubview:_still];
    _shade=[[UIView alloc] initWithFrame:self.bounds];
    _shade.backgroundColor=[UIColor colorWithWhite:0 alpha:.18];
    [self addSubview:_shade];
    NSNotificationCenter *nc=NSNotificationCenter.defaultCenter;
    for (NSString *key in @[UIScreenCapturedDidChangeNotification,NSProcessInfoPowerStateDidChangeNotification,
        NSProcessInfoThermalStateDidChangeNotification,UIAccessibilityReduceMotionStatusDidChangeNotification,
        UIApplicationDidEnterBackgroundNotification,UIApplicationDidBecomeActiveNotification,
        UIApplicationWillEnterForegroundNotification,UIApplicationDidReceiveMemoryWarningNotification,
        AVAudioSessionMediaServicesWereResetNotification])
        [nc addObserver:self selector:@selector(environment:) name:key object:nil];
    return self;
}
- (void)installSurface {
    if (_surface) return;
    _surface=[AVSampleBufferDisplayLayer layer];
    _surface.videoGravity=AVLayerVideoGravityResizeAspectFill;
    _surface.frame=self.bounds;
    [self.layer insertSublayer:_surface atIndex:0];
}
- (void)layoutSubviews {
    [super layoutSubviews];
    [CATransaction begin];[CATransaction setDisableActions:YES];
    BOOL changed=!CGRectEqualToRect(_still.frame,self.bounds);
    _still.frame=_shade.frame=self.bounds;
    if (_surface) _surface.frame=self.bounds;
    [CATransaction commit];
    if (changed && !self.hidden) [self reportCover119];
}
- (void)reportCover119 {
    [NSNotificationCenter.defaultCenter postNotificationName:CCPMusicCoverChanged119 object:self];
}
- (void)display:(BOOL)show {
    if (self.hidden==!show) return;
    self.hidden=!show;
    if (self.onDisplay) self.onDisplay(show);
    [self reportCover119];
}
- (void)cancelPending {
    ++_request;
    [_files cancelAllOperations]; _loading=NO;
}
- (void)stopReading {
    if (!_pump) return;
    ++_transfer;_movingWindow=NO;_position=_pump.position;
    [_pump stop];_pump=nil;
}
- (void)dropVideo {
    [self stopReading];
    [_surface flushAndRemoveImage];
    [_surface removeFromSuperlayer];_surface=nil;
    _still.hidden=NO;
}
- (void)unload {
    ++_retire;
    [self cancelPending];[self dropVideo];[self display:NO];
    _still.image=nil;_full=_light=nil;
    _active=_badLight=_badFull=_failed=NO;
    _attempt=0;_position=_retryAt=0;
}
- (void)invalidate {
    _visible=NO;_token=nil;
    [self unload];
}
- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [_files cancelAllOperations];[_pump stop];
}
- (void)configureToken:(NSString *)token hideForSong:(BOOL)hide {
    if (![_token isEqual:token]) {
        [self unload];
        _token=[CCVID(token) copy];
    }
    _hide=hide;
    // The owner passes the new idle state immediately after configuration.
}
- (void)present:(BOOL)visible hasSong:(BOOL)song {
    _visible=visible;_hasSong=song;
    [self synchronize];
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (!self.hidden) [self reportCover119];
    NSUInteger ticket=++_transfer;
    _movingWindow=!self.window && _pump && _active && _visible && !_suspended;
    if (_movingWindow) {
        // UIKit often moves the compact and expanded panel between windows.
        // Quiesce now. Only a genuine detach needs to destroy this reader.
        [_pump setDetached:YES];
        __weak typeof(self) weakSelf=self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,100*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
            CCPMBackgroundView *v=weakSelf;
            if (v && ticket==v->_transfer && !v.window) {
                v->_movingWindow=NO;
                [v synchronize];
            }
        });
        return;
    }
    [self synchronize];
    if (self.window) [_pump setDetached:NO];
}
- (CCPMBGMode)mode {
    if (!_token || !_visible || !self.window || _suspended) return CCPMBGOff;
    NSProcessInfo *p=NSProcessInfo.processInfo;
    return CCPMBGChoose((CCPMBGInput){
        YES,_visible,self.window!=nil,_hasSong,_hide,(_full && !_badFull)||(_light && !_badLight),
        _light && !_badLight,self.window.screen.isCaptured || !_full || _badFull,p.lowPowerModeEnabled,
        p.thermalState>=NSProcessInfoThermalStateSerious,UIAccessibilityIsReduceMotionEnabled()});
}
- (void)park {
    if (!_active) return;
    _active=NO;
    [self display:NO];[self cancelPending];[self dropVideo];
    _failed=_badLight=_badFull=NO;_attempt=0;_retryAt=0;
    // Never retain a reader off screen. Only the decoded poster can survive
    // a transient detach, and it is purged on a memory warning.
    NSUInteger ticket=++_retire;
    __weak typeof(self) weakSelf=self;
    if (_still.image) dispatch_after(dispatch_time(DISPATCH_TIME_NOW,15*NSEC_PER_SEC),dispatch_get_main_queue(),^{
        CCPMBackgroundView *v=weakSelf;
        if (v && v->_retire==ticket && !v->_active) [v unload];
    });
}
- (void)loadBackgroundForToken:(NSString *)token {
    if (_loading || _failed || !token) return;
    if (!_files) {
        _files=[NSOperationQueue new];_files.maxConcurrentOperationCount=1;
        _files.qualityOfService=NSQualityOfServiceUserInitiated;
    }
    _loading=YES;
    NSUInteger rev=++_request;
    __weak typeof(self) weakSelf=self;
    [_files addOperationWithBlock:^{
        @autoreleasepool {
            NSFileManager *fm=NSFileManager.defaultManager;
            NSString *dir=CCPMediaDirectory(YES,token);
            BOOL valid=[[fm attributesOfItemAtPath:dir error:nil].fileType isEqual:NSFileTypeDirectory];
            NSURL *poster=CCVURL(dir,@"poster.jpg"),*full=CCVURL(dir,@"clip.mp4"),*light=CCVURL(dir,@"light.mp4");
            id pixels=valid && regular(fm,poster)?CCVDecodeImage(poster,1536):nil;
            if (!valid || !regular(fm,full)) full=nil;
            if (!valid || !regular(fm,light)) light=nil;
            dispatch_async(dispatch_get_main_queue(),^{
                CCPMBackgroundView *v=weakSelf;
                if (!v || rev!=v->_request || !v->_active || ![v->_token isEqual:token]) return;
                v->_loading=NO;
                if (pixels) v->_still.image=[UIImage imageWithCGImage:(__bridge CGImageRef)pixels];
                v->_failed=!v->_still.image;
                if (v->_failed) [v deferRetry];
                v->_full=full;v->_light=light;
                [v synchronize];
            });
        }
    }];
}
- (void)deferRetry {
    _retryAt=CACurrentMediaTime()+CCPMRetryInterval(_attempt);
    if (_attempt<4) ++_attempt;
}
- (void)reject:(NSURL *)url {
    if ([url isEqual:_light]) _badLight=YES;
    else _badFull=YES;
    [self dropVideo];
    if ((!_light || _badLight) && (!_full || _badFull)) [self deferRetry];
    [self synchronize];
}
- (void)prepareURL:(NSURL *)url {
    // Freeze the last image during a resolution change. The old reader
    // stops before the next one opens, including rapid capture reversals.
    [self stopReading];
    [self installSurface];
    if (!_videoQueue) _videoQueue=dispatch_queue_create("com.saoqiang.musicplus.frames",
        dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL,QOS_CLASS_USER_INITIATED,0));
    _pump=[[CCPMFramePump alloc] initWithURL:url layer:_surface queue:_videoQueue offset:_position];
    __weak typeof(self) weakSelf=self;
    [_pump start:^(CCPMFramePump *pump,BOOL ok){
        CCPMBackgroundView *v=weakSelf;
        if (!v || !v->_active || v->_pump!=pump) return;
        if (!ok) { [v reject:pump.url];return; }
        v->_still.hidden=YES;
    }];
}
- (void)synchronize {
    // Metadata may be delivered between two didMoveToWindow callbacks.
    // Keep the paused reader only while a real presentation is pending.
    if (_movingWindow && !self.window && _visible && !_suspended &&
        _pump && _token && !(_hide && _hasSong)) return;
    CCPMBGMode mode=[self mode];
    if (mode==CCPMBGOff) { [self park];return; }
    if (!_active) { ++_retire;_active=YES; }
    if (_retryAt && CACurrentMediaTime()>=_retryAt) {
        _retryAt=0;_failed=_badLight=_badFull=NO;
        mode=[self mode];
    }
    if (!_still.image) { [self loadBackgroundForToken:_token];return; }
    [self display:YES];
    if (mode==CCPMBGPhoto) {
        if (_pump || _surface) [self dropVideo];
        return;
    }
    NSURL *url=mode==CCPMBGLight?_light:_full;
    if ([_pump.url isEqual:url]) [self checkPlayback];
    else [self prepareURL:url];
}
- (void)checkPlayback {
    if (!_active || !_pump || !self.window || self.hidden) return;
    if (_pump.stalled) [self reject:_pump.url];
}
- (void)environment:(NSNotification *)n {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(),^{ [self environment:n]; });return; }
    if ([n.name isEqual:UIApplicationDidEnterBackgroundNotification]) _suspended=YES;
    if ([n.name isEqual:UIApplicationDidBecomeActiveNotification] || [n.name isEqual:UIApplicationWillEnterForegroundNotification])
        _suspended=NO;
    if ([n.name isEqual:UIApplicationDidReceiveMemoryWarningNotification] && !_active) {
        [self unload];return;
    }
    if ([n.name isEqual:AVAudioSessionMediaServicesWereResetNotification] && _active) {
        [self dropVideo];_badLight=_badFull=_failed=NO;_attempt=0;_retryAt=0;
    }
    [self synchronize];
}
@end
