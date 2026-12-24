#import "CCPrefs.h"
#import "CCPMHandoff77.h"
#import "MusicCorner98.h"
#import "Spectrum106.h"
#import "CCPMCornerCache98.h"
#import "CCPMBackgroundView.h"
#import "MusicBackgroundStore.h"
#import "VideoGeometry.h"
#import "CCPMInfoLine.h"
#import "CCPMLyricPolicy.h"
#import "CCPMVisuals.h"
// MusicPlus is a standalone CCSupport module, packaged with ControllCenter Plus.
// Names, identifiers and preference keys are private to this integration.
#import "MusicSettings.h"
#import "CCPMAlbum.h"
#import "CCPMPlayback.h"
#import "CCPMMeter.h"
#import "CCPMContinuity.h"
#import "CCPMContinuity75.h"
#import "CCPMTrack.h"
#import "CCPMTransport.h"
#import "CCPMMountedIcons.h"
#import "CCPMOutputs.h"
#import "CCPMIdleView.h"
#import "CCPMCornerView.h"
#import <QuartzCore/QuartzCore.h>
#import <notify.h>

typedef struct { NSUInteger width,height; } CCUILayoutSize;
@protocol CCUIContentModuleContentViewController <NSObject>
- (BOOL)providesOwnPlatter;
- (BOOL)shouldBeginTransitionToExpandedContentModule;
- (CGFloat)preferredExpandedContentWidth;
- (CGFloat)preferredExpandedContentHeight;
- (void)willTransitionToExpandedContentMode:(BOOL)expanded;
- (void)didTransitionToExpandedContentMode:(BOOL)expanded;
@end
@protocol CCUIContentModule <NSObject>
@property(nonatomic,readonly) UIViewController<CCUIContentModuleContentViewController> *contentViewController;
@property(nonatomic,readonly) UIViewController *backgroundViewController;
@end

// CCSupport may ask for the size before the Darwin dispatch block runs.
// Check the counter at the point of use without synchronizing preferences
// on every opening. Keep a normal read as the fallback if notifyd is absent.
@interface CCPMStore : NSObject
- (NSDictionary *)valuesForced:(BOOL)force;
@end
@implementation CCPMStore {
    NSDictionary *_snapshot;
    int _counter;
}
- (instancetype)init {
    if (!(self=[super init])) return nil;
    if (notify_register_check(CCReload,&_counter)!=NOTIFY_STATUS_OK) _counter=-1;
    return self;
}
- (NSDictionary *)valuesForced:(BOOL)force {
    @synchronized(self) {
        int changed=0;
        BOOL valid=_counter>=0 && notify_check(_counter,&changed)==NOTIFY_STATUS_OK;
        if (!_snapshot || force || changed || !valid) {
            _snapshot=CCRead();
            // Start the single async read at the size probe, before loadView.
            NSDictionary *snapshot=_snapshot;
            dispatch_async(dispatch_get_main_queue(),^{ [CCPMCornerCache98 prime:snapshot]; });
        }
        return _snapshot;
    }
}
@end
static CCPMStore *sharedStore(void) {
    static CCPMStore *store;
    static dispatch_once_t once;
    dispatch_once(&once,^{
        store=[CCPMStore new];
        int token;
        notify_register_dispatch(CCReload,&token,dispatch_get_main_queue(),^(int value){
            [store valuesForced:YES];
            [NSNotificationCenter.defaultCenter postNotificationName:@"CCPMusicPanelDidChange" object:store];
        });
    });
    return store;
}
static CCUILayoutSize gridSize(void) {
    CCSize s=CCPMusicSize([sharedStore() valuesForced:NO]);
    return (CCUILayoutSize){s.width,s.height};
}
@interface CCPMusicPanel : UIViewController <CCUIContentModuleContentViewController,UIGestureRecognizerDelegate>
@property(nonatomic,weak) id delegate;
@end
@interface CCPMusicPlusModule : NSObject <CCUIContentModule>
@end
@implementation CCPMusicPlusModule {
    CCPMusicPanel *_panel;
}
- (UIViewController<CCUIContentModuleContentViewController> *)contentViewController {
    if (!_panel) _panel=[CCPMusicPanel new];
    return _panel;
}
- (UIViewController *)backgroundViewController { return nil; }
+ (CCUILayoutSize)moduleSizeForOrientation:(NSInteger)o { return gridSize(); }
- (CCUILayoutSize)moduleSizeForOrientation:(NSInteger)o { return gridSize(); }
+ (CCUILayoutSize)moduleLayoutSizeForOrientation:(NSInteger)o { return gridSize(); }
- (CCUILayoutSize)moduleLayoutSizeForOrientation:(NSInteger)o { return gridSize(); }
@end

static NSString *durationText(double seconds) {
    long long value=llround(CCPMLimit(seconds,0,3599999));
    return [NSString stringWithFormat:@"%lld:%02lld",value/60,value%60];
}
// A separate accessibility target lets VoiceOver activate a completely
// blank panel. Normal touches still reach the system expansion gesture.
@interface CCPMIdleAction : UIView
@property(nonatomic,copy) BOOL (^activate)(void);
@end
@implementation CCPMIdleAction
- (BOOL)accessibilityActivate { return self.activate ? self.activate() : NO; }
@end

// didMoveToWindow is independent of the module presentation callbacks.
// An interrupted capture transition may deliver only one of the two.
@interface CCPMPanelSurface : UIView
@property(nonatomic,copy) void (^attachmentChanged)(BOOL);
@end
@implementation CCPMPanelSurface
- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (self.attachmentChanged) self.attachmentChanged(self.window!=nil);
}
@end

@implementation CCPMusicPanel {
    CCPMPlayback *_player;
    CCPMusicValues _values;
    double _expandedArtworkScale;
    UILabel *_left,*_right;
    CCPMInfoLine *_titleLine,*_artistLine;
    NSDictionary *_infoPrefs;
    UIImage *_textCover;
    NSString *_lastLyric;
    UIColor *_artInk;
    BOOL _showLyrics,_swapLines,_followCover;
    NSUInteger _artRevision;
    CCPMTransport *_buttons[3];
    CCPMPressGate _presses;
    CCPMButtonArt *_buttonArt[CCPMArtCount];
    NSString *_tokens[CCPMArtCount];
    BOOL _master,_hideIdle,_keepButtons;
    CCPMIdleState _idle;
    UITapGestureRecognizer *_doubleTap;
    CCPMIdleAction *_idleAction;
    CCPMIdleView *_idlePrompt;
    CCPMExpansion _expansion;
    CCPMOutputs *_outputs;
    CCPMSourceBadge *_badge;
    BOOL _large,_receivesWill;
    CCPMCornerView *_cornerGIF;
    UIView *_cornerCrop99;
    NSString *_coverToken94;
    CCPMButtonArt *_coverArt94;
    NSUInteger _coverGeneration94;
    BOOL _coverLoading94;
    unsigned _coverPace94;
    NSTimer *_captureClock96;
    CFTimeInterval _captureStart96;
    CCPMBackgroundView *_background;
    BOOL _backgroundSuppressed,_effectsParked;
    CCPMAlbum *_albumView;
    UIImageView *_cover;
    CCPMTrack *_track;
    NSUInteger _songRevision;
    NSString *_audioClient;
    NSTimer *_timer;
    BOOL _visible,_resumeWhenAttached;
    __weak UIView *_shownHost;
    BOOL _cornerClosing95,_cornerOpening97,_cornerStaged98;
    NSUInteger _moveTicket;
    CFTimeInterval _transitionUntil;
    NSUInteger _appearance;
    NSInteger _lastElapsed,_lastRemaining;
}
- (CCUILayoutSize)moduleLayoutSizeForOrientation:(NSInteger)o { return gridSize(); }
- (BOOL)providesOwnPlatter { return NO; }
- (BOOL)shouldBeginTransitionToExpandedContentModule { return YES; }
- (CCPMPanelSize)expandedPanelSize {
    UIWindow *window=self.viewIfLoaded.window;
    CGSize size=window ? window.bounds.size : UIScreen.mainScreen.bounds.size;
    UIEdgeInsets safe=window?window.safeAreaInsets:UIEdgeInsetsZero;
    return CCPMPreferred(size.width-safe.left-safe.right,size.height-safe.top-safe.bottom);
}
- (CGFloat)preferredExpandedContentWidth { return [self expandedPanelSize].w; }
- (CGFloat)preferredExpandedContentHeight { return [self expandedPanelSize].h; }
- (void)removeOutputs {
    [_outputs removeFromSuperview]; _outputs=nil;
    [_badge removeFromSuperview]; _badge=nil;
}
- (void)finishPresentation:(BOOL)expanded ticket:(uint64_t)ticket {
    if (!CCPMExpandComplete(&_expansion,expanded,ticket)) return;
    _transitionUntil=0;
    [self updateIdle];
    if (!expanded) [self removeOutputs];
    if (_visible) [_player endTransition];
    [_albumView endPanelResize];
    [self.viewIfLoaded setNeedsLayout];
    if (_visible && !_backgroundSuppressed && (_effectsParked || ![self panelOnScreen]))
        [self scheduleVisibleCheck];
    if (!_visible && !_backgroundSuppressed && [self panelOnScreen]) [self controlCenterWillPresent];
}
- (void)cancelTransportTouches {
    _presses=(CCPMPressGate){0};
    for (int i=0;i<3;i++) if (_buttons[i].tracking) [_buttons[i] cancelTrackingWithEvent:nil];
}
- (void)willTransitionToExpandedContentMode:(BOOL)expanded {
    [self cancelTransportTouches];
    _receivesWill=YES;
    [_albumView beginPanelResize];
    _doubleTap.enabled=NO;
    uint64_t ticket=CCPMExpandBegin(&_expansion,expanded);
    _transitionUntil=CACurrentMediaTime()+1.8;
    [_track abortScrub]; [_player beginTransition];
    [self.viewIfLoaded setNeedsLayout];
    // Some CCSupport hosts omit the final callback on interruption.
    __weak typeof(self) weakSelf=self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,1800*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
        [weakSelf finishPresentation:expanded ticket:ticket];
    });
}
- (void)didTransitionToExpandedContentMode:(BOOL)expanded {
    if (!_receivesWill && !_expansion.moving && _expansion.target!=expanded && _visible && [self panelOnScreen]) {
        [self cancelTransportTouches];
        CCPMExpandBegin(&_expansion,expanded);
    }
    [self finishPresentation:expanded ticket:_expansion.ticket];
}
- (UILabel *)labelWithAlpha:(CGFloat)alpha {
    UILabel *label=[UILabel new];
    label.textColor=[UIColor colorWithWhite:1 alpha:alpha];
    label.lineBreakMode=NSLineBreakByTruncatingTail;
    [self.view addSubview:label];return label;
}
- (void)loadView {
    CCPMPanelSurface *surface=[[CCPMPanelSurface alloc] initWithFrame:CGRectZero];
    __weak typeof(self) weakSelf=self;
    surface.attachmentChanged=^(BOOL attached) {
        CCPMusicPanel *panel=weakSelf;
        if (!panel) return;
        if (attached) {
            if (!panel->_shownHost && panel->_cornerGIF)
                [NSNotificationCenter.defaultCenter postNotificationName:CCPMHostQuery95 object:panel.viewIfLoaded];
            if ((panel->_visible || panel->_cornerStaged98) && panel->_cornerGIF)
                [panel mountCorner96:CGRectIsEmpty(panel.viewIfLoaded.bounds)];
            [panel scheduleVisibleCheck];
        }
        else {
            [panel->_cornerGIF endPresentation];
            if (!panel->_visible) return;
            [panel stopCapture96];
            [panel cancelTransportTouches];
            [panel checkVisibilityAfterMove];
        }
    };
    self.view=surface;
}
- (void)viewDidLoad {
    [super viewDidLoad];self.view.clipsToBounds=YES;
    _albumView=[[CCPMAlbum alloc] initWithFrame:CGRectZero]; _cover=_albumView.imageView; _cover.clipsToBounds=YES;
    _cover.contentMode=UIViewContentModeScaleAspectFill;
    _cover.backgroundColor=[UIColor colorWithWhite:1 alpha:.09];
    _cover.tintColor=UIColor.whiteColor;
    // The hit target stays aligned with the cover through masks and rotation.
    _cover.userInteractionEnabled=NO;
    _albumView.isAccessibilityElement=YES;_albumView.accessibilityLabel=(CCChinese84()?@"打开播放器":@"Mở trình phát");
    _albumView.accessibilityTraits=UIAccessibilityTraitButton;
    [_albumView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(openSong)]];
    [self.view addSubview:_albumView];
    _titleLine=[[CCPMInfoLine alloc] initWithFrame:CGRectZero];
    _artistLine=[[CCPMInfoLine alloc] initWithFrame:CGRectZero];
    _artistLine.alpha=.68;
    [self.view addSubview:_titleLine]; [self.view addSubview:_artistLine];
    _left=[self labelWithAlpha:.72]; _right=[self labelWithAlpha:.72]; _right.textAlignment=NSTextAlignmentRight;
    for (UILabel *l in @[_left,_right]) {
        l.font=[UIFont monospacedDigitSystemFontOfSize:11 weight:UIFontWeightRegular];
        l.adjustsFontSizeToFitWidth=YES; l.minimumScaleFactor=.60;
    }
    _track=[[CCPMTrack alloc] initWithFrame:CGRectZero]; [self.view addSubview:_track];
    _albumView.track=_track;
    [_track addTarget:self action:@selector(showTime) forControlEvents:UIControlEventValueChanged];
    [_track addTarget:self action:@selector(commitSeek) forControlEvents:UIControlEventEditingDidEnd];
    for (int i=0;i<3;i++) {
        CCPMTransport *b=_buttons[i]=[[CCPMTransport alloc] initWithFrame:CGRectZero];
        b.tag=i;b.tintColor=UIColor.whiteColor;
        b.accessibilityLabel=@[(CCChinese84()?@"上一首":@"Bài trước"),(CCChinese84()?@"播放":@"Phát"),(CCChinese84()?@"下一首":@"Bài tiếp theo")][i];
        [b showPlaying:NO expanded:NO];
        [b addTarget:self action:@selector(startPress:) forControlEvents:UIControlEventTouchDown];
        [b addTarget:self action:@selector(cancelPress:) forControlEvents:UIControlEventTouchCancel|UIControlEventTouchUpOutside];
        [b addTarget:self action:@selector(command:event:) forControlEvents:UIControlEventTouchUpInside];
        [self.view addSubview:b];
    }
    _idleAction=[CCPMIdleAction new];
    _idleAction.accessibilityTraits=UIAccessibilityTraitButton;
    _idleAction.isAccessibilityElement=YES;
    _idleAction.hidden=YES;
    [self.view addSubview:_idleAction];
    _idlePrompt=[[CCPMIdleView alloc] initWithFrame:CGRectZero];
    _idlePrompt.hidden=YES;
    _idlePrompt.accessibilityLabel=@CCPM_IDLE_CAPTION;
    _idlePrompt.accessibilityHint=(CCChinese84()?@"打开播放器":@"Mở trình phát");
    _idlePrompt.accessibilityTraits=UIAccessibilityTraitButton;
    [_idlePrompt addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(openSong)]];
    [self.view addSubview:_idlePrompt];
    _doubleTap=[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(toggleIdle:)];
    _doubleTap.numberOfTapsRequired=2;
    _doubleTap.cancelsTouchesInView=NO;
    _doubleTap.delegate=self;
    _doubleTap.enabled=NO;
    [self.view addGestureRecognizer:_doubleTap];
    _player=[CCPMPlayback new];
    __weak typeof(self) weakSelf=self;
    _idleAction.activate=^BOOL{
        CCPMusicPanel *panel=weakSelf;
        if (!panel || !panel->_visible || !panel->_idle.canReveal || panel->_expansion.moving) return NO;
        [panel revealOrHide];
        return YES;
    };
    _player.onLyrics=^{ [weakSelf lyricsChanged]; };
    _player.onChange=^{ [weakSelf refresh]; };
    _player.onHealthCheck=^{ [weakSelf checkVisibleEffects]; };
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(hostChanged:) name:CCPMHostShown object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(hostChanged:) name:CCPMHostGone object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(hostChanged:) name:CCPMHostClosing95 object:nil];
    for (NSString *name in @[UIScreenCapturedDidChangeNotification,UIApplicationDidBecomeActiveNotification])
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(screenChanged:) name:name object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(settingsChanged:)
        name:@"CCPMusicPanelDidChange" object:sharedStore()];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(themeChanged:)
        name:CCPMThemeNotice object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(themeChanged:)
        name:UIAccessibilityReduceMotionStatusDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(memoryWarning:)
        name:UIApplicationDidReceiveMemoryWarningNotification object:nil];
    [self settingsChanged:nil];
}
- (void)themeChanged:(NSNotification *)note {
    if (!_visible) return;
    if (_coverToken94) [self renderCover94];
    [_titleLine checkMotion];[_artistLine checkMotion];
    [self updateButtons];
}
- (void)updateButtons {
    BOOL playing=_player.playing;
    BOOL animate=_visible && !_effectsParked && _idle.mode!=CCPMIdleEmpty && !UIAccessibilityIsReduceMotionEnabled();
    BOOL mounted=CCPMMountedIconsRefresh(self.viewIfLoaded);
    for (int i=0;i<3;i++) {
        CCPMArtSlot slot=CCPMSlotForButton(i,playing);
        CCPMButtonArt *art=_buttonArt[slot];
        [_buttons[i] artworkScale:CCNumber(_infoPrefs[CCPMTransformKey(slot,NO)],100,50,180)/100.
                         offset:CCNumber(_infoPrefs[CCPMTransformKey(slot,YES)],0,-40,40)];
        [_buttons[i] setPersonalArt:art animate:animate && !_buttons[i].hidden];
        [_buttons[i] showPlaying:playing expanded:_large];
    }
    // The mounted set can change after showPlaying: settled on a stable symbol.
    if (mounted) for (int i=0;i<3;i++) [_buttons[i] refreshMountedIcon];
}
- (void)memoryWarning:(NSNotification *)note {
    if (!_visible) [self releaseButtonArt];
}
- (void)releaseButtonArt {
    for (int i=0;i<CCPMArtCount;i++) {
        _tokens[i]=nil;
        _buttonArt[i]=nil;
    }
    for (int i=0;i<3;i++) [_buttons[i] setPersonalArt:nil animate:NO];
}
- (void)readButtonArt:(NSDictionary *)settings {
    BOOL enabled=_master && [settings[CCPMCustomButtons] boolValue];
    for (int i=0;i<CCPMArtCount;i++) {
        NSString *token=enabled ? CCPMArtToken(settings[CCPMArtKey((CCPMArtSlot)i)]) : nil;
        if (_tokens[i]==token || [_tokens[i] isEqual:token]) continue;
        _tokens[i]=token;
        _buttonArt[i]=nil;
        if (!token) continue;
        __weak typeof(self) weakSelf=self;
        [CCPMButtonArt loadToken:token completion:^(CCPMButtonArt *art){
            CCPMusicPanel *panel=weakSelf;
            if (!panel || ![panel->_tokens[i] isEqual:token]) return;
            panel->_buttonArt[i]=art;
            if (!art) panel->_tokens[i]=nil;
            if (panel->_visible) [panel updateButtons];
        }];
    }
}
- (void)stopCapture96 {
    [_captureClock96 invalidate];
    _captureClock96=nil;
}
- (void)recordCover96:(unsigned)rate {
    if (_captureClock96.valid && _coverPace94==rate) return;
    if (!_captureClock96) _captureStart96=CACurrentMediaTime();
    [self stopCapture96];
    [CCPMButtonArt stopOn:_cover];
    _coverPace94=rate;
    __weak typeof(self) weakSelf=self;
    _captureClock96=[NSTimer timerWithTimeInterval:1./rate repeats:YES block:^(NSTimer *timer){
        CCPMusicPanel *panel=weakSelf;
        if (!panel || panel->_captureClock96!=timer) { [timer invalidate]; return; }
        if (!panel->_visible || panel->_effectsParked || !panel->_cover.window ||
            panel->_backgroundSuppressed || panel->_idle.mode!=CCPMNowPlaying) {
            [panel stopCapture96];
            return;
        }
        if (!panel->_cover.window.screen.isCaptured || UIAccessibilityIsReduceMotionEnabled()) {
            [panel renderCover94];
            return;
        }
        [panel->_coverArt94 showCaptureFrame96:panel->_cover
            elapsed:CACurrentMediaTime()-panel->_captureStart96 rate:rate];
    }];
    [NSRunLoop.mainRunLoop addTimer:_captureClock96 forMode:NSRunLoopCommonModes];
    [_captureClock96 fire];
}
- (void)renderCover94 {
    if (!_coverToken94 || !_coverArt94) [self stopCapture96];
    if (!_coverToken94) {
        _cover.backgroundColor=[UIColor colorWithWhite:1 alpha:.09];
        [CCPMButtonArt stopOn:_cover];
        _cover.image=_player.artwork ?: [UIImage systemImageNamed:@"music.note"];
        _cover.contentMode=_player.artwork?UIViewContentModeScaleAspectFill:UIViewContentModeCenter;
        return;
    }
    _cover.backgroundColor=UIColor.clearColor;
    _cover.contentMode=UIViewContentModeScaleAspectFit;
    if (!_coverArt94) {
        [CCPMButtonArt stopOn:_cover];
        _cover.image=nil;
        if (_coverLoading94 || !_visible || _effectsParked || _idle.mode!=CCPMNowPlaying) return;
        _coverLoading94=YES;
        NSUInteger generation=++_coverGeneration94;
        __weak typeof(self) weakSelf=self;
        [CCPMButtonArt loadCover94:_coverToken94 completion:^(CCPMButtonArt *art){
            CCPMusicPanel *owner=weakSelf;
            if (!owner || owner->_coverGeneration94!=generation) return;
            owner->_coverLoading94=NO;
            owner->_coverArt94=art;
            if (art) { [owner renderCover94]; [owner.view setNeedsLayout]; }
        }];
        return;
    }
    NSProcessInfo *pi=NSProcessInfo.processInfo;
    unsigned rate=CCPMCornerPace(UIAccessibilityIsReduceMotionEnabled(),self.view.window.screen.isCaptured,
        pi.lowPowerModeEnabled,pi.thermalState>=NSProcessInfoThermalStateSerious);
    if (!_visible || _effectsParked || _idle.mode!=CCPMNowPlaying || _albumView.hidden || !_cover.window) rate=0;
    if (rate && _coverArt94.animated && _cover.window.screen.isCaptured && !_backgroundSuppressed) {
        [self recordCover96:rate];
        return;
    }
    [self stopCapture96];
    if (_coverPace94!=rate) [CCPMButtonArt stopOn:_cover];
    _coverPace94=rate;
    [_coverArt94 showCorner:_cover rate:rate];
}
- (void)settingsChanged:(NSNotification *)note {
    NSDictionary *settings=[sharedStore() valuesForced:NO];
    _values=CCPMusicReadValues(settings);
    _expandedArtworkScale=[settings[CCMaster] boolValue] ?
        CCNumber(settings[@"ccbMusicExpandedArtworkScale"],1,.5,1.25) : 1;
    _albumView.player=_player;
    [_albumView configure:settings];
    [_track configure:settings artwork:_player.artwork];
    _master=[settings[CCMaster] boolValue];
    NSString *replacement=_master && [settings[@"ccbMusicArtworkMaskEnabled"] boolValue] &&
        [settings[@"ccbMusicArtworkMaskMode"] integerValue]==1 ? CCPMArtToken(settings[CCPMCover94]):nil;
    if (_coverToken94!=replacement && ![_coverToken94 isEqual:replacement]) {
        ++_coverGeneration94; _coverLoading94=NO; _coverArt94=nil; _coverToken94=replacement;
        [CCPMButtonArt stopOn:_cover]; _cover.image=nil;
    }
    BOOL zh=CCChinese84();
    _albumView.accessibilityLabel=zh?@"打开播放器":@"Mở trình phát";
    _idlePrompt.accessibilityHint=_albumView.accessibilityLabel;
    _buttons[0].accessibilityLabel=zh?@"上一首":@"Bài trước";
    _buttons[2].accessibilityLabel=zh?@"下一首":@"Bài tiếp theo";
    NSString *bg=_master && [settings[CCPMBGEnabled] boolValue]?CCVID(settings[CCPMBGAsset]):nil;
    if (bg) {
        if (!_background) {
            _background=[[CCPMBackgroundView alloc] initWithFrame:self.view.bounds];
            __weak typeof(self) weakSelf=self;
            _background.onDisplay=^(BOOL show) {
                CCPMusicPanel *v=weakSelf;
                if (v) [v->_outputs showBackground:show];
            };
            [self.view insertSubview:_background atIndex:0];
        }
        [_background configureToken:bg hideForSong:[settings[CCPMBGHide] boolValue]];
    } else if (_background) {
        [_background invalidate];[_background removeFromSuperview];_background=nil;
        [_outputs showBackground:NO];
    }
    _infoPrefs=_master?settings:@{};
    id name=_infoPrefs[@"ccbMusicIdleName"];
    NSString *caption=[name isKindOfClass:NSString.class]?[name stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet]:nil;
    [_idlePrompt showCaption:caption.length && caption.length<=128?caption:@CCPM_IDLE_CAPTION];
    _showLyrics=FMFlag(_infoPrefs,@"ShowLyrics",NO);
    _swapLines=FMFlag(_infoPrefs,@"SongLyricsSwapEnabled",NO);
    _followCover=FMFlag(_infoPrefs,@"LyricsTextColorEnabled",NO) && FMNumber(_infoPrefs,@"LyricsTextColorMode",0,0,1)==1;
    [_player enableLyrics:_showLyrics];
    [self updateInk:YES];
    if (_visible) [self lyricsChanged];
    if (_master && [settings[CCPMCornerEnabled] boolValue] && CCPMArtToken(settings[CCPMCornerAsset])) {
        if (!_cornerGIF) _cornerGIF=[[CCPMCornerView alloc] initWithFrame:CGRectZero];
        // A host query can answer synchronously. Set token, size and mode first.
        [_cornerGIF configure:settings];
        if (!_shownHost && self.viewIfLoaded.window)
            [NSNotificationCenter.defaultCenter postNotificationName:CCPMHostQuery95 object:self.viewIfLoaded];
        if (_visible) [_cornerGIF prepareFrames];
    } else if (_cornerGIF) {
        [_cornerGIF endPresentation];
        [_cornerGIF removeFromSuperview];
        _cornerGIF=nil;
        [_cornerCrop99 removeFromSuperview]; _cornerCrop99=nil;
    }
    _hideIdle=[settings[CCPMHideIdle] boolValue];
    _keepButtons=CCNumber(settings[CCPMHideMode],0,0,1)==1;
    if (_visible) [self readButtonArt:settings];
    [self updateIdle];
    [self.view setNeedsLayout];
}
- (void)updateIdle {
    BOOL metadata=_player.title.length || _player.artist.length || _player.album.length || _player.artwork;
    CCPMUpdateIdle(&_idle,_master,_hideIdle,_keepButtons,_player.playing,metadata,_player.duration);
    [_background present:_visible && !_effectsParked && !_backgroundSuppressed hasSong:_idle.mode==CCPMNowPlaying];
    [self renderCover94];
    BOOL allowTap=_visible && _idle.canReveal && !_expansion.moving;
    if (_doubleTap.enabled!=allowTap) _doubleTap.enabled=allowTap;
    _idleAction.hidden=!allowTap;
    _idleAction.accessibilityLabel=_idle.revealed?(CCChinese84()?@"隐藏播放控件":@"Ẩn điều khiển nhạc"):(CCChinese84()?@"显示播放控件":@"Hiện điều khiển nhạc");
    BOOL prompt=_visible && !_effectsParked && _idle.mode==CCPMIdlePrompt;
    _idlePrompt.userInteractionEnabled=prompt && !_idle.canReveal && !_expansion.moving;
    _idlePrompt.isAccessibilityElement=_idlePrompt.userInteractionEnabled;
    if (!prompt) [_idlePrompt setAnimating:NO];
    if (_visible) [self updateButtons];
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gesture shouldReceiveTouch:(UITouch *)touch {
    if (gesture!=_doubleTap) return YES;
    for (UIView *v=touch.view;v && v!=self.view;v=v.superview)
        if ([v isKindOfClass:UIControl.class]) return NO;
    return _idle.canReveal && _visible && !_expansion.moving;
}
- (void)toggleIdle:(UITapGestureRecognizer *)gesture {
    if (gesture.state!=UIGestureRecognizerStateEnded || !_visible || !_idle.canReveal || _expansion.moving) return;
    [self revealOrHide];
}
- (void)revealOrHide {
    CCPMTapTwice(&_idle);
    [self updateIdle];
    [self.view setNeedsLayout];
    [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight] impactOccurred];
}
- (BOOL)panelOnScreen {
    UIView *view=self.viewIfLoaded;
    UIWindow *window=view.window;
    if (!window) return NO;
    for (UIView *p=view;p;p=p.superview)
        if (p.hidden || p.alpha<=.01) return NO;
    CGRect r=CGRectIntersection([view convertRect:view.bounds toView:window],window.bounds);
    return !CGRectIsNull(r) && r.size.width>1 && r.size.height>1;
}
- (void)checkVisibleEffects {
    if (!_visible || _expansion.moving || _outputs.selecting) return;
    BOOL onScreen=[self panelOnScreen];
    if (_background && !_backgroundSuppressed) {
        [_background present:onScreen hasSong:_idle.mode==CCPMNowPlaying];
    }
    if (!onScreen || _backgroundSuppressed) {
        // Avoid invisible display links on an interrupted swipe. Preserve
        // the player poll while its host can still return.
        if (!_effectsParked) {
            _effectsParked=YES;
            [self stopCapture96];
            [self cancelTransportTouches];
            [_timer invalidate];_timer=nil;
            [_albumView stop];
            if (!_cornerOpening97 || _backgroundSuppressed) [_cornerGIF endPresentation];
            [CCPMButtonArt stopOn:_cover];
            [_idlePrompt setAnimating:NO];[self updateButtons];
            [_titleLine present:NO];[_artistLine present:NO];
        }
        return;
    }
    if (_effectsParked) {
        _effectsParked=NO;
        [self showTime];[self updateClock];
        [_titleLine present:YES];[_artistLine present:YES];
        [self.view setNeedsLayout];
    }
    [_cornerGIF checkAnimation];
    if (_coverToken94) [self renderCover94];
    [_titleLine checkMotion]; [_artistLine checkMotion];
    if (_player.playing && ((_player.duration>.1 && !_timer.valid) || _idle.mode!=CCPMNowPlaying))
        [self refresh];
    if (_idle.mode==CCPMNowPlaying && _player.playing) {
        if (_albumView.hidden && self.view.bounds.size.width>=104 && self.view.bounds.size.height>=104)
            [self.view setNeedsLayout];
        else [_albumView checkVisibleClock];
    }
    if (!_idlePrompt.hidden) [_idlePrompt setAnimating:YES];
    if (!UIAccessibilityIsReduceMotionEnabled())
        for (int i=0;i<3;i++) if (!_buttons[i].hidden) [_buttons[i] restorePersonalAnimation];
}
- (void)hostChanged:(NSNotification *)note {
    UIView *host=note.object;
    if ([note.name isEqual:CCPMHostClosing95]) {
        if (_shownHost && _shownHost!=host) return;
        _cornerClosing95=YES; _cornerOpening97=_cornerStaged98=NO;
        [_cornerGIF endPresentation];
        return;
    }
    if ([note.name isEqual:CCPMHostGone]) {
        if (_shownHost!=host) return;
        _cornerClosing95=YES; _cornerOpening97=_cornerStaged98=NO;
        [_cornerGIF endPresentation];
        _shownHost=nil;
        _backgroundSuppressed=YES;
        [_background present:NO hasSong:NO];
        // This notification is a confirmed overlay dismissal, not a temporary
        // expansion reparent. Quiesce meters even if viewDidDisappear is lost.
        if (_visible) [self controlCenterDidDismiss];
        _resumeWhenAttached=NO;
        ++_moveTicket;
    } else {
        if (!host || (self.viewIfLoaded.window && host.window!=self.viewIfLoaded.window)) return;
        _cornerClosing95=NO;
        _shownHost=host;
        _cornerStaged98=YES;
        _cornerOpening97=[note.userInfo[@"opening97"] boolValue];
        _backgroundSuppressed=NO;
        if (_cornerGIF) {
            [_cornerGIF prepareFrames];
            [self mountCorner96:CGRectIsEmpty(self.viewIfLoaded.bounds)];
            [self.viewIfLoaded setNeedsLayout];
        }
        [self scheduleVisibleCheck];
    }
}
- (void)scheduleVisibleCheck {
    NSUInteger ticket=++_moveTicket;
    __weak typeof(self) weakSelf=self;
    // Short, bounded rechecks cover the moment the system reattaches a view
    // before restoring its bounds/opacity. Never poll a closed panel.
    for (int pass=0;pass<3;pass++) {
        int delay=pass==0?0:(pass==1?180:720);
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)delay*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
            CCPMusicPanel *panel=weakSelf;
            if (!panel || ticket!=panel->_moveTicket) return;
            UIView *host=panel->_shownHost;
            BOOL inside=host && host.window && [panel.viewIfLoaded isDescendantOfView:host];
            BOOL onScreen=[panel panelOnScreen];
            if (CCPMCanReattach(panel->_visible,panel->_resumeWhenAttached,inside,onScreen,
                                panel->_expansion.moving,panel->_outputs.selecting)) {
                [panel controlCenterWillPresent];
            }
            if (!panel->_visible || !onScreen || panel->_expansion.moving || panel->_outputs.selecting) return;
            ++panel->_moveTicket;
            [panel->_player refresh];
            [panel.viewIfLoaded setNeedsLayout];
            [panel checkVisibleEffects];
        });
    }
}
- (void)screenChanged:(NSNotification *)note {
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([note.name isEqual:UIScreenCapturedDidChangeNotification]) {
            [self->_player captureChanged];
            if (self->_coverToken94 && self->_visible) [self renderCover94];
            // The first visibility pass can succeed just BEFORE a late
            // audio-route/layout change. Confirm once after the pause guard.
            NSUInteger appearance=self->_appearance;
            __weak typeof(self) weakPanel=self;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,740*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
                CCPMusicPanel *panel=weakPanel;
                if (!panel || !panel->_visible || panel->_appearance!=appearance ||
                    panel->_backgroundSuppressed || ![panel panelOnScreen]) return;
                [panel checkVisibleEffects];
            });
        }
        [self scheduleVisibleCheck];
    });
}
- (void)controlCenterWillPresent {
    _appearance++;
    if (!self.isViewLoaded) return;
    _backgroundSuppressed=NO;
    if (!_shownHost) _cornerClosing95=NO;
    if (_visible) {
        if (_effectsParked) {
            _effectsParked=NO;
            [self showTime];[self updateClock];
            [_titleLine present:YES];[_artistLine present:YES];
        }
        if (_cornerGIF) [self mountCorner96:CGRectIsEmpty(self.viewIfLoaded.bounds)];
        [_background present:YES hasSong:_idle.mode==CCPMNowPlaying];
        [self.view setNeedsLayout];
        [_player refresh];
        return;
    }
    _resumeWhenAttached=NO;
    _visible=YES;
    [_titleLine present:YES];[_artistLine present:YES];
    [self settingsChanged:nil];
    if (_cornerGIF) [self mountCorner96:CGRectIsEmpty(self.viewIfLoaded.bounds)];
    [_player start]; [self refresh];
}
- (void)controlCenterDidDismiss {
    ++_moveTicket;
    _resumeWhenAttached=NO;
    _appearance++;
    _transitionUntil=0;
    _visible=NO;_effectsParked=NO;_cornerOpening97=_cornerStaged98=NO;
    [self cancelTransportTouches];
    [_titleLine present:NO];[_artistLine present:NO];
    _lastLyric=nil;
    [_cornerGIF endPresentation];
    [_albumView stop];
    _doubleTap.enabled=NO;
    _idle.revealed=NO;
    [self updateIdle];
    [self updateButtons];
    if (_coverToken94) {
        ++_coverGeneration94; _coverLoading94=NO; _coverArt94=nil;
        [CCPMButtonArt stopOn:_cover]; _cover.image=nil;
    }
    // A brief reopen can reuse the decoded icons, but don't retain the
    // four GIF buffers in SpringBoard throughout a long idle period.
    for (int i=0;i<CCPMArtCount;i++) {
        if (!_tokens[i]) continue;
        NSUInteger ticket=_appearance;
        __weak typeof(self) weakSelf=self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,30*NSEC_PER_SEC),dispatch_get_main_queue(),^{
            CCPMusicPanel *owner=weakSelf;
            if (owner && owner->_appearance==ticket && !owner->_visible) [owner releaseButtonArt];
        });
        break;
    }
    CCPMExpandReset(&_expansion); _large=_receivesWill=NO;
    [self removeOutputs];[self.viewIfLoaded setNeedsLayout];
    [_track abortScrub];
    [_timer invalidate]; _timer=nil; [_player stop];
    // Only a still-present overlay may contradict this callback. Wait
    // through normal closing animations before treating it as a false close.
    if (_shownHost) {
        NSUInteger ticket=_moveTicket;
        __weak typeof(self) weakSelf=self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,700*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
            CCPMusicPanel *panel=weakSelf;
            if (panel && panel->_moveTicket==ticket && !panel->_visible && panel->_shownHost)
                [panel scheduleVisibleCheck];
        });
    }
}
- (void)viewWillAppear:(BOOL)animated { [super viewWillAppear:animated]; [self controlCenterWillPresent]; }
- (void)viewWillDisappear:(BOOL)animated {
    [_cornerGIF endPresentation];
    [super viewWillDisappear:animated];
}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self controlCenterWillPresent];
}
- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    if (_outputs.selecting) return;
    if (!_visible) return;
    [self checkVisibilityAfterMove];
}
- (void)checkVisibilityAfterMove {
    NSUInteger ticket=++_appearance;
    __weak typeof(self) weakSelf=self;
    // During capture or expansion iOS can temporarily detach the panel. Check once
    // after the move. Never stop a later presentation or poll a hidden view.
    double delay=fmax(.55,_transitionUntil-CACurrentMediaTime()+.05);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(delay*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
        CCPMusicPanel *owner=weakSelf;
        if (!owner || owner->_appearance!=ticket || !owner->_visible || owner->_outputs.selecting) return;
        UIView *view=owner.viewIfLoaded,*host=owner->_shownHost;
        BOOL hosted=host.window && [view isDescendantOfView:host];
        switch (CCPMVisibilityAfterMove(owner->_expansion.moving,[owner panelOnScreen],
                                          view.window!=nil,hosted,owner->_backgroundSuppressed)) {
            case CCPMWaitForLayout:
                // A resize started after the old disappearance check was queued.
                [owner checkVisibilityAfterMove];break;
            case CCPMPark:
                // Keep only the existing visible-host poll. No drawing while hidden.
                [owner checkVisibleEffects];break;
            case CCPMDismiss: {
                BOOL detached=!view.window && !owner->_backgroundSuppressed;
                [owner controlCenterDidDismiss];
                owner->_resumeWhenAttached=detached;break;
            }
            case CCPMUnchanged: break;
        }
    });
}
- (void)dealloc { [_captureClock96 invalidate]; [_cornerGIF removeFromSuperview]; [_timer invalidate]; [_player stop]; [NSNotificationCenter.defaultCenter removeObserver:self]; }
- (BOOL)allowsTransport:(CCPMTransport *)b {
    return _visible && !_effectsParked && !_backgroundSuppressed && !_expansion.moving &&
        !_outputs.selecting && b && b.window && !b.hidden && b.enabled &&
        b.tag>=0 && b.tag<3 && _buttons[b.tag]==b && [self panelOnScreen];
}
- (void)startPress:(CCPMTransport *)b {
    CCPMPressStart(&_presses,(unsigned)b.tag,[self allowsTransport:b]);
}
- (void)cancelPress:(CCPMTransport *)b {
    CCPMPressStart(&_presses,(unsigned)b.tag,false);
}
- (void)command:(CCPMTransport *)button event:(UIEvent *)event {
    BOOL physical=event && event.type==UIEventTypeTouches && event.allTouches.count;
    if (!CCPMPressEnd(&_presses,(unsigned)button.tag,physical,[self allowsTransport:button])) return;
    [_track abortScrub];
    if (button.tag==0) [_player previous];
    else if (button.tag==2) [_player next];
    else [_player togglePlay];
}
- (void)openSong { if (_visible) [_player openPlayer]; }
- (void)applyInk {
    [_titleLine configure:_infoPrefs tint:_artInk];
    [_artistLine configure:_infoPrefs tint:_artInk];
}
- (void)updateInk:(BOOL)force {
    UIImage *art=_followCover?_player.artwork:nil;
    if (_textCover==art) { if (force) [self applyInk];return; }
    _textCover=art;
    _artInk=nil;
    NSUInteger generation=++_artRevision;
    [self applyInk];
    if (!art) return;
    __weak typeof(self) weakSelf=self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY,0),^{
        UIColor *ink=FMArtworkColor(art,FMTextTint);
        CGFloat red,green,blue;
        if ([ink getRed:&red green:&green blue:&blue alpha:NULL]) {
            double v=CCPMTextLift(red,green,blue);
            if (v>0) ink=[UIColor colorWithRed:red+(1-red)*v green:green+(1-green)*v
                                         blue:blue+(1-blue)*v alpha:1];
        }
        dispatch_async(dispatch_get_main_queue(),^{
            CCPMusicPanel *owner=weakSelf;
            if (!owner || owner->_artRevision!=generation) return;
            owner->_artInk=ink;
            if (owner->_visible) [owner applyInk];
        });
    });
}
- (void)displayInfoAt:(double)position force:(BOOL)force {
    NSString *words=_showLyrics?[_player lyricAt:position]:@"";
    if (!force && (_lastLyric==words || [_lastLyric isEqual:words])) return;
    _lastLyric=words;
    NSString *song=_player.title.length?_player.title:(_player.playing ?
        (CCChinese84()?@"正在播放":@"Đang phát") : (_idlePrompt.accessibilityLabel ?: @CCPM_IDLE_CAPTION));
    NSString *detail=_player.artist.length?_player.artist:_player.album;
    CCPMInfoState style=CCPMInfoDisplay(_master,_showLyrics,_swapLines,words.length>0,detail.length>0);
    if (style.lyric) detail=words;
    BOOL two=_artistLine.text.length>0;
    _titleLine.text=style.swap?detail:song;
    _artistLine.text=style.swap?song:detail;
    if (two!=(_artistLine.text.length>0)) [self.view setNeedsLayout];
}
- (void)lyricsChanged {
    if (!_visible) return;
    [self displayInfoAt:_track.dragging?_track.progress*_player.duration:_player.elapsed force:YES];
    [self updateClock];
}
- (void)refresh {
    if (!_visible) return;
    NSString *client=_player.bundleIdentifier;
    if (client.length) {
        if (_audioClient.length && ![_audioClient isEqual:client])
            [[CCPMMeter shared] recheckSource:YES];
        _audioClient=client;
    }
    if (_songRevision!=_player.songRevision) { [_track resetSong]; [_albumView resetSong]; }
    else if (!_player.canSeek) [_track abortScrub];
    [_track configure:[sharedStore() valuesForced:NO] artwork:_player.artwork];
    _songRevision=_player.songRevision;
    [self updateInk:NO];
    [self displayInfoAt:_track.dragging?_track.progress*_player.duration:_player.elapsed force:YES];
    _track.enabled=_player.canSeek;
    _buttons[1].accessibilityLabel=_player.playing?(CCChinese84()?@"暂停":@"Tạm dừng"):(CCChinese84()?@"播放":@"Phát");
    [self updateIdle];
    [_badge setSource:_player.bundleIdentifier];
    _lastElapsed=_lastRemaining=-1;
    [self showTime]; [self.view setNeedsLayout];
    [self updateClock];
}
- (void)updateClock {
    if (!_visible || _effectsParked || !_player.playing || (_player.duration<=.1 && !_player.timedLyrics)) { [_timer invalidate]; _timer=nil; }
    else if (!_timer.valid) {
        __weak typeof(self) weakSelf=self;
        _timer=[NSTimer timerWithTimeInterval:1./15 repeats:YES block:^(NSTimer *t){ [weakSelf showTime]; }];
        _timer.tolerance=.012;
        [NSRunLoop.mainRunLoop addTimer:_timer forMode:NSRunLoopCommonModes];
    }
}
- (void)showTime {
    double duration=_player.duration;
    if (!_track.dragging) _track.progress=duration>.1?_player.elapsed/duration:0;
    [_albumView progress:_track.progress];
    double now=_track.progress*duration;
    if (_showLyrics && _player.timedLyrics)
        [self displayInfoAt:_track.dragging?now:_player.elapsed force:NO];
    if (duration<=.1) {
        if (_lastElapsed<0) {
            _lastElapsed=0;
            _left.text=_player.liveStream?(CCChinese84()?@"直播":@"LIVE"):@"–:––";
            _right.text=@"";
            _track.accessibilityValue=_left.text;
        }
        return;
    }
    if (_lastElapsed!=llround(now)) {
        _lastElapsed=llround(now); _left.text=durationText(now); _track.accessibilityValue=_left.text;
    }
    if (_lastRemaining!=llround(duration-now)) {
        _lastRemaining=llround(duration-now); _right.text=[@"−" stringByAppendingString:durationText(duration-now)];
    }
}
- (void)commitSeek {
    if (_visible && _player.canSeek && CACurrentMediaTime()>=_transitionUntil) [_player seekTo:_track.progress*_player.duration];
    [self showTime];
}
// Respect the compact module's own crop. Some hosts round only the material
// below our view. In that case apply the same local mask to the media alone.
// No changes to the system platter or other modules, even during reparenting.
- (CCVShape)musicClipShape99:(CGRect)frame expanded:(BOOL)expanded {
    CGFloat w=frame.size.width,h=frame.size.height;
    CGFloat radius=expanded?fmin(33,h*.13):0;
    unsigned mask=15;
    if (!expanded && CCVValidBounds(w,h)) {
        BOOL custom=[_infoPrefs[@"ccbRadiusEnabled"] boolValue];
        BOOL clipped=NO;
        UIView *host=self.view;
        for (int i=0;i<6 && host;i++,host=host.superview) {
            CGSize z=host.bounds.size;
            if (!CCVMatches(w,h,z.width,z.height)) break;
            CALayer *l=host.layer;
            if (l.mask || (l.masksToBounds && l.cornerRadius>0)) {
                clipped=YES;break;
            }
            if (!radius && l.cornerRadius>0) {
                radius=l.cornerRadius;mask=(unsigned)l.maskedCorners;
            }
        }
        if (clipped) radius=0; // let the host animate its own mask exactly once
        else if (custom) radius=CCNumber(_infoPrefs[@"ccbRadiusValue"],19,0,38);
        else if (!radius) radius=MIN(19,MIN(w,h)*.26);
    }
    return CCVClipShape(w,h,radius,mask,15);
}
- (void)fitMusicBackground:(CGRect)frame expanded:(BOOL)expanded {
    CCVShape shape=[self musicClipShape99:frame expanded:expanded];
    if (!CGRectEqualToRect(_background.frame,frame)) _background.frame=frame;
    CALayer *layer=_background.layer;
    if (layer.maskedCorners!=shape.corners) layer.maskedCorners=shape.corners;
    if (layer.cornerRadius!=shape.radius) layer.cornerRadius=shape.radius;
}
// The default GIF is a child of this Music Plus panel, so UIKit moves
// it together with the module during a pull, resize or rotation. Only
// deliberately placed screen coordinates need the overlay host.
- (CCPMCornerRect)layout97:(CCPMusicFrames *)frames sheet:(CCPMExpanded *)sheet
                     space:(CCPMSpectrumSpace *)space exclusion:(CCPMExclusion *)ex {
    CGSize size=self.viewIfLoaded.bounds.size;
    double w=size.width,h=size.height;
    CCPMusicValues layoutValues=_track.spectrumEnabled?CCNeutral106(_values):_values;
    *frames=CCPMVisibleFrames(&_expansion,w,h,layoutValues,sheet);
    BOOL expanded=sheet->music.side>0;
    BOOL spectrum=_track.spectrumEnabled;
    double knob=_track.thumbDiameter;
    if (expanded) CCPMScaleSheet104(frames,_expandedArtworkScale);
    CCPMusicFrames header=*frames;
    *space=CCPMSpectrumFit(frames,w,h,expanded,spectrum,knob);
    *ex=(CCPMExclusion){0};
    BOOL roundCover=_albumView.roundArtwork;
    double requested=[_cornerGIF usesModuleCorner96]?[_cornerGIF requestedSide97]:0;
    if (expanded) {
        CCPMSheetAlbum103(frames,header,spectrum,knob,space);
        *ex=CCPMEffectSpace103(*frames,w,h,true,roundCover,_albumView.rimMargin,spectrum,(CCPMCornerRect){0},space);
        // Keep the AirPlay target accessible in the expanded sheet.
        if (spectrum || knob>0) CCPMSpectrumSheet(sheet,*frames,*space);
        else sheet->music=*frames;
        double edge=fmin(requested,fmax(0,sheet->routeY-22-7));
        return (CCPMCornerRect){w-7-edge,7,edge};
    }
    if (!_master) return (CCPMCornerRect){0};
    CCPMCornerRect corner=CCPMCompact103(frames,header,layoutValues,w,h,requested,spectrum,knob,space);
    corner=CCPMCornerFit98(frames,*space,corner,w,h);
    *ex=CCPMEffectSpace103(*frames,w,h,false,roundCover,_albumView.rimMargin,spectrum,corner,space);
    return corner;
}
// Only artwork that outgrows its reserved space needs this clipping view.
// Keep it above the background but behind the controls, spectrum, cover and
// AirPlay. The high zPosition of the UIImageView is local to this container.
- (UIView *)cornerCrop99InPanel:(UIView *)panel {
    if (!_cornerCrop99) {
        UIView *crop=[[UIView alloc] initWithFrame:panel.bounds];
        crop.userInteractionEnabled=NO;
        crop.accessibilityElementsHidden=YES;
        crop.clipsToBounds=YES;
        UIView *front=(_outputs && _outputs.superview==panel)?(UIView *)_outputs:_albumView;
        if (front && front.superview==panel) [panel insertSubview:crop belowSubview:front];
        else [panel insertSubview:crop atIndex:0];
        _cornerCrop99=crop;
    }
    CGRect frame=panel.bounds;
    CCVShape shape=[self musicClipShape99:frame expanded:_large];
    UIView *crop=_cornerCrop99;
    if (!CGRectEqualToRect(crop.frame,frame)) crop.frame=frame;
    if (crop.layer.maskedCorners!=shape.corners) crop.layer.maskedCorners=shape.corners;
    if (crop.layer.cornerRadius!=shape.radius) crop.layer.cornerRadius=shape.radius;
    return crop;
}
- (void)placeCorner97:(CCPMCornerRect)r hidden:(BOOL)hidden {
    UIView *panel=self.viewIfLoaded;
    BOOL local=[_cornerGIF usesModuleCorner96];
    UIView *host=local?panel:_shownHost;
    BOOL inside=local ? (panel && r.side>0) :
        (host.window && host.window==panel.window && [panel isDescendantOfView:host] && !host.hidden);
    // The panel can be transparent or outside the window during the first
    // pull. A local child inherits visibility, so it can already be ready.
    BOOL member=_shownHost && [panel isDescendantOfView:_shownHost];
    BOOL early=CCPMStageCorner98(local,_cornerOpening97,_cornerStaged98,member,_effectsParked,_visible);
    BOOL showing=CCPMCornerCanMount95(_visible || early,_effectsParked && !early,_backgroundSuppressed,
        _cornerClosing95,hidden || (!local && panel.hidden),inside);
    if (showing && local && [_cornerGIF requestedSide97]>r.side)
        host=[self cornerCrop99InPanel:panel];
    CGRect bounds=host.bounds;
    CGRect rect=CGRectMake(bounds.origin.x+r.x,bounds.origin.y+r.y,r.side,r.side);
    if (showing && _cornerGIF.superview!=host) [host addSubview:_cornerGIF];
    if (showing && _cornerCrop99 && host!=_cornerCrop99) {
        [_cornerCrop99 removeFromSuperview]; _cornerCrop99=nil;
    }
    [_cornerGIF placeIn:bounds modules:rect presented:showing empty:_idle.mode==CCPMIdleEmpty];
}
- (void)mountCorner96:(BOOL)hidden {
    CCPMusicFrames f;
    CCPMExpanded e;
    CCPMSpectrumSpace space;
    CCPMExclusion ex;
    CCPMCornerRect r=[self layout97:&f sheet:&e space:&space exclusion:&ex];
    [self placeCorner97:r hidden:hidden || !f.side];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w=self.view.bounds.size.width,h=self.view.bounds.size.height;
    CCPMExpanded e;
    CCPMusicFrames f;
    CCPMSpectrumSpace space;
    CCPMExclusion exclusion;
    CCPMCornerRect corner=[self layout97:&f sheet:&e space:&space exclusion:&exclusion];
    // A provisional zero-size layout is not a close. Preserve the last
    // valid geometry until finishPresentation requests the final layout.
    if (CCPMKeepLayout(_visible,_effectsParked,_expansion.moving,_player.playing,
            _idle.mode==CCPMNowPlaying,!_albumView.hidden && _albumView.bounds.size.width>0,!f.side)) return;
    _large=e.music.side>0;
    CCPMusicFrames rail=f;
    CCBand106 band={f.seekX,f.length,space.top,space.height};
    if (_track.spectrumEnabled && f.side>0) {
        if (_track.customSpectrum106) {
            if (!_large && _values.textY==0) CCHeadroom106(&f,space,w,h);
            band=CCBandFit106(f,space,corner,exclusion,w,h,_large,_albumView.rimMargin);
        }
        if (!_large) rail=CCRail106(f,_values,w,_track.thumbDiameter,band.top+band.height);
    }
    [_track setBandWidth106:band.width offset:band.x-rail.seekX];
    [_track setSpectrumHeight:band.height gap:rail.seekY-band.top-band.height];
    CCPMExclusion mask=_track.customSpectrum106?(CCPMExclusion){0}:exclusion;
    [_track reserveRing:mask center:band.x length:band.width badgeSide:(_large?f.side:0)];
    if (_background) {
        BOOL sheet=_large && _idle.mode==CCPMNowPlaying;
        CGRect frame=sheet?CGRectMake(0,0,w,e.height):self.view.bounds;
        [self fitMusicBackground:frame expanded:sheet];
    }
    if (_large && _idle.mode==CCPMNowPlaying) {
        BOOL entering=!_outputs;
        if (entering) {
            _outputs=[[CCPMOutputs alloc] initWithFrame:self.view.bounds];
            __weak typeof(self) weakSelf=self;
            _outputs.onSelectionEnd=^{ [weakSelf checkVisibilityAfterMove]; };
            if (_cornerCrop99) [self.view insertSubview:_outputs aboveSubview:_cornerCrop99];
            else if (_background) [self.view insertSubview:_outputs aboveSubview:_background];
            else [self.view insertSubview:_outputs atIndex:0];
            [_outputs showBackground:_background && !_background.hidden];
            _badge=[CCPMSourceBadge new];_badge.userInteractionEnabled=NO;
            [self.view insertSubview:_badge aboveSubview:_albumView];
        }
        _outputs.frame=self.view.bounds;[_outputs arrange:e];
        [_badge setSource:_player.bundleIdentifier];
        CGFloat edge=fmax(16,22*f.side/76.);
        _badge.frame=CGRectMake(f.coverX+f.side*.5-.59*edge,CCPMBadgeTop103(f,edge,space,exclusion),edge,edge);
        _badge.layer.cornerRadius=edge*.24;
        if (entering && _visible && _expansion.moving && !UIAccessibilityIsReduceMotionEnabled()) {
            CCPMSourceBadge *badge=_badge;
            CCPMOutputs *outputs=_outputs;
            badge.alpha=outputs.alpha=0;
            [UIView animateWithDuration:.18 delay:0 options:UIViewAnimationOptionAllowUserInteraction |
                UIViewAnimationOptionCurveEaseOut animations:^{badge.alpha=outputs.alpha=1;} completion:nil];
        }
    } else if (_outputs) [self removeOutputs];
    if (_track.enlarged!=_large) {
        _track.enlarged=_large;[_track setNeedsLayout];
        _left.font=_right.font=[UIFont monospacedDigitSystemFontOfSize:_large?12:11 weight:_large?UIFontWeightMedium:UIFontWeightRegular];
    }
    BOOL hidden=!f.side;
    BOOL idle=_idle.mode!=CCPMNowPlaying;
    if (_cornerGIF) [self placeCorner97:corner hidden:hidden];
    _albumView.hidden=_titleLine.hidden=_artistLine.hidden=_track.hidden=_left.hidden=_right.hidden=hidden || idle;
    _idlePrompt.hidden=hidden || _idle.mode!=CCPMIdlePrompt;
    [_idlePrompt setAnimating:_visible && !_effectsParked && !_idlePrompt.hidden];
    for (int i=0;i<3;i++) _buttons[i].hidden=hidden || _idle.mode==CCPMIdleEmpty;
    [self updateButtons];
    if (hidden || idle) {
        [self stopCapture96];
        [_albumView stop];
    }
    if (hidden) { [_track abortScrub]; return; }
    if (idle) {
        CGFloat available=f.buttonY-f.buttonSide*.5;
        _idleAction.frame=CGRectMake(0,0,w,_idle.revealed?available:h);
        if (!_idlePrompt.hidden) [_idlePrompt fitWidth:w height:h aboveButtons:available];
    }
    if (!idle) {
        CGFloat room=fmin(fmin(f.coverX,w-f.coverX),fmin(f.coverY,f.seekY-f.coverY-6));
        if (_track.spectrumEnabled) room=fmin(room,space.top-f.coverY-1);
        if (!_large && CCPMusicPortrait(w,h)) room=fmin(room,f.labelY-f.coverY-ceil(f.font*1.22)-2);
        else room=fmin(room,f.labelX-f.coverX-2);
        double lower=_track.spectrumEnabled?space.top-1:f.seekY-6;
        if (exclusion.r) lower=exclusion.base-2;
        BOOL stacked=!_large && CCPMusicPortrait(w,h);
        if (stacked) lower=fmin(lower,f.labelY-ceil(f.font*1.22)-2);
        _albumView.sparkArea=(CCPMSparkArea){f.coverX-1,f.coverY-1,(stacked?w:f.labelX)-f.coverX-2,lower-f.coverY,
            exclusion.r?f.seekX-f.length*.5-f.coverX:0,exclusion.r?f.seekX+f.length*.5-f.coverX:0,
            space.top-f.coverY};
        if (_coverToken94 && _coverArt94 && _cover.window && _visible && !_effectsParked)
            [self renderCover94];
        [_albumView displayAt:CGPointMake(f.coverX,f.coverY) side:f.side room:(exclusion.r>0?exclusion.r:fmax(f.side/2,room-1))
                   expanded:_large visible:_visible && !_effectsParked playing:_player.playing];
        [_albumView progress:_track.progress];
    }
    _titleLine.font=[UIFont systemFontOfSize:f.font weight:UIFontWeightSemibold];
    _artistLine.font=[UIFont systemFontOfSize:f.font-(_large?1.75:1) weight:UIFontWeightRegular];
    BOOL centered=!_large && CCPMusicPortrait(w,h);
    _titleLine.textAlignment=_artistLine.textAlignment=centered?NSTextAlignmentCenter:NSTextAlignmentLeft;
    CGFloat line=ceil(f.font*1.22),dy=_artistLine.text.length?(line+3)/2:0;
    _titleLine.frame=CGRectMake(f.labelX,f.labelY-dy-line/2,f.labelWidth,line);
    _artistLine.frame=CGRectMake(f.labelX,f.labelY+dy-line/2,f.labelWidth,line);
    CGFloat inset=_large?(w-f.length)*.5:(f.stackedTime?12:9);
    _left.frame=CGRectMake(inset,f.timeY-7,space.leftWidth,14);
    _right.frame=CGRectMake(w-inset-space.rightWidth,f.timeY-7,space.rightWidth,14);
    CGFloat hit=_large?e.seekHit:24;
    _track.frame=CGRectMake(rail.seekX-rail.length/2,rail.seekY-hit*.5,rail.length,hit);
    for (int i=0;i<3;i++) _buttons[i].frame=CGRectMake(w/2+(i-1)*f.step-f.buttonSide/2,
                                                   f.buttonY-f.buttonSide/2,f.buttonSide,f.buttonSide);
}
@end
