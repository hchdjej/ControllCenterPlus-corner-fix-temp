#import "Runtime.h"
#import "SliderThemePolicy.h"
#import "WideTrack.h"
#import "VideoTint.h"
#import "SliderReadout.h"

// The level and the outer shape have separate coordinate systems.
// The rounded layer never changes size as the value changes. Its only
// child is a square-ended rectangle with the full height of the track.
@interface ControllCenterPlusHorizontalFill : UIView
- (void)showAmount:(CGRect)rect inBounds:(CGRect)bounds radius:(CGFloat)radius;
- (void)setBackdrop:(CALayer *)layer;
- (void)tintMovie:(BOOL)movie expanded:(BOOL)expanded;
@end
@implementation ControllCenterPlusHorizontalFill {
    CALayer *_amount;
    __weak CALayer *_backdrop;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.userInteractionEnabled=NO;
        self.accessibilityElementsHidden=YES;
        self.opaque=NO;
        self.clipsToBounds=YES;
        self.layer.cornerCurve=kCACornerCurveContinuous;
        _amount=[CALayer layer];
        _amount.backgroundColor=[UIColor colorWithWhite:1 alpha:.82].CGColor;
        [self.layer addSublayer:_amount];
    }
    return self;
}
- (void)setBackdrop:(CALayer *)layer {
    _backdrop=layer;
    // Keep the movie above the stock elastic material, below the amount,
    // and independent of that amount's opacity and changing width.
    if (layer) {
        if (_amount.superlayer!=self.layer) [self.layer addSublayer:_amount];
        if (layer.superlayer!=self.layer || self.layer.sublayers.lastObject!=_amount) {
            [self.layer insertSublayer:layer below:_amount];
        }
    }
    if (!layer) [self tintMovie:NO expanded:NO];
}
- (void)tintMovie:(BOOL)movie expanded:(BOOL)expanded {
    float opacity=CCVTintWide(_backdrop!=nil,movie,expanded);
    if (_amount.opacity!=opacity) _amount.opacity=opacity;
}
- (void)showAmount:(CGRect)rect inBounds:(CGRect)bounds radius:(CGFloat)radius {
    if (!CGRectEqualToRect(self.frame,bounds)) self.frame=bounds;
    if (self.layer.cornerRadius!=radius) self.layer.cornerRadius=radius;
    if (!CGRectEqualToRect(_amount.frame,rect)) _amount.frame=rect;
}
@end

void CCWideVideoBackground(UIView *fill,CALayer *background) {
    if ([fill isKindOfClass:ControllCenterPlusHorizontalFill.class])
        [(ControllCenterPlusHorizontalFill *)fill setBackdrop:background];
}
void CCWideVideoTint(UIView *fill,BOOL movie,BOOL expanded) {
    if ([fill isKindOfClass:ControllCenterPlusHorizontalFill.class])
        [(ControllCenterPlusHorizontalFill *)fill tintMovie:movie expanded:expanded];
}
static char trackKey;
@interface ControllCenterPlusWideTrack : NSObject <UIGestureRecognizerDelegate>
@property(nonatomic,weak) UIControl *control;
@property(nonatomic,strong) UIPanGestureRecognizer *pan;
@property(nonatomic,strong) NSHashTable<UIPanGestureRecognizer *> *paused;
@property(nonatomic,strong) NSHashTable<UIView *> *hidden;
@property(nonatomic,strong) ControllCenterPlusHorizontalFill *surface;
@property(nonatomic) BOOL needsSymbol;
@property(nonatomic) BOOL glyphClipped;
@property(nonatomic) BOOL useDouble;
@property(nonatomic) BOOL tracking;
@property(nonatomic) BOOL detaching;
@property(nonatomic) BOOL painting;
- (void)paint:(double)level;
- (void)detach;
@end

static ControllCenterPlusWideTrack *trackFor(UIView *v) { return objc_getAssociatedObject(v,&trackKey); }
UIView *CCWideFillView(UIView *v) { return trackFor(v).surface; }
BOOL CCHasWideTrack(UIView *v) { return trackFor(v)!=nil; }
BOOL CCWideNeedsSymbol(UIView *v) { return trackFor(v).needsSymbol; }
BOOL CCWideGlyphClipped(UIView *v) { return trackFor(v).glyphClipped; }
BOOL CCWideIsTracking(UIView *v) { return trackFor(v).tracking; }
// The surrounding module asks the slider which gestures block expansion.
// Keep the same non-level gestures, so a stationary long press still expands.
NSArray *CCWideBlockingGestures(UIView *v,NSArray *system) {
    ControllCenterPlusWideTrack *track=trackFor(v);
    if (!track || track.detaching || ![system isKindOfClass:NSArray.class]) return system;
    NSMutableArray *list=[system mutableCopy];
    for (UIGestureRecognizer *g in track.paused) [list removeObjectIdenticalTo:g];
    if (![list containsObject:track.pan]) [list addObject:track.pan];
    return [list copy];
}
void CCWideValueChanged(UIView *v,double level) {
    if (NSThread.isMainThread) [trackFor(v) paint:level];
}

static UIView *subview(UIView *v,NSString *key) {
    if (![v respondsToSelector:NSSelectorFromString(key)] &&
        !class_getInstanceVariable(v.class,[@"_" stringByAppendingString:key].UTF8String)) return nil;
    id item=CCField(v,key);
    return [item isKindOfClass:UIView.class] && item!=v && [item isDescendantOfView:v]?item:nil;
}
@implementation ControllCenterPlusWideTrack {
    CCWideDrag _drag;
}
- (instancetype)initWithControl:(UIControl *)control {
    if (!(self=[super init])) return nil;
    // Do not replace any gestures until we know values can be delivered.
    NSMethodSignature *get=[control methodSignatureForSelector:@selector(value)];
    NSMethodSignature *set=[control methodSignatureForSelector:@selector(setValue:)];
    if (get.numberOfArguments!=2 || set.numberOfArguments!=3 || set.methodReturnType[0]!='v' ||
        (get.methodReturnType[0]!='f' && get.methodReturnType[0]!='d') ||
        get.methodReturnType[0]!=[set getArgumentTypeAtIndex:2][0]) return nil;
    _useDouble=get.methodReturnType[0]=='d';
    _control=control;
    _paused=[NSHashTable weakObjectsHashTable];
    _hidden=[NSHashTable weakObjectsHashTable];
    _surface=[[ControllCenterPlusHorizontalFill alloc] initWithFrame:control.bounds];
    _pan=[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(didPan:)];
    _pan.maximumNumberOfTouches=1;
    _pan.cancelsTouchesInView=NO;
    _pan.delegate=self;
    [control addGestureRecognizer:_pan];
    return self;
}
- (void)pauseOtherPan {
    UIControl *v=_control;
    if (!v) return;
    // On 16 the recognizer is owned directly by the slider. On 17 its
    // interaction can attach a pan at a later point in the view lifecycle.
    // Only pause the level pan, never a long press or an ancestor's gesture.
    UIPanGestureRecognizer *native=nil;
    if ([v respondsToSelector:sel_registerName("_panGestureRecognizer")])
        native=CCField(v,@"_panGestureRecognizer");
    if (!native && class_getInstanceVariable(v.class,"_interaction")) {
        id interaction=CCField(v,@"interaction");
        if ([interaction respondsToSelector:@selector(panGestureRecognizer)])
            native=CCField(interaction,@"panGestureRecognizer");
    }
    if (!native && class_getInstanceVariable(v.class,"_valueChangeGestureRecognizer"))
        native=CCField(v,@"valueChangeGestureRecognizer");
    if (![native isKindOfClass:UIPanGestureRecognizer.class] ||
        (native.view!=v && ![native.view isDescendantOfView:v])) native=nil;
    if (!native && !_paused.count) {
        for (UIGestureRecognizer *g in v.gestureRecognizers) {
            if (g==_pan || ![g isKindOfClass:UIPanGestureRecognizer.class]) continue;
            if (native) return;
            native=(UIPanGestureRecognizer *)g;
        }
    }
    for (UIPanGestureRecognizer *g in _paused)
        if (g.enabled && (g.view==v || [g.view isDescendantOfView:v])) g.enabled=NO;
    if (native && native!=_pan && native.enabled) {
        [_paused addObject:native];
        native.enabled=NO;
    }
}
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gesture {
    UIControl *v=_control;
    if (_detaching || gesture!=_pan || !v.enabled || !v.window || !CCActive() ||
        v.bounds.size.width<=v.bounds.size.height) return NO;
    CGPoint d=[_pan translationInView:v];
    if (CGPointEqualToPoint(d,CGPointZero)) d=[_pan velocityInView:v];
    return CCWideShouldBegin(d.x,d.y);
}
- (double)value {
    id c=_control;
    return _useDouble?((double(*)(id,SEL))objc_msgSend)(c,@selector(value)):
                      ((float(*)(id,SEL))objc_msgSend)(c,@selector(value));
}
- (void)finish:(BOOL)cancel {
    if (!_tracking) return;
    _tracking=NO;
    UIControl *v=_control;
    UIControlEvents events=v.allControlEvents;
    if (events & UIControlEventEditingDidEnd) [v sendActionsForControlEvents:UIControlEventEditingDidEnd];
    if (events & (UIControlEventTouchCancel|UIControlEventTouchUpInside))
        [v sendActionsForControlEvents:cancel?UIControlEventTouchCancel:UIControlEventTouchUpInside];
    [v setNeedsLayout];
}
- (void)didPan:(UIPanGestureRecognizer *)pan {
    UIControl *v=_control;
    if (_detaching || !v.enabled || !CCActive() || !v.window ||
        v.bounds.size.width<=v.bounds.size.height) { [self finish:YES]; return; }
    UIGestureRecognizerState state=pan.state;
    if (state==UIGestureRecognizerStateCancelled || state==UIGestureRecognizerStateFailed) {
        [self finish:YES]; return;
    }
    if (state==UIGestureRecognizerStateBegan) {
        _drag=CCWideStart([self value],v.bounds.size.width);
        _tracking=YES;
        [v sendActionsForControlEvents:UIControlEventTouchDown];
        [v sendActionsForControlEvents:UIControlEventEditingDidBegin];
    }
    if (!_tracking || _detaching || !v.window) return;
    // Increment relative to the level at touch-down, with no jump to the
    // finger position. Y never enters the volume/brightness calculation.
    double level=CCWidePosition(&_drag,[pan translationInView:v].x);
    if (fabs(level-[self value])>1e-7) {
        if (_useDouble) ((void(*)(id,SEL,double))objc_msgSend)(v,@selector(setValue:),level);
        else ((void(*)(id,SEL,float))objc_msgSend)(v,@selector(setValue:),(float)level);
        [v sendActionsForControlEvents:UIControlEventValueChanged];
    }
    // While tracking, the existing layer only needs a width update.
    // Refresh the hierarchy once in the subsequent layout pass.
    if (_surface.superview==v && !_detaching && v.bounds.size.width>v.bounds.size.height) {
        CGFloat w=v.bounds.size.width,h=v.bounds.size.height;
        CGRect amount=CCSliderRect(CCSliderFill(w,h,YES,[self value]));
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        [_surface showAmount:amount inBounds:v.bounds radius:_surface.layer.cornerRadius];
        [CATransaction commit];
    }
    [v setNeedsLayout];
    if (state==UIGestureRecognizerStateEnded) [self finish:NO];
}
- (void)suppressIndicator:(UIView *)item {
    if (!item || item==_surface) return;
    if (!item.hidden) {
        // The system may have made a formerly empty indicator visible.
        [_hidden addObject:item];
        item.hidden=YES;
    }
}
- (void)paint:(double)level {
    UIControl *v=_control;
    if (!v || _detaching || _painting || CGRectIsEmpty(v.bounds) || !isfinite(level)) return;
    CGRect bounds=v.bounds;
    CGFloat w=bounds.size.width,h=bounds.size.height;
    if (w<=h) return;
    CGRect amount=CCSliderRect(CCSliderFill(w,h,YES,level));
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _painting=YES;
    @try {
        [self placeInControl:v bounds:bounds amount:amount];
    } @finally {
        _painting=NO;
        [CATransaction commit];
    }
}
- (void)placeInControl:(UIControl *)v bounds:(CGRect)bounds amount:(CGRect)amount {
    CGFloat h=bounds.size.height;
    // Never reuse the native clipping view as our fill. Its internal
    // material/mask is still laid out vertically, even after a frame change.
    UIView *clip=subview(v,@"valueIndicatorClippingView");
    UIView *material=subview(v,@"backgroundFillView");
    [self suppressIndicator:clip];
    if (material && material!=clip && (!clip || ![material isDescendantOfView:clip]))
        [self suppressIndicator:material];

    // Preserve the real animated iOS glyph above the track. The new view
    // is always a direct child of the control, outside all stock masks.
    UIView *glyph=subview(v,@"activeGlyphView") ?: subview(v,@"glyphContainerView");
    UIView *anchor=glyph;
    while (anchor && anchor.superview!=v) anchor=anchor.superview;
    // A named indicator can be nil until the first layout. Avoid
    // suppressing unrelated children while that hierarchy is built.
    BOOL wrapper=!clip && ![v respondsToSelector:sel_registerName("valueIndicatorClippingView")];

    if (wrapper && !material) {
        // Older independent media wrappers may not expose their indicator.
        UIView *bg=subview(v,@"backgroundView");
        for (UIView *item in v.subviews) {
            if (item==bg || item==_surface || item==anchor || [bg isDescendantOfView:item] ||
                [item isKindOfClass:ControllCenterPlusSliderReadout.class] ||
                CCNamed(item,@"BackgroundView") || CCNamed(item,@"MaterialView")) continue;
            [self suppressIndicator:item];
        }
    }
    UIView *bg=subview(v,@"backgroundView");
    BOOL shared=anchor && (bg==anchor || [bg isDescendantOfView:anchor]);
    // Re-evaluate whenever iOS rebuilds the glyph hierarchy (theme, route,
    // grouping). setGlyphVisible:NO may temporarily remove the glyph.
    BOOL inClip=clip && [glyph isDescendantOfView:clip];
    BOOL inMaterial=material && [glyph isDescendantOfView:material];
    _glyphClipped=inClip || inMaterial;
    _needsSymbol=CCPNeedsForeground(wrapper,inClip,inMaterial,shared,!glyph,_needsSymbol);
    // A previously suppressed wrapper can become the new icon's container.
    if (glyph && !_glyphClipped) {
        for (UIView *node=glyph;node && node!=v;node=node.superview) {
            if ([_hidden containsObject:node]) {
                [_hidden removeObject:node];node.hidden=NO;
            }
        }
    }
    if (shared) {
        // The elastic host contains both the backdrop and the glyph.
        // A direct sibling above the backdrop needs its own foreground icon.
        anchor=nil;
    }
    if (anchor && !_needsSymbol) {
        NSArray *siblings=v.subviews;
        if (_surface.superview!=v ||
            [siblings indexOfObjectIdenticalTo:_surface]>[siblings indexOfObjectIdenticalTo:anchor])
            [v insertSubview:_surface belowSubview:anchor];
    } else if (_surface.superview!=v) [v addSubview:_surface];

    CGFloat radius=v.layer.cornerRadius;
    if (!CCFlag(CCActive(),@"ccbRadiusEnabled")) {
        if ([v respondsToSelector:sel_registerName("continuousSliderCornerRadius")]) {
            id n=CCField(v,@"continuousSliderCornerRadius");
            if ([n isKindOfClass:NSNumber.class] && [n doubleValue]>0) radius=[n doubleValue];
        }
        if (radius<=0) radius=bg.layer.cornerRadius ?: h*.26;
    }
    // A recycled control may have hidden its previous foreground fill.
    if (_surface.hidden) _surface.hidden=NO;
    [_surface showAmount:amount inBounds:bounds radius:CCSliderClamp(radius,0,h*.5)];
}
- (void)detach {
    if (_detaching) return;
    _detaching=YES;
    [self finish:YES];
    UIControl *v=_control;
    [_pan removeTarget:self action:@selector(didPan:)];
    _pan.delegate=nil;
    [v removeGestureRecognizer:_pan];
    for (UIPanGestureRecognizer *g in _paused) g.enabled=YES;
    [_paused removeAllObjects];
    for (UIView *item in _hidden.allObjects) item.hidden=NO;
    [_hidden removeAllObjects];
    [_surface removeFromSuperview];
    [v setNeedsLayout];
}
@end

BOOL CCConfigureWideTrack(UIView *slider,BOOL enabled,double level) {
    ControllCenterPlusWideTrack *track=trackFor(slider);
    if (!enabled) {
        if (track) {
            [track detach];
            objc_setAssociatedObject(slider,&trackKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return NO;
    }
    if (!track && [slider isKindOfClass:UIControl.class]) {
        track=[[ControllCenterPlusWideTrack alloc] initWithControl:(UIControl *)slider];
        if (!track) return NO;
        objc_setAssociatedObject(slider,&trackKey,track,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    [track pauseOtherPan];
    [track paint:level];
    return track!=nil;
}
