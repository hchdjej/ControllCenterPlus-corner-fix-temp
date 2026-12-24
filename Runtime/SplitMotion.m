#import "SplitMotion.h"
#import "VideoBackdrop.h"
#import "ConnectionVideo119.h"
#import "ConnectionInteraction.h"
#import <UIKit/UIGestureRecognizerSubclass.h>

@implementation CCPPressTracker {
    __weak CCPConnectionTile *_pressedTile;
    __weak UIWindow *_pressWindow;
    CADisplayLink *_sampler;
    CCRect _restingGroup;
    CCPLiftSample _groupLift;
}
- (instancetype)init {
    if ((self=[super initWithTarget:nil action:NULL])) {
        self.delegate=self;
        self.cancelsTouchesInView=NO;
        self.delaysTouchesBegan=NO;
        self.delaysTouchesEnded=NO;
    }
    return self;
}
- (BOOL)canPreventGestureRecognizer:(UIGestureRecognizer *)other { return NO; }
- (BOOL)canBePreventedByGestureRecognizer:(UIGestureRecognizer *)other { return NO; }
- (void)stopSampling {
    [_sampler invalidate];
    _sampler=nil;
}
// The passive observer only reads the parent transform. No snapshots,
// view construction or re-layout while a finger is being tracked.
- (void)sampleGroup:(CADisplayLink *)link {
    CFTimeInterval now=CACurrentMediaTime();
    UIView *root=self.view;
    UIWindow *window=_pressWindow;
    if (!_pressedAt || now-_pressedAt>.8 || !window || window!=root.window ||
        !CGSizeEqualToSize(window.bounds.size,_origin.windowSize)) {
        [self stopSampling];
        return;
    }
    if (link && link!=_sampler) return;
    CALayer *live=root.layer.presentationLayer,*screen=window.layer.presentationLayer;
    CGRect shown=(live && screen)?[live convertRect:live.bounds toLayer:screen]:CGRectZero;
    _groupLift=CCPChooseLift(_groupLift,_restingGroup,CCPWindowRect(shown),
                             CCPWindowRect(window.bounds),now);
}
- (CCPFlightOrigin)consumeOrigin {
    [self stopSampling];
    [self sampleGroup:nil];
    CFTimeInterval now=CACurrentMediaTime();
    CCPLiftSample lift=CCPChooseLift(_groupLift,_restingGroup,(CCRect){0},
                                    CCPWindowRect(_pressWindow.bounds),now);
    _origin.lift=CGAffineTransformMake(lift.scale,0,0,lift.scale,lift.tx,lift.ty);
    _origin.press=CCPHoldAmount(now-_pressedAt);
    _pressedAt=0;
    return _origin;
}
// Decline the touch before recognition starts for a native expanded menu.
// A compact press still reaches the existing long-press recognizer.
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)recognizer shouldReceiveTouch:(UITouch *)touch {
    UIView *root=self.view;
    if (!root.window || root.window.hidden) return NO;
    if (_observingCompact) return YES;
    CCPExpandedTouch(root);
    return NO;
}
- (void)cancelObservation {
    [self stopSampling];
    if (_pressedTile) CCPPressFeedback(_pressedTile,NO);
    _pressedTile=nil;
    _pressWindow=nil;
    _pressedAt=_endedAt=0;
    _origin.kind=-1;
}
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (_pressedTile) {
        [self finishPress];
        _pressedAt=0;
        return;
    }
    [self stopSampling];
    UIWindow *window=self.view.window;
    _pressWindow=window;
    _restingGroup=CCPWindowRect([self.view convertRect:self.view.bounds toView:window]);
    _groupLift=(CCPLiftSample){0};
    _endedAt=0;
    _origin=(CCPFlightOrigin){.windowSize=window.bounds.size,.kind=-1};
    CGPoint p=[touches.anyObject locationInView:window];
    CCPConnectionTile *tiles[CCPCount]={nil};
    for (UIView *v in self.view.subviews) {
        if (![v isKindOfClass:CCPConnectionTile.class] || v.hidden || !window) continue;
        CCPConnectionTile *tile=(CCPConnectionTile *)v;
        if ((unsigned)tile.kind>=CCPCount) continue;
        tiles[tile.kind]=tile;
        CGRect frame=[tile convertRect:tile.bounds toView:window];
        _origin.tile[tile.kind]=CCPWindowRect(frame);
        _origin.icon[tile.kind]=CCPWindowRect([tile convertRect:tile.iconFrame toView:window]);
    }
    _origin.kind=touches.count==1?CCPPressedCell(_origin.tile,p.x,p.y):-1;
    _pressedAt=_origin.kind>=0?CACurrentMediaTime():0;
    if (_pressedAt && !UIAccessibilityIsReduceMotionEnabled()) {
        _pressedTile=tiles[_origin.kind];
        _origin.radius=_pressedTile.layer.cornerRadius;
        CCPPressFeedback(_pressedTile,YES);
        // The press animation above starts immediately. Only a
        // sustained press needs the optional transform observer.
        CFTimeInterval began=_pressedAt;
        __weak typeof(self) weakSelf=self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,80*NSEC_PER_MSEC),
                       dispatch_get_main_queue(),^{
            CCPPressTracker *tracker=weakSelf;
            if (!tracker || tracker->_pressedAt!=began || tracker->_endedAt ||
                !tracker->_pressedTile.window || tracker->_sampler ||
                CACurrentMediaTime()-began>.8) return;
            tracker->_sampler=[CADisplayLink displayLinkWithTarget:tracker selector:@selector(sampleGroup:)];
            tracker->_sampler.preferredFramesPerSecond=30;
            [tracker->_sampler addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
        });
    }
    if (!_pressedTile) self.state=UIGestureRecognizerStateFailed;
}
- (void)finishPress {
    [self stopSampling];
    if (_pressedTile) CCPPressFeedback(_pressedTile,NO);
    _pressedTile=nil;
    if (_pressedAt) {
        _endedAt=CACurrentMediaTime();
        if (_endedAt-_pressedAt<.12) _pressedAt=0;
    }
    if (self.state==UIGestureRecognizerStatePossible) self.state=UIGestureRecognizerStateFailed;
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event { [self finishPress]; }
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event { [self finishPress]; }
- (void)reset {
    [self stopSampling];
    if (_pressedTile) CCPPressFeedback(_pressedTile,NO);
    _pressedTile=nil;
    [super reset];
}
@end

static CGRect rect(CCRect r) { return CGRectMake(r.x,r.y,r.width,r.height); }
static UIView *passive(CGRect frame) {
    UIView *v=[[UIView alloc] initWithFrame:frame];
    v.userInteractionEnabled=NO;
    v.accessibilityElementsHidden=YES;
    return v;
}
static UIColor *material(void) {
    // Both the moving panel and its sibling tiles live on the window,
    // outside the module hierarchy that normally hides the background.
    if (CCFlag(CCActive(),@"ccbHideModuleBackground")) return UIColor.clearColor;
    BOOL solid=UIAccessibilityIsReduceTransparencyEnabled();
    return [UIColor colorWithWhite:solid?.069:0 alpha:CCPTransitionTint(solid)];
}

@implementation CCPExpandedFace {
    BOOL _hasDetail;
    UIView *_stockDisc;
    UILabel *_lines[2];
}
- (instancetype)init {
    if (!(self=[super init])) return nil;
    _caption=passive(CGRectMake(0,0,136,32));
    for (int line=0;line<2;line++) {
        UILabel *label=_lines[line]=[UILabel new];
        label.textColor=UIColor.whiteColor;
        [_caption addSubview:label];
    }
    return self;
}
// Only the drawing views are reusable. Always reload the status, color,
// visibility and any metrics previously fitted to the native labels.
- (void)configureKind:(int)kind active:(BOOL)active title:(NSString *)title
               detail:(NSString *)detail glyph:(UIView *)glyph {
    if (glyph) _disc=glyph;
    else {
        if (!_stockDisc) {
            _stockDisc=passive(CGRectMake(0,0,62,62));
            _stockDisc.layer.cornerRadius=31;
            UIImageView *image=[[UIImageView alloc] initWithImage:CCPConnectionGlyph(kind)];
            image.tintColor=UIColor.whiteColor;
            image.contentMode=UIViewContentModeScaleAspectFit;
            image.frame=CGRectMake(16,16,30,30);
            [_stockDisc addSubview:image];
        }
        _disc=_stockDisc;
        UIColor *on=kind==CCPPlane?UIColor.systemOrangeColor:
            (kind==CCPData || kind==CCPHotspot)?UIColor.systemGreenColor:UIColor.systemBlueColor;
        NSDictionary *options=CCActive();
        BOOL hidden=CCFlag(options,@"ccbConnectivityHideMaskEnabled") &&
            !(active && CCFlag(options,@"ccbConnectivityHideMaskMode"));
        _disc.backgroundColor=hidden?nil:(active?on:[UIColor colorWithWhite:1 alpha:.14]);
    }
    BOOL resetMetrics=_aligned || CGRectIsEmpty(_lines[0].bounds);
    _aligned=NO;
    _hasDetail=detail.length>0;
    for (int line=0;line<2;line++) {
        UILabel *label=_lines[line];
        NSString *text=line?(_hasDetail?detail:(CCChinese84()?(active?@"已开启":@"已关闭"):(active?@"Bật":@"Tắt"))):
                              (title.length?title:CCPFullName(kind));
        if (![text isEqualToString:label.text]) label.text=text;
        if (!resetMetrics) continue;
        label.frame=CGRectMake(0,15*line,136,16);
        label.textAlignment=NSTextAlignmentCenter;
        label.font=[UIFont systemFontOfSize:11.5 weight:line?UIFontWeightRegular:UIFontWeightSemibold];
        label.lineBreakMode=NSLineBreakByTruncatingTail;
        label.adjustsFontSizeToFitWidth=YES;
        label.minimumScaleFactor=.75;
    }
}
// Mirror native label metrics while the sheet is still forming. Never
// move a real label, depend on a private label name or snapshot the whole
// module. Some versions reuse hidden or zero-sized labels in compact mode.
- (void)alignCaptionWithWrapper:(UIView *)wrapper slot:(CCRect)slot {
    UIWindow *window=wrapper.window;
    if (_aligned || !window || slot.width<12 || _caption.subviews.count!=2) return;
    UILabel *status=_lines[1];
    __block UILabel *upper=nil,*lower=nil;
    __block CGRect first=CGRectZero,second=CGRectZero;
    CGFloat x=slot.x+slot.width*.5,y=slot.y+slot.height*.5;
    CCVisit(wrapper,5,^(UIView *v) {
        if (![v isKindOfClass:UILabel.class] || v.hidden || CGRectIsEmpty(v.bounds)) return;
        UILabel *label=(UILabel *)v;
        if (!label.text.length || label.text.length>128) return;
        CGRect r=[v convertRect:v.bounds toView:window];
        CGFloat dy=(CGRectGetMidY(r)-y)/slot.height;
        if (fabs(CGRectGetMidX(r)-x)>.35*slot.width || r.size.width>slot.width*3.2 ||
            r.size.height>slot.height*.55 || !CCPFlightRectOK(CCPWindowRect(r))) return;
        if (dy>.51 && dy<.87) { upper=label;first=r; }
        if (dy>=.87 && dy<1.28 && (!lower || [label.text isEqualToString:status.text])) {
            lower=label;
            second=r;
        }
    });
    if (!upper || !lower || CGRectGetMidY(second)-CGRectGetMidY(first)<5) return;
    for (int n=0;n<2;n++) {
        UILabel *src=n?lower:upper,*dst=_lines[n];
        CCPCaptionFit fit=CCPFitCaption(CCPWindowRect(n?second:first),slot,
                                          n==1,_hasDetail,[dst.text isEqualToString:src.text]);
        if (fit.useLabel) dst.text=src.text;
        dst.font=src.font;
        dst.textAlignment=fit.center?NSTextAlignmentCenter:src.textAlignment;
        dst.lineBreakMode=src.lineBreakMode;
        dst.minimumScaleFactor=src.minimumScaleFactor;
        dst.adjustsFontSizeToFitWidth=src.adjustsFontSizeToFitWidth;
        dst.frame=CGRectOffset(rect(fit.frame),68-x,16-y-slot.height*.85);
    }
    _aligned=YES;
}
@end

static void placeDisc(UIView *view,CCRect disc) {
    CGFloat side=MAX(view.bounds.size.width,view.bounds.size.height);
    if (side<=0) return;
    CGFloat scale=disc.width/side;
    view.center=CGPointMake(disc.x+disc.width*.5,disc.y+disc.height*.5);
    view.transform=CGAffineTransformMakeScale(scale,scale);
}

// Initial tracks share the system commit time. Corrections use the original
// epoch. A still frame can be installed without allocating any animations.
typedef struct { int steps; double start,duration; NSInteger maximum; } CCPClock;
static void setModel(CALayer *layer,NSString *key,id value) {
    if ([key isEqualToString:@"path"])
        ((CAShapeLayer *)layer).path=(__bridge CGPathRef)value;
    else [layer setValue:value forKey:key];
}
static void track(CALayer *layer,NSString *key,CCPClock clock,CCPTrackSpan span,id (^value)(int)) {
    int indices[CCPMaxSteps+1];
    int count=CCPSpanIndices(span,clock.steps,indices);
    if (count<=1 || !(clock.duration>0)) {
        setModel(layer,key,value(clock.steps));
        [layer removeAnimationForKey:key];
        return;
    }
    NSMutableArray *values=[NSMutableArray arrayWithCapacity:count];
    NSMutableArray *times=count==clock.steps+1?nil:[NSMutableArray arrayWithCapacity:count];
    for (int i=0;i<count;i++) {
        int n=indices[i];
        [values addObject:value(n)];
        if (times) [times addObject:@(n/(double)clock.steps)];
    }
    setModel(layer,key,values.lastObject);
    CAKeyframeAnimation *a=[CAKeyframeAnimation animationWithKeyPath:key];
    a.values=values;
    a.keyTimes=times;
    a.duration=clock.duration;
    // ProMotion is a preference for the compositor, not a requirement
    // that SpringBoard execute the lifetime observer at the same rate.
    if (clock.maximum>60 && [key isEqualToString:@"bounds"])
        a.preferredFrameRateRange=CAFrameRateRangeMake(60,clock.maximum,clock.maximum);
    if (clock.start>0) a.beginTime=[layer convertTime:clock.start fromLayer:nil];
    a.calculationMode=kCAAnimationLinear;
    a.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
    [layer addAnimation:a forKey:key];
}
static CCPTrackSpan scalar(CALayer *layer,NSString *key,CCPClock clock,double (^sample)(int)) {
    double v[CCPMaxSteps+1];
    for (int i=0;i<=clock.steps;i++) v[i]=sample(i);
    const double *numbers=v;
    track(layer,key,clock,CCPChangingSpan(v,clock.steps),^id(int i){ return @(numbers[i]); });
    return CCPVisibleSpan(v,clock.steps);
}
static NSValue *scaled(CGFloat s) {
    return [NSValue valueWithCATransform3D:CATransform3DMakeScale(s,s,1)];
}
static CGPoint centerOf(CCRect r) {
    return CGPointMake(r.x+r.width*.5,r.y+r.height*.5);
}
static void travel(UIView *view,CCPClock clock,CCPTrackSpan span,const CCPMotionSample *samples) {
    CGFloat side=MAX(view.bounds.size.width,view.bounds.size.height);
    if (!(side>0)) return;
    track(view.layer,@"position",clock,span,^id(int n){
        return [NSValue valueWithCGPoint:centerOf(samples[n].flight.icon)];
    });
    track(view.layer,@"transform",clock,span,^id(int n){
        return scaled(samples[n].flight.icon.width/side);
    });
}
// Use a fixed number of segments even at zero corner radius. Core Animation
// can then interpolate every point of the aperture between adjacent samples.
static id aperture(CGRect outer,CGRect b,CGFloat r) {
    CGFloat x=CGRectGetMinX(b),y=CGRectGetMinY(b),X=CGRectGetMaxX(b),Y=CGRectGetMaxY(b);
    CGFloat d=r*(1-.55228474983);
    CGMutablePathRef path=CGPathCreateMutable();
    CGPathAddRect(path,NULL,outer);
    CGPathMoveToPoint(path,NULL,x+r,y);
    CGPathAddLineToPoint(path,NULL,X-r,y);
    CGPathAddCurveToPoint(path,NULL,X-d,y,X,y+d,X,y+r);
    CGPathAddLineToPoint(path,NULL,X,Y-r);
    CGPathAddCurveToPoint(path,NULL,X,Y-d,X-d,Y,X-r,Y);
    CGPathAddLineToPoint(path,NULL,x+r,Y);
    CGPathAddCurveToPoint(path,NULL,x+d,Y,x,Y-d,x,Y-r);
    CGPathAddLineToPoint(path,NULL,x,y+r);
    CGPathAddCurveToPoint(path,NULL,x,y+d,x+d,y,x+r,y);
    CGPathCloseSubpath(path);
    return CFBridgingRelease(path);
}

@implementation CCPSplitMotion {
    __weak UIWindow *_window;
    __weak UIView *_host,*_surface;
    CALayer *_veil;
    CALayer *_common118,*_pressed118;
    CGFloat _commonGain119,_pressedGain119;
    CGRect _group118;
    BOOL _separate118;
    CAShapeLayer *_cutout;
    UIView *_canvas,*_siblings,*_panel,*_label,*_icon;
    NSArray<CCPExpandedFace *> *_faces;
    CADisplayLink *_clock;
    CCPExpandedLayout _layout,_pendingLayout;
    CCPRevealPlan _plan;
    CCPMotionStart _initial;
    CCPPlayback _playback;
    CCRect _panels[CCPMaxSteps+1];
    int _panelSteps;
    unsigned _layoutChecks;
    BOOL _staged,_corrected;
    BOOL _opening,_measured,_locked,_blendGlyph,_customRadius,_geometryDirty,_captionsDirty;
    CGFloat _bounceX,_bounceY,_bounceScale,_labelOpacity;
}
- (instancetype)initWithOrigin:(CCPFlightOrigin)origin window:(UIWindow *)window {
    if (!window || origin.kind<0 || origin.kind>=CCPCount ||
        !CCPFlightRectOK(origin.tile[origin.kind]) || !CCPFlightRectOK(origin.icon[origin.kind])) return nil;
    if ((self=[super init])) {
        _origin=origin;
        _window=window;
        _layout=CCPInitialLayout(CCPWindowRect(window.bounds));
    }
    return self;
}
- (BOOL)running { return _canvas!=nil; }
- (BOOL)returning { return _clock && !_opening; }
- (BOOL)acceptsMeasurement { return _opening && !_locked; }
- (BOOL)takeLayoutCheck {
    // The hook explicitly measures on return from UIKit and at completion.
    // Between those points only revisit missing geometry or early labels.
    if (!_canvas || _staged || !self.acceptsMeasurement) return NO;
    if (_layoutChecks>=3) return NO;
    if (_measured) {
        if (_corrected || _geometryDirty || [self fractionAt:CACurrentMediaTime()]>=.17) return NO;
        BOOL missing=NO;
        for (CCPExpandedFace *face in _faces) if (!face.aligned) { missing=YES; break; }
        if (!missing) return NO;
    }
    // Count attempts even when a hidden wrapper or a missing child makes
    // the caller return before it has collected all six rectangles.
    ++_layoutChecks;
    return YES;
}
- (void)measureExpandedLayout:(CCPExpandedLayout)layout controllers:(NSArray *)controllers {
    if (_locked || !_opening) return;
    if (!CCPFitExpandedGrid(&layout)) return;
    _measured=YES;
    if (!_canvas) { _layout=layout; return; }
    // Keep the installed layout paired with its reveal plan until the
    // next commit. An interruption can arrive between layout and tick.
    _geometryDirty=CCPLayoutChanged(&_layout,&layout);
    if (_geometryDirty) _pendingLayout=layout;
    if (_faces.count==CCPCount && controllers.count==CCPCount &&
        CCPFlightProgress(_initial.from,YES,[self fractionAt:CACurrentMediaTime()]*_playback.duration,_playback.duration)<.48) {
        for (int i=0;i<CCPCount;i++) {
            UIViewController *controller=controllers[i];
            if (_faces[i].aligned) continue;
            [_faces[i] alignCaptionWithWrapper:controller.viewIfLoaded slot:layout.slot[i]];
            if (_faces[i].aligned) _captionsDirty=YES;
        }
    }
}
- (void)freezeExpandedLayout { if (_measured) _locked=YES; }
// The canvas contains only passive copies. Release them synchronously, so
// an interrupted transition can reuse them before the autorelease pool drains.
static void retireCopy(UIView *copy) {
    if (!copy) return;
    [copy removeFromSuperview];
    [copy.layer removeAllAnimations];
    copy.transform=CGAffineTransformIdentity;
    copy.alpha=1;
}
- (void)stop {
    if (!_canvas && !_clock && !_veil) { _didLand=nil; return; }
    [_clock invalidate]; _clock=nil;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    UIView *surface=_surface;
    if (_veil && surface.layer.mask==_veil) surface.layer.mask=nil;
    if (_geometryDirty && _opening) _layout=_pendingLayout;
    _staged=_geometryDirty=_captionsDirty=NO;
    _panelSteps=0;
    if (_panel) CCVEndConnection118(_panel);
    _common118=_pressed118=nil;
    [_canvas removeFromSuperview];
    for (UIView *copy in _siblings.subviews) retireCopy(copy);
    retireCopy(_label);
    for (CCPExpandedFace *face in _faces) {
        retireCopy(face.caption);
        retireCopy(face.disc);
        face.disc=nil;
    }
    _canvas=_panel=_icon=_label=_siblings=nil;
    _faces=nil; _cutout=nil; _veil=nil; _didLand=nil;
    [CATransaction commit];
}
- (void)dealloc { [self stop]; }
- (double)fractionAt:(double)time {
    return CCPPlaybackFraction(_playback,time);
}
- (CGAffineTransform)transformForSample:(CCPMotionSample)a {
    CGPoint origin=centerOf(_origin.tile[_origin.kind]),panel=centerOf(a.flight.panel);
    CGAffineTransform lift=_origin.lift;
    CGFloat z=a.settle*.64;
    CGFloat dx=(panel.x-origin.x)*a.settle-(panel.x-CGRectGetMidX(_canvas.bounds))*z;
    CGFloat dy=(panel.y-origin.y)*a.settle-(panel.y-CGRectGetMidY(_canvas.bounds))*z;
    CGFloat scale=1+z+(lift.a-1)*a.lift+a.carry*_bounceScale;
    return CGAffineTransformMake(scale,0,0,scale,dx+lift.tx*a.lift+a.carry*_bounceX,
                                 dy+lift.ty*a.lift+a.carry*_bounceY);
}
- (void)placeFaces {
    for (int i=0;i<CCPCount;i++) {
        CCPExpandedFace *face=_faces[i];
        CCRect slot=_layout.slot[i];
        if (i!=_origin.kind) placeDisc(face.disc,slot);
        CGFloat s=MIN(slot.width/62.,_layout.panel.width/(136.*(_layout.panel.width>_layout.panel.height?3:2)));
        face.caption.transform=face.aligned?CGAffineTransformIdentity:CGAffineTransformMakeScale(s,s);
        face.caption.center=CGPointMake(slot.x+slot.width*.5,slot.y+slot.height*1.35);
    }
}
// Keep the media in the same window coordinates and on the same Core
// Animation clock as the moving panel. No per-frame main-thread resizing.
- (void)prepareMedia118:(NSArray<CCPConnectionTile *> *)tiles area:(CGRect)group {
    _separate118=CCVBeginConnection118(_panel);
    int k=_origin.kind;
    _group118=group;
    _common118=CCVConnectionCopy118(_panel,_panel,-1);
    if (_separate118) _pressed118=CCVConnectionCopy118(_panel,_panel,k);
    // Save the resting values once. A corrected or reversed track already
    // has its destination opacity on the model layer.
    _commonGain119=_common118.opacity;
    _pressedGain119=_pressed118.opacity;
    if (!_separate118) {
        if (!_common118 || tiles.count<2) return;
        // One shared copy under the whole row, irrespective of how many
        // cells are visible. Its coordinates match the live compact mask.
        UIView *strip=passive(group);
        strip.bounds=group;
        [_siblings insertSubview:strip atIndex:0];
        CALayer *media=CCVConnectionCopy118(_panel,strip,-1);
        if (!media) { [strip removeFromSuperview];return; }
        CGMutablePathRef holes=CGPathCreateMutable();
        for (CCPConnectionTile *tile in tiles) {
            if (tile.kind==k) continue;
            CGRect r=CGRectOffset(tile.frame,-group.origin.x,-group.origin.y);
            CGFloat radius=MIN(tile.layer.cornerRadius,.5*MIN(r.size.width,r.size.height));
            CGPathAddRoundedRect(holes,NULL,r,radius,radius);
            tile.backgroundColor=UIColor.clearColor;
        }
        CAShapeLayer *mask=[CAShapeLayer layer];
        mask.frame=group;mask.path=holes;strip.layer.mask=mask;
        CGPathRelease(holes);
        media.position=CGPointMake(CGRectGetMidX(group),CGRectGetMidY(group));
        CGFloat z=MAX(group.size.width/media.bounds.size.width,group.size.height/media.bounds.size.height);
        media.transform=CATransform3DMakeScale(z,z,1);
        return;
    }
    // The selected tile travels inside the panel. The others are already
    // clipped by the sibling aperture and fade with their original glyphs.
    for (CCPConnectionTile *tile in tiles) {
        if (tile.kind==k) continue;
        CALayer *media=CCVConnectionCopy118(_panel,tile,tile.kind);
        if (!media) continue;
        CGRect b=tile.bounds;
        CGFloat z=MAX(b.size.width/media.bounds.size.width,b.size.height/media.bounds.size.height);
        media.position=CGPointMake(CGRectGetMidX(b),CGRectGetMidY(b));
        media.transform=CATransform3DMakeScale(z,z,1);
    }
}
- (void)mediaTracks118:(CALayer *)layer compact:(BOOL)compact
                  clock:(CCPClock)clock span:(CCPTrackSpan)span samples:(const CCPMotionSample *)a {
    if (!layer || layer.superlayer!=_panel.layer) return;
    if (clock.steps<0 || clock.steps>CCPMaxSteps) return;
    CCVFit118 frames[CCPMaxSteps+1]={0};
    CGSize size=layer.bounds.size;
    CCRect origin=_origin.tile[_origin.kind];
    CGFloat dx=CGRectGetMidX(_group118)-centerOf(origin).x;
    CGFloat dy=CGRectGetMidY(_group118)-centerOf(origin).y;
    for (int n=0;n<=clock.steps;n++) {
        CCRect p=a[n].flight.panel;
        CGPoint c=centerOf(p);
        frames[n]=CCVConnectionFit118(size.width,size.height,c.x,c.y,p.width,p.height,
            c.x+dx,c.y+dy,_group118.size.width,_group118.size.height,a[n].p,!_separate118);
    }
    const CCVFit118 *fit=frames;
    track(layer,@"position",clock,span,^id(int n){
        return [NSValue valueWithCGPoint:CGPointMake(fit[n].x,fit[n].y)];
    });
    track(layer,@"transform",clock,span,^id(int n){return scaled(fit[n].scale);});
    if (_separate118 && (!compact || _commonGain119<1)) {
        CGFloat tileGain=_pressedGain119,groupGain=_commonGain119;
        scalar(layer,@"opacity",clock,^double(int n){
            return CCVFlightGain119(a[n].p,compact,tileGain,groupGain);
        });
    }
}
- (void)installTracks {
    int k=_origin.kind;
    CCRect tile=_origin.tile[k],glyph=_origin.icon[k];
    // A fresh opened/closed endpoint needs neither a reveal search nor
    // a full animation until UIKit has returned the destination layout.
    if (!_staged) _plan=CCPPlanReveals(tile,glyph,_layout,k);
    if (!_staged || !_opening) [self placeFaces];
    int steps=0;
    NSInteger maximum=0;
    if (!_staged) {
        UIScreen *screen=_window.screen;
        
        maximum=screen.maximumFramesPerSecond;
        // Only request high refresh when the screen and power budget allow it.
        if (maximum>60) {
            NSProcessInfo *process=NSProcessInfo.processInfo;
            if (process.lowPowerModeEnabled || process.thermalState>=NSProcessInfoThermalStateSerious)
                maximum=60;
        }
        maximum=MIN(120,maximum);
        steps=CCPTrackSteps(_opening,(int)maximum,NO);
    }
    CCPMotionSample buffer[CCPMaxSteps+1];
    CGFloat radius=_host.layer.cornerRadius;
    if (_customRadius) radius=_origin.radius;
    else if (radius<20) radius=MIN(42,_layout.panel.width*.112);
    _panelSteps=steps;
    for (int n=0;n<=steps;n++) {
        buffer[n]=CCPMotionAt(_initial,tile,glyph,_layout,k,&_plan,steps?n/(double)steps:0);
        _panels[n]=buffer[n].flight.panel;
    }
    const CCPMotionSample *a=buffer;
    CCPClock clock={steps,CCPPlaybackBegin(_playback),_staged?0:_playback.duration,maximum};
    // The sheet and glyph are stationary during the final overshoot.
    // The transform of the common canvas supplies that movement.
    CCPTrackSpan travelSpan=CCPTravelSpan(a,steps);
    double (^corner)(int)=^double(int n) {
        CCRect p=a[n].flight.panel;
        return MIN(MIN(p.width,p.height)*.5,self->_origin.radius+(radius-self->_origin.radius)*a[n].p);
    };
    track(_panel.layer,@"bounds",clock,travelSpan,^id(int n){
        return [NSValue valueWithCGRect:rect(a[n].flight.panel)];
    });
    track(_panel.layer,@"position",clock,travelSpan,^id(int n){
        return [NSValue valueWithCGPoint:centerOf(a[n].flight.panel)];
    });
    scalar(_panel.layer,@"cornerRadius",clock,corner);
    [self mediaTracks118:_common118 compact:NO clock:clock span:travelSpan samples:a];
    [self mediaTracks118:_pressed118 compact:YES clock:clock span:travelSpan samples:a];
    CCPTrackSpan visible=scalar(_siblings.layer,@"opacity",clock,^double(int n){return a[n].flight.siblings;});
    CGRect outer=_cutout.bounds;
    CGPoint offset=_siblings.bounds.origin;
    track(_cutout,@"path",clock,visible,^id(int n){
        CGRect b=CGRectOffset(rect(a[n].flight.panel),-offset.x,-offset.y);
        return aperture(outer,b,corner(n));
    });
    double labelOpacity=_labelOpacity;
    CCPTrackSpan labelSpan=scalar(_label.layer,@"opacity",clock,^double(int n){
        return a[n].flight.label*labelOpacity;
    });
    CCPTrackSpan zoomSpan=_initial.press?labelSpan:(CCPTrackSpan){0,0};
    track(_label.layer,@"transform",clock,zoomSpan,^id(int n){
        return scaled(1-a[n].press*(1-CCPFade(a[n].p,0,.36)));
    });
    track(_label.layer,@"position",clock,labelSpan,^id(int n){
        CGFloat scale=1-a[n].press*(1-CCPFade(a[n].p,0,.36));
        CGPoint c=centerOf(a[n].flight.icon);
        c.x+=(centerOf(tile).x-centerOf(glyph).x)*scale;
        return [NSValue valueWithCGPoint:c];
    });
    travel(_icon,clock,travelSpan,a);
    if (_blendGlyph) {
        UIView *end=_faces[k].disc;
        travel(end,clock,travelSpan,a);
        scalar(end.layer,@"opacity",clock,^double(int n){return a[n].p;});
        scalar(_icon.layer,@"opacity",clock,^double(int n){return 1-CCPFade(a[n].p,.60,1);});
    }
    for(int i=0;i<CCPCount;i++) {
        CCPExpandedFace *face=_faces[i];
        if (i!=k) scalar(face.disc.layer,@"opacity",clock,^double(int n){return a[n].face[i].icon;});
        scalar(face.caption.layer,@"opacity",clock,^double(int n){return a[n].face[i].title;});
    }
    CCPTrackSpan canvasSpan={0,(_opening || _initial.reversed)?steps:0};
    track(_canvas.layer,@"transform",clock,canvasSpan,^id(int n){
        return [NSValue valueWithCATransform3D:CATransform3DMakeAffineTransform([self transformForSample:a[n]])];
    });
    _geometryDirty=_captionsDirty=NO;
}
- (void)commitMotion {
    if (!_staged || !_canvas) return;
    _staged=NO;
    if (_geometryDirty) _layout=_pendingLayout;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    [self installTracks];
    [CATransaction commit];
    // No part of native layout or track construction counts as flight time.
    CCPMarkSubmitted(&_playback,CACurrentMediaTime());
}
- (void)endObservation {
    void (^land)(void)=_opening?nil:_didLand;
    [self stop];
    if (land) land();
}
- (void)tick:(CADisplayLink *)link {
    if (link!=_clock) return;
    UIWindow *window=_window;
    if (!window || window.hidden || _host.window!=window || _surface.window!=window || _surface.layer.mask!=_veil ||
        !CGSizeEqualToSize(window.bounds.size,_origin.windowSize) || UIAccessibilityIsReduceMotionEnabled()) {
        [self endObservation]; return;
    }
    if (_surface!=_host && ![_host isDescendantOfView:_surface]) {
        if (_host.layer.mask) { [self endObservation]; return; }
        [CATransaction begin]; [CATransaction setDisableActions:YES];
        _surface.layer.mask=nil;
        _surface=_host;
        _surface.layer.mask=_veil;
        [CATransaction commit];
    }
    // Fallback for an interrupted native callback. Normal submission
    // happens synchronously on return from the expansion hook.
    if (_staged) { [self commitMotion]; return; }
    if (!_playback.epoch) {
        CALayer *layer=_panel.layer;
        double start=[layer animationForKey:@"bounds"].beginTime;
        double epoch=start>0?[layer convertTime:start toLayer:nil]:0;
        CCPResolveEpoch(&_playback,epoch,link.timestamp,CACurrentMediaTime());
    }
    double t=[self fractionAt:link.timestamp];
    if (t<1 && ((_geometryDirty && !_corrected) || _captionsDirty)) {
        [CATransaction begin]; [CATransaction setDisableActions:YES];
        if (_geometryDirty && !_corrected) {
            // Coalesce the first complete late layout. While iOS animates
            // ancestors it can emit several transient scales in succession.
            _corrected=YES;
            _layout=_pendingLayout;
            [self installTracks];
        } else if (_captionsDirty) { [self placeFaces]; _captionsDirty=NO; }
        [CATransaction commit];
    }
    if (t>=1) {
        // If UIKit deferred the outer transaction, the estimated clock
        // can finish just ahead of the compositor. Never expose native
        // controls over that last moving frame. Bound the fallback too.
        if (link.timestamp<_playback.epoch+_playback.duration+.08 &&
            [_panel.layer animationForKey:@"bounds"]) {
            CALayer *layer=_panel.layer;
            CALayer *live=layer.presentationLayer;
            if (live && (fabs(live.bounds.size.width-layer.bounds.size.width)>.5 ||
                fabs(live.bounds.size.height-layer.bounds.size.height)>.5 ||
                fabs(live.position.x-layer.position.x)>.5 ||
                fabs(live.position.y-layer.position.y)>.5)) return;
        }
        [_clock invalidate]; _clock=nil;
        if (_opening) { [self freezeExpandedLayout]; [self stop]; }
        else {
            void (^land)(void)=_didLand;
            _didLand=nil;
            if (land) land(); else [self stop];
        }
    }
}
- (void)begin:(BOOL)opening host:(UIView *)host surface:(UIView *)surface
       tiles:(NSArray<CCPConnectionTile *> *)tiles icons:(NSDictionary<NSNumber *, UIView *> *)icons
       faces:(NSArray<CCPExpandedFace *> *)faces {
    UIWindow *window=_window;
    if (_canvas && host==_host && _surface) surface=_surface;
    if (!window || host.window!=window || surface.window!=window ||
        !CGSizeEqualToSize(window.bounds.size,_origin.windowSize) || UIAccessibilityIsReduceMotionEnabled() ||
        (surface.layer.mask && surface.layer.mask!=_veil)) {
        [self stop]; return;
    }
    BOOL reversed=_canvas && _surface==surface;
    if (reversed && _opening==opening) return;
    if (!reversed && _canvas) [self stop];
    if (!reversed) {
        if (faces.count!=CCPCount) return;
        _surface=surface; _host=host;
        _canvas=passive(window.bounds); _canvas.bounds=window.bounds;
        CGRect area=CGRectNull;
        for (CCPConnectionTile *tile in tiles)
            area=CGRectUnion(area,rect(_origin.tile[tile.kind]));
        if (CGRectIsNull(area)) { [self stop]; return; }
        CGRect group=area;
        area=CGRectInset(CGRectIntegral(area),-2,-2);
        _siblings=passive(area); _siblings.bounds=area;
        _siblings.layer.allowsGroupOpacity=YES;
        _cutout=[CAShapeLayer layer];
        _cutout.frame=area;
        _cutout.fillRule=kCAFillRuleEvenOdd;
        _siblings.layer.mask=_cutout;
        [_canvas addSubview:_siblings];
        _panel=passive(CGRectZero);
        _customRadius=CCFlag(CCActive(),@"ccbRadiusEnabled");
        _panel.backgroundColor=material();
        _panel.clipsToBounds=YES;
        _panel.layer.cornerCurve=kCACornerCurveContinuous;
        [_canvas addSubview:_panel];
        int k=_origin.kind;
        _faces=faces;
        for (int i=0;i<CCPCount;i++) {
            if (!opening && i<(int)_references.count) {
                UIViewController *controller=(__bridge UIViewController *)[_references pointerAtIndex:i];
                [_faces[i] alignCaptionWithWrapper:controller.viewIfLoaded slot:_layout.slot[i]];
            }
            if (i!=k) [_panel addSubview:_faces[i].disc];
            [_panel addSubview:_faces[i].caption];
        }
        for (CCPConnectionTile *tile in tiles) {
            int i=tile.kind;
            tile.frame=rect(_origin.tile[i]);
            [tile layoutIfNeeded];
            UIView *glyph=icons[@(i)];
            if (i==k) {
                _label=tile;
                _labelOpacity=tile.alpha;
                _label.backgroundColor=UIColor.clearColor;
                [_canvas addSubview:tile];
                _icon=glyph ?: [tile takeTransitionIcon];
                [_canvas addSubview:_icon];
                _blendGlyph=!glyph;
                if (_blendGlyph) [_canvas addSubview:_faces[i].disc];
            } else {
                tile.backgroundColor=_panel.backgroundColor;
                [_siblings addSubview:tile];
                if (glyph) {
                    placeDisc(glyph,_origin.icon[i]);
                    [_siblings addSubview:glyph];
                }
            }
        }
        if (!_icon) { [self stop]; return; }
        _veil=[CALayer layer]; _veil.frame=surface.bounds;
        _veil.backgroundColor=UIColor.blackColor.CGColor;
        _veil.opacity=0;
        surface.layer.mask=_veil;
        [window addSubview:_canvas];
        [self prepareMedia118:tiles area:group];
    }
    CCPMotionStart next={.from=opening?0:1,.opening=opening,.press=opening?_origin.press:0,
                         .lift=opening?1:0,.reversed=reversed};
    CGAffineTransform shown=CGAffineTransformIdentity;
    if (reversed) {
        int k=_origin.kind;
        double t=[self fractionAt:CACurrentMediaTime()];
        if (_playback.epoch && _panelSteps && [_panel.layer animationForKey:@"bounds"]) {
            CALayer *live=_panel.layer.presentationLayer;
            if (live) t=CCPDisplayedFraction(_panels,_panelSteps,CCPWindowRect(live.bounds),t);
        }
        // A queued measurement did not contribute to the visible frame.
        // Do not snap to that layout at the instant the user changes direction.
        _geometryDirty=_captionsDirty=NO;
        CCPMotionSample current=CCPMotionAt(_initial,_origin.tile[k],_origin.icon[k],
                                            _layout,k,&_plan,t);
        shown=[self transformForSample:current];
        next.from=current.p;
        next.press=current.press;
        next.lift=current.lift;
        next.opacity=current.flight.siblings;
    }
    _bounceX=_bounceY=_bounceScale=0;
    if (reversed) {
        _bounceX=shown.tx-_origin.lift.tx*next.lift;
        _bounceY=shown.ty-_origin.lift.ty*next.lift;
        _bounceScale=shown.a-1-(_origin.lift.a-1)*next.lift;
    }
    _opening=opening;
    if (opening) {
        _didLand=nil;
        _locked=_measured=NO;
        _layoutChecks=0;
    }
    _initial=next;
    _staged=YES;
    _corrected=NO;
    _playback=(CCPPlayback){.duration=CCPFlightDuration(next.from,opening)};
    if (!reversed) {
        // Keep a complete static endpoint over the restored system controls
        // even if UIKit flushes its current transaction during setup.
        [CATransaction begin]; [CATransaction setDisableActions:YES];
        [self installTracks];
        [CATransaction commit];
    }
    if (!_clock) {
        _clock=[CADisplayLink displayLinkWithTarget:self selector:@selector(tick:)];
        // Let iOS schedule the observer. CA interpolates independently
        // and does not need a maximum-rate main-thread display link.
        _clock.preferredFramesPerSecond=60;
        [_clock addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    }
}
@end
