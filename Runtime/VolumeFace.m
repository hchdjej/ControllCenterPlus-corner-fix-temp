#import "ModuleGIFRuntime.h"
#import "SquareSlider.h"
#import "SliderTheme.h"
#import "VolumeFace.h"
#import "SliderReadout.h"
#import "VolumeVisual.h"
#import "WideTrack.h"
#import <AVFoundation/AVFoundation.h>
static char levelObservation;
@implementation CCPVolumeFace {
    __weak UIView *_track;
    AVAudioSession *_session;
    CALayer *_amount;
    CCPLevelArtwork *_artwork;
    NSUInteger _revision;
    ControllCenterPlusSliderReadout *_readout;
    BOOL _gifActive,_expanded,_drawing,_observing,_valid,_wide,_drag,_square;
    CGRect _lastBounds;
    CGFloat _lastLevel;
    __weak NSDictionary *_style;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.userInteractionEnabled=NO;
        self.accessibilityElementsHidden=YES;
        self.clipsToBounds=YES;
        self.layer.zPosition=3;
        _amount=[CALayer layer];
        _amount.name=@"CCPVolumeAmount";
        _amount.backgroundColor=UIColor.whiteColor.CGColor;
        [self.layer addSublayer:_amount];
    }
    return self;
}
- (void)disconnect {
    if (_observing) {
        _observing=NO;
        [_session removeObserver:self forKeyPath:@"outputVolume" context:&levelObservation];
    }
    [_artwork clearArtwork];[_artwork removeFromSuperview];_artwork=nil;
    _session=nil;_track=nil;_valid=NO;
}
- (void)dealloc { [self disconnect]; }
- (void)observeValueForKeyPath:(NSString *)key ofObject:(id)obj change:(NSDictionary *)change context:(void *)context {
    if (context!=&levelObservation) {
        [super observeValueForKeyPath:key ofObject:obj change:change context:context];return;
    }
    __weak CCPVolumeFace *weak=self;
    dispatch_async(dispatch_get_main_queue(),^{
        CCPVolumeFace *face=weak;
        if (face && face->_observing && face->_session==obj && face.window) [face updateLevel];
    });
}
- (double)level {
    id number=_session?@(_session.outputVolume):CCField(_track,@"value");
    double value=[number isKindOfClass:NSNumber.class]?[number doubleValue]:NAN;
    return isfinite(value)?CCSliderClamp(value,0,1):NAN;
}
- (BOOL)connectTrack:(UIView *)track expanded:(BOOL)expanded {
    if (_holdPresentation && !_brightness && self.superview) return YES;
    if (_track!=track || (!_track && !_session) ||
        (_session && track && [CCField(track,@"value") isKindOfClass:NSNumber.class])) {
        [self disconnect];
        _track=track;
        if (!track || !isfinite([self level])) {
            if (_brightness) { [self disconnect];return NO; }
            // Only used for a remote tile without a readable UIControl.
            // Read the current route, never activate or change the session.
            _session=AVAudioSession.sharedInstance;
            if (!_session || !isfinite([self level])) { [self disconnect];return NO; }
            @try {
                [_session addObserver:self forKeyPath:@"outputVolume" options:0 context:&levelObservation];
                _observing=YES;
            } @catch(NSException *exception) { [self disconnect];return NO; }
        }
    }
    if (_expanded!=expanded) {_expanded=expanded;_valid=NO;}
    return isfinite([self level]);
}
- (void)refreshArtwork {
    _valid=NO;
    [self updateLevel];
}
- (void)updateLevel {
    if (_drawing || !NSThread.isMainThread || !self.superview || (_holdPresentation && !_brightness)) return;
    CGFloat w=self.bounds.size.width,h=self.bounds.size.height;
    double value=[self level];
    BOOL square=CCPSquareFits(w,h) && CCPSquareOnHost(self.superview,_track,_expanded);
    BOOL wide=!square && ((_track && CCWideFillView(_track)) || w>h);
    BOOL drag=_track && CCVolumeTrackDragging(_track);
    NSDictionary *prefs=CCActive();
    NSUInteger revision=CCLevelThemeGeneration();
    int gifSlot=_brightness?CCGIFBrightness:CCGIFVolume;
    BOOL gif=!_expanded && CCPGIFReady(gifSlot);
    BOOL themed=!_expanded && !gif && CCSafeName(prefs[CCTheme]) &&
        (CCFlag(prefs,@"ccbMountlessEnabled") || CCFlag(prefs,@"ccbDIYIconEnabled"));
    // The native glyph view can be replaced while both the package and the
    // level stay identical. Keep the meter cache independent of its identity.
    if (_valid && gif==_gifActive && square==_square && revision==_revision && !self.hidden && value==_lastLevel &&
        CGRectEqualToRect(self.bounds,_lastBounds) && _style==prefs && _drag==drag && _wide==wide &&
        (!themed || [_artwork matchesArtworkForTrack:_track])) return;
    CCVolumeMeter meter=CCVVolumeMeter(w,h,self.window.screen.scale,value,wide,_expanded);
    if (!meter.valid) {self.hidden=YES;_valid=NO;return;}
    _revision=revision;_square=square;
    _valid=YES;_gifActive=gif;_style=prefs;_lastLevel=value;_lastBounds=self.bounds;_drag=drag;_wide=wide;
    _drawing=YES;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    @try {
        self.hidden=NO;
        CGRect fill=CCSliderRect(meter.fill);
        _amount.frame=fill;_amount.opacity=meter.alpha;
        if (gif) {
            CCSliderLayout g=square?CCPSquareForSize(self.bounds.size,prefs):CCSliderContents(w,h,wide,NO,NO,13,0);
            CCPGIFSlider(self,gifSlot,CCSliderRect(g.glyph),YES,NO);
        } else CCPGIFClear(self);
        if (!_expanded) {
            if (!_readout) {
                _readout=[[ControllCenterPlusSliderReadout alloc] initWithFrame:self.bounds];
                _readout.videoForeground=YES;
                [self addSubview:_readout];
            }
            _readout.hidden=NO;_readout.square=square;
            if (!CGRectEqualToRect(_readout.frame,self.bounds)) _readout.frame=self.bounds;
            BOOL drawn=NO;
            if (themed) {
                CCSliderLayout layout=square?CCPSquareForSize(self.bounds.size,prefs):CCSliderContents(w,h,wide,NO,NO,13,0);
                CGRect box=CCSliderRect(layout.glyph);
                if (!_artwork) _artwork=[[CCPLevelArtwork alloc] initWithFrame:box];
                if (!CGRectEqualToRect(_artwork.frame,box)) _artwork.frame=box;
                drawn=[_artwork displayTrack:_track state:CCPLevelState(_brightness,CCSliderPercent(value)) covered:YES];
                if (drawn && _artwork.superview!=_readout) [_readout addSubview:_artwork];
            } else [_artwork clearArtwork];
            if (!drawn && _artwork.superview) [_artwork removeFromSuperview];
            [_readout render:prefs brightness:_brightness level:value horizontal:wide dragging:drag
                symbol:!drawn && !gif scale:1 fill:fill];
        } else if (_readout) {
            [_artwork clearArtwork];[_artwork removeFromSuperview];_artwork=nil;
            [_readout removeFromSuperview];_readout=nil;
        }
    } @finally { [CATransaction commit];_drawing=NO; }
}
@end
