#import "ModuleGIFRuntime.h"
#import "ModuleGlow.h"
#import "SplitMotion.h"
#import "VideoBackdrop.h"
#import "ConnectionLifecycle.h"
#import <stdatomic.h>

// No additional bundles or copies of the radio controllers. The system owns
// the actions, menus, authorization and state. Split mode only owns the
// compact presentation. Leave the expanded presentation entirely to iOS.
@class CCPSplitSession;
static char pressKey,sessionKey,linkKey,expandedKey,probeKey,materialKey,artworkKey,replicaKey;
static atomic_bool unavailable,installed;
static NSUInteger optionSerial;
static BOOL overlayDismissed;
static __weak UIViewController *sheetOwner,*sheetContainer;
static CFTimeInterval sheetBegan;
static NSHashTable<UIViewController *> *owners;
static void (*didLayoutOriginal)(UIViewController *,SEL);

static BOOL CCPSplitNeedsTheme(NSDictionary *p) {
    return CCSafeName(p[CCTheme]) && (CCFlag(p,@"ccbMountlessEnabled") || CCFlag(p,@"ccbDIYIconEnabled"));
}

BOOL CCPUseSplit(NSDictionary *p) {
    return atomic_load_explicit(&installed,memory_order_acquire) && CCFlag(p,CCPSplitEnabled) &&
        !atomic_load_explicit(&unavailable,memory_order_relaxed);
}
void CCPPrepareSplit(NSDictionary *before,NSDictionary *after) {
    if (CCFlag(before,CCPSplitEnabled)==CCFlag(after,CCPSplitEnabled)) return;
    ++optionSerial;
    atomic_store_explicit(&unavailable,false,memory_order_relaxed);
}
static int kindOf(UIViewController *controller) {
    NSString *n=NSStringFromClass(controller.class);
    if (![n containsString:@"Connectivity"]) return -1;
    if ([n containsString:@"Airplane"]) return CCPPlane;
    if ([n containsString:@"Cellular"]) return CCPData;
    if ([n containsString:@"Bluetooth"]) return CCPBluetooth;
    if ([n containsString:@"Wifi"] || [n containsString:@"WiFi"]) return CCPWifi;
    if ([n containsString:@"AirDrop"]) return CCPDrop;
    if ([n containsString:@"Hotspot"]) return CCPHotspot;
    return -1;
}
static id readProperty(id item,NSString *key) {
    return [item respondsToSelector:NSSelectorFromString(key)]?CCField(item,key):nil;
}
static BOOL boolProperty(id item,NSString *name,BOOL fallback) {
    id n=readProperty(item,name);
    return [n isKindOfClass:NSNumber.class]?[n boolValue]:fallback;
}
static UIView *ancestor(UIView *root,Class cls) {
    if (!cls) return nil;
    for (UIView *v=root.superview;v;v=v.superview)
        if ([v isKindOfClass:cls]) return v;
    return nil;
}
@interface CCPCompactArtwork : NSObject
@property(nonatomic,strong) UIView *view;
@property(nonatomic,strong) UIView *expandedCopy;
@property(nonatomic,weak) UIControl *button;
@property(nonatomic,strong) NSDictionary *options;
@property(nonatomic,copy) NSString *detail;
@property(nonatomic) CGSize size;
@property(nonatomic) UIControlState state;
@property(nonatomic) BOOL active;
@end
@implementation CCPCompactArtwork
@end

typedef NSMutableDictionary<NSNumber *,CCPCompactArtwork *> CCPArtworkMap;

// One fixed slot per identity, never a live controller or touch target.
@interface CCPSplitReplicas : NSObject {
@public
    CCPConnectionTile *tiles[CCPCount];
    CCPExpandedFace *faces[CCPCount];
}
@end
@implementation CCPSplitReplicas
@end

@interface CCPSplitGate : NSObject
@property(nonatomic) BOOL expanding;
@property(nonatomic,strong) CCPSplitMotion *motion;
@property(nonatomic) BOOL settling;
@property(nonatomic) BOOL completed;
@property(nonatomic) CFTimeInterval began;
@property(nonatomic,weak) UIView *host;
@end
@implementation CCPSplitGate
@end
static BOOL reservedBySheet(UIViewController *owner) {
    if (!owner || sheetOwner!=owner || !sheetContainer) return NO;
    // willOpen may precede the flags. A second explicit confirmation
    // stays valid until a close, even on hosts lacking isExpanded.
    CCPSplitGate *gate=objc_getAssociatedObject(owner,&expandedKey);
    return (gate.expanding && gate.completed) || CACurrentMediaTime()-sheetBegan<.65 ||
        CCExpanded(sheetContainer) || boolProperty(sheetContainer,@"isTransitioning",NO);
}
static BOOL nativeCompactLayout(UIViewController *owner,BOOL reserved) {
    if (!CCPCompactAllowed(owner.viewIfLoaded.window!=nil, reserved,
                           CCExpanded(owner),boolProperty(owner,@"isTransitioning",NO))) return NO;
    UIView *content=ancestor(owner.viewIfLoaded,objc_lookUpClass("CCUIContentModuleContentContainerView"));
    if (CCExpanded(content) || boolProperty(content,@"isTransitioning",NO)) return NO;
    for(UIViewController *vc=owner.parentViewController;vc;vc=vc.parentViewController) {
        if (CCNamed(vc,@"CCUIContentModuleContainerViewController") &&
            (CCExpanded(vc) || boolProperty(vc,@"isTransitioning",NO))) return NO;
    }
    return YES;
}
static BOOL settledCompact(UIViewController *owner) {
    return nativeCompactLayout(owner,reservedBySheet(owner));
}
BOOL CCPConnectivityReturning(UIViewController *owner) {
    CCPSplitGate *gate=objc_getAssociatedObject(owner,&expandedKey);
    return gate && !gate.expanding && gate.host && !gate.motion.returning &&
        owner.viewIfLoaded.window && !overlayDismissed && !CCExpanded(gate.host) &&
        !CCExpanded(owner) && !(owner==sheetOwner && CCExpanded(sheetContainer));
}
BOOL CCPConnectivityCompact(UIViewController *owner) {
    return !objc_getAssociatedObject(owner,&expandedKey) && settledCompact(owner);
}
static NSArray *controllers(UIViewController *owner) {
    BOOL portrait=[CCField(owner,@"_isPortrait") ?: @YES boolValue];
    NSString *name=portrait?@"portraitButtonViewControllers":@"landscapeButtonViewControllers";
    NSArray *primary=CCField(owner,name);
    NSMutableArray *result=[NSMutableArray arrayWithCapacity:CCPCount];
    for (int i=0;i<CCPCount;i++) [result addObject:NSNull.null];
    int n=0;
    for (NSArray *list in @[([primary isKindOfClass:NSArray.class]?primary:@[]),owner.childViewControllers ?: @[]]) {
        for (UIViewController *vc in list) {
            if (![vc isKindOfClass:UIViewController.class]) continue;
            int k=kindOf(vc);
            if (k<0 || result[k]!=NSNull.null) continue;
            UIView *v=vc.viewIfLoaded;
            if (!v || v==owner.view || ![v isDescendantOfView:owner.view]) continue;
            result[k]=vc;
            if (++n==CCPCount) return result;
        }
    }
    return nil;
}
static UIControl *buttonFor(UIViewController *controller) {
    id button=readProperty(controller,@"button");
    if (![button isKindOfClass:UIControl.class]) {
        id container=readProperty(controller,@"buttonContainer") ?: controller.viewIfLoaded;
        button=readProperty(container,@"buttonView");
    }
    if ([button isKindOfClass:UIControl.class]) return button;
    __block UIControl *found=nil;
    CCVisit(controller.viewIfLoaded,4,^(UIView *v){
        if (!found && [v isKindOfClass:UIControl.class] && CCNamed(v,@"RoundButton")) found=(UIControl *)v;
    });
    return found;
}
static BOOL acceptsTap(UIViewController *vc) {
    NSMethodSignature *s=[vc methodSignatureForSelector:sel_registerName("buttonTapped:")];
    return s.numberOfArguments==3 && s.methodReturnType[0]=='v' && [s getArgumentTypeAtIndex:2][0]=='@';
}
static BOOL readyToTap(UIControl *button,UIViewController *vc) {
    return button && button.enabled && !boolProperty(vc,@"isInoperative",NO);
}
static NSString *connectionDetail(UIViewController *controller) {
    id text=readProperty(controller,@"subtitle");
    if (![text isKindOfClass:NSString.class] || ![text length])
        text=readProperty(readProperty(controller,@"buttonContainer"),@"subtitle");
    return [text isKindOfClass:NSString.class] && [text length]<=128?text:nil;
}
@interface CCPSplitSession : NSObject
@property(nonatomic,weak) UIViewController *owner;
@property(nonatomic,copy) NSArray *surfaces;
@property(nonatomic,copy) NSArray *links;
@property(nonatomic) CCPGrid priorGrid;
@property(nonatomic) CGFloat priorRadius;
@property(nonatomic) unsigned pendingCells;
@property(nonatomic) BOOL applying;
@property(nonatomic) BOOL detached;
@property(nonatomic) BOOL detachPending;
@property(nonatomic,strong) CADisplayLink *idleClock;
@property(nonatomic) CFTimeInterval idleStart;
@property(nonatomic) unsigned idleJobs;
- (void)prepareArtwork;
- (void)stopPreparing;
- (void)detach;
- (void)requestUpdate:(int)kind;
- (void)refreshStatus:(unsigned)cells;
- (void)layout:(NSDictionary *)options grid:(CCPGrid)grid platter:(UIView *)platter materials:(NSArray *)materials;
@end

@interface CCPSplitLink : NSObject
@property(nonatomic,weak) CCPSplitSession *session;
@property(nonatomic,weak) UIViewController *controller;
@property(nonatomic,weak) UIView *original;
@property(nonatomic,weak) UIControl *button;
@property(nonatomic,strong) CCPConnectionTile *tile;
@property(nonatomic,strong) CALayer *cover;
@property(nonatomic) BOOL wasHidden;
@property(nonatomic) BOOL wasClipped;
@property(nonatomic) BOOL wasAXHidden;
@property(nonatomic) CGFloat wasAlpha;
@property(nonatomic) CGRect originalBounds;
@property(nonatomic) CGRect appliedBounds;
@property(nonatomic) CGPoint originalCenter;
@property(nonatomic) CGPoint appliedCenter;
@property(nonatomic) CGAffineTransform appliedTransform;
@property(nonatomic) CGRect measuredDisc;
@property(nonatomic) BOOL checkDisc;
@property(nonatomic) BOOL lastWide;
@property(nonatomic) BOOL applied;
@property(nonatomic) BOOL native;
@property(nonatomic) BOOL hasAction;
@property(nonatomic,strong) NSDictionary *lastOptions;
@property(nonatomic,copy) NSString *lastDetail;
@property(nonatomic) BOOL lastActive;
@property(nonatomic) BOOL lastNative;
@property(nonatomic) CGFloat lastRadius;
- (void)restore;
- (void)releaseScale;
- (void)showNative:(BOOL)native frame:(CGRect)frame;
- (void)update:(NSDictionary *)p grid:(CCPGrid)grid radius:(CGFloat)radius;
- (void)tap;
@end

// Let UIKit handle touches directly on the real glyph, including menus and
// long presses. The extra space on a 2x1 tile forwards just one tap.
@interface CCPNativeTile : CCPConnectionTile
@property(nonatomic,weak) CCPSplitLink *link;
@end
@implementation CCPNativeTile
- (BOOL)pointInside:(CGPoint)p withEvent:(UIEvent *)event {
    if (![super pointInside:p withEvent:event]) return NO;
    // A drag from the label onto its own glyph stays on the same tile.
    if (self.tracking) return YES;
    CCPSplitLink *link=_link;
    UIControl *target=link.button;
    UIView *view=link.original;
    if (target.window && view.alpha>.01 && !view.hidden && view.userInteractionEnabled &&
        target.enabled && !target.hidden && target.userInteractionEnabled &&
        CGRectContainsPoint(self.iconFrame,p)) {
        CGPoint q=[self convertPoint:p toView:view];
        UIView *hit=[view hitTest:q withEvent:event];
        if (hit && (hit==target || [hit isDescendantOfView:target])) return NO;
    }
    return YES;
}
@end

// Press feedback affects presentation only. It never delays the native
// recognizer, changes the hit area or writes a transform to the live model.
static NSString *const pressAnimation=@"CCPCompactPress";
void CCPPressFeedback(CCPConnectionTile *tile,BOOL pressed) {
    if (![tile isKindOfClass:CCPNativeTile.class]) return;
    CCPSplitLink *link=((CCPNativeTile *)tile).link;
    if (!link.session || link.session.detached || !tile.window) return;
    if (pressed) [link.session stopPreparing];
    for (int i=0;i<(link.native?2:1);i++) {
        UIView *v=i?link.original:tile;
        if (!v || v.hidden || !v.superview) continue;
        if (!pressed) {
            [v.layer removeAnimationForKey:pressAnimation];
            continue;
        }
        CGPoint center=[tile.superview convertPoint:tile.center toView:v.superview];
        CGAffineTransform base=v.transform;
        CGAffineTransform end=CGAffineTransformScale(base,.925,.925);
        end.tx+=(center.x-v.center.x)*.075;
        end.ty+=(center.y-v.center.y)*.075;
        CAKeyframeAnimation *a=[CAKeyframeAnimation animationWithKeyPath:@"transform"];
        NSValue *rest=[NSValue valueWithCATransform3D:CATransform3DMakeAffineTransform(base)];
        NSValue *down=[NSValue valueWithCATransform3D:CATransform3DMakeAffineTransform(end)];
        CGAffineTransform mid=CGAffineTransformScale(base,.9691,.9691);
        mid.tx+=(center.x-v.center.x)*.0309;
        mid.ty+=(center.y-v.center.y)*.0309;
        NSValue *half=[NSValue valueWithCATransform3D:CATransform3DMakeAffineTransform(mid)];
        a.values=@[rest,half,down,down,rest];
        a.keyTimes=@[@0,@.30,@.60,@.78,@1];
        a.duration=.472;
        [v.layer addAnimation:a forKey:pressAnimation];
    }
}

// Measure the actual disc, not the bounding box used for a labeled button.
// Never sample presentationLayer: a tap animation must not resize the slot.
static CGRect measuredButton(UIControl *button,UIView *wrapper) {
    if (!button || !wrapper || ![button isDescendantOfView:wrapper]) return CGRectZero;
    // A theme can supply different round faces for the on and off states.
    // Take the live state's bounds first, never a transient highlight.
    BOOL selected=button.selected;
    UIView *face=button;
    for (int i=0;i<3;i++) {
        int index=(i+(selected?1:0))%3;
        NSString *key=index==0?@"normalStateBackgroundView":
                      index==1?@"selectedStateBackgroundView":@"alternateSelectedStateBackgroundView";
        UIView *candidate=readProperty(button,key);
        if (![candidate isKindOfClass:UIView.class] || CGRectIsEmpty(candidate.bounds) ||
            ![candidate isDescendantOfView:button]) continue;
        if (face==button) face=candidate;
        if (!candidate.hidden && candidate.alpha>.01) { face=candidate; break; }
    }
    CGRect b=face.bounds;
    CGPoint c=[face convertPoint:CGPointMake(CGRectGetMidX(b),CGRectGetMidY(b)) toView:wrapper];
    if (!isfinite(c.x+c.y+b.size.width+b.size.height) || CGRectIsEmpty(b) ||
        b.size.width>140 || b.size.height>140) return CGRectZero;
    return CGRectMake(c.x-b.size.width/2,c.y-b.size.height/2,b.size.width,b.size.height);
}
@implementation CCPSplitLink
- (void)releaseScale {
    UIView *v=_original;
    if (v && _applied && !CGAffineTransformIsIdentity(_appliedTransform) &&
        CGAffineTransformEqualToTransform(v.transform,_appliedTransform)) {
        v.transform=CGAffineTransformIdentity;
        _appliedTransform=CGAffineTransformIdentity;
    }
}
- (void)restore {
    UIView *v=_original;
    [v.layer removeAnimationForKey:pressAnimation];
    if (v && _applied) {
        [self releaseScale];
        if (_cover && v.layer.mask==_cover) v.layer.mask=nil;
        v.accessibilityElementsHidden=_wasAXHidden;
        v.clipsToBounds=_wasClipped;
        v.hidden=_wasHidden; v.alpha=_wasAlpha;
        if (CGAffineTransformIsIdentity(v.transform)) {
            if (CGRectEqualToRect(v.bounds,_appliedBounds)) v.bounds=_originalBounds;
            if (CGPointEqualToPoint(v.center,_appliedCenter)) v.center=_originalCenter;
        }
    }
    if (objc_getAssociatedObject(_button,&linkKey)==self)
        objc_setAssociatedObject(_button,&linkKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (objc_getAssociatedObject(_controller,&linkKey)==self)
        objc_setAssociatedObject(_controller,&linkKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    CCPGIFClear(_tile);
    [_tile removeFromSuperview];
    _applied=NO;
}
- (void)suppress {
    UIView *v=_original;
    if (!_applied) {
        _wasHidden=v.hidden; _wasAlpha=v.alpha; _wasClipped=v.clipsToBounds;
        _wasAXHidden=v.accessibilityElementsHidden;
        _appliedBounds=_originalBounds=v.bounds;
        _appliedCenter=_originalCenter=v.center;
        _appliedTransform=CGAffineTransformIdentity;
        _applied=YES;
    }
    [self releaseScale];
    if (!v.hidden) v.hidden=YES;
    if (!v.accessibilityElementsHidden) v.accessibilityElementsHidden=YES;
    if (!_tile.hidden) { CCPGIFClear(_tile);_tile.hidden=YES; }
    _checkDisc=NO;
    self.lastOptions=nil;
}
- (void)showNative:(BOOL)native frame:(CGRect)frame {
    UIView *v=_original;
    if (!_applied) {
        _wasHidden=v.hidden; _wasAlpha=v.alpha; _wasClipped=v.clipsToBounds;
        _wasAXHidden=v.accessibilityElementsHidden;
    }
    if (!_applied || !CGRectEqualToRect(v.bounds,_appliedBounds)) _originalBounds=v.bounds;
    if (!_applied || !CGPointEqualToPoint(v.center,_appliedCenter)) _originalCenter=v.center;
    // Keep UIKit's round control at its intrinsic size. Scaling the enclosing
    // view fits the visible disc and its real hit target into the same slot.
    CGRect disc=measuredButton(_button,v);
    CGFloat side=MAX(frame.size.width,MAX(disc.size.width,disc.size.height));
    if (CGRectIsEmpty(disc)) side=MAX(side,MIN(80,MIN(_originalBounds.size.width,_originalBounds.size.height)));
    CGRect box=v.bounds;
    box.size=CGSizeMake(side,side);
    if (!CGRectEqualToRect(v.bounds,box)) v.bounds=box;
    if (v.hidden) v.hidden=NO;
    if (!v.accessibilityElementsHidden) v.accessibilityElementsHidden=YES;
    if (v!=_button && v.clipsToBounds) v.clipsToBounds=NO;
    if (!_applied || v.layer.needsLayout || CGRectIsEmpty(disc)) {
        [v layoutIfNeeded];
        disc=measuredButton(_button,v);
    }
    _measuredDisc=disc; _checkDisc=NO;
    BOOL measured=!CGRectIsEmpty(disc);
    if (!measured) disc=v.bounds;
    CCPIconPlacement placement=CCPFitIcon(
        (CCRect){frame.origin.x,frame.origin.y,frame.size.width,frame.size.height},
        (CCRect){disc.origin.x,disc.origin.y,disc.size.width,disc.size.height},
        CGRectGetMidX(v.bounds),CGRectGetMidY(v.bounds),measured && _lastWide);
    CGPoint center=CGPointMake(placement.cx,placement.cy);
    CGAffineTransform transform=CGAffineTransformMakeScale(placement.scale,placement.scale);
    if (!CGPointEqualToPoint(v.center,center)) v.center=center;
    if (!CGAffineTransformEqualToTransform(v.transform,transform)) v.transform=transform;
    _appliedBounds=v.bounds; _appliedCenter=v.center; _appliedTransform=transform;
    // Never replace a system or third-party mask. A clear render mask leaves
    // the real touch target in place without drawing a second icon.
    if (native) {
        if (_cover && v.layer.mask==_cover) v.layer.mask=nil;
    } else if (!v.layer.mask || v.layer.mask==_cover) {
        if (!_cover) _cover=[CALayer layer];
        _cover.frame=v.bounds;
        if (v.layer.mask!=_cover) v.layer.mask=_cover;
    }
    CGFloat alpha=native || (_cover && v.layer.mask==_cover)?1:0;
    if (v.alpha!=alpha) v.alpha=alpha;
    if (!_applied) {
        // Newly acquired compact wrappers may still carry the system's
        // hide-last-two animation. Leave all theme and glyph layers alone.
        for (NSString *key in @[@"opacity",@"position",@"bounds",@"bounds.size"])
            if ([v.layer animationForKey:key]) [v.layer removeAnimationForKey:key];
    }
    _native=native; _applied=YES;
}
- (void)update:(NSDictionary *)p grid:(CCPGrid)grid radius:(CGFloat)radius {
    UIViewController *vc=_controller;
    UIControl *button=_button;
    if (!vc || !button) return;
    BOOL active=boolProperty(vc,@"isEnabled",button.selected);
    CCPGIFObserve(_tile.kind,active);
    NSString *detail=connectionDetail(vc);
    BOOL enabled=readyToTap(button,vc);
    if (_tile.enabled!=enabled) {
        _tile.enabled=enabled; _tile.alpha=enabled?1:.52;
    }
    BOOL wide=grid.cell[_tile.kind].w==2;
    if (_lastOptions==p && _lastWide==wide && _lastActive==active && _lastNative==_native && _lastRadius==radius &&
        (_lastDetail==detail || [_lastDetail isEqual:detail])) return;
    _lastOptions=p;_lastActive=active;_lastNative=_native;_lastRadius=radius;
    _lastWide=wide; self.lastDetail=detail;
    [_tile applyOptions:p wide:wide active:active
                 detail:detail nativeIcon:_native radius:radius];
    CCVConnectionChanged();
}
- (void)tap {
    UIViewController *vc=_controller;
    UIControl *button=_button;
    CCPSplitSession *session=_session;
    if (_tile.hidden || !vc || !button || !session || session.detached || !CCPUseSplit(CCActive()) || !CCPConnectivityCompact(session.owner) ||
        !readyToTap(button,vc)) return;
    UIControlEvents events=button.allControlEvents;
    if (events & UIControlEventTouchUpInside) [button sendActionsForControlEvents:UIControlEventTouchUpInside];
    else if (events & UIControlEventPrimaryActionTriggered) [button sendActionsForControlEvents:UIControlEventPrimaryActionTriggered];
    else if (_hasAction) ((void(*)(id,SEL,id))objc_msgSend)(vc,sel_registerName("buttonTapped:"),button);
    [session requestUpdate:-1];
    __weak CCPSplitSession *weakSession=session;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,330*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
        [weakSession requestUpdate:-1];
        // Resume only on the existing settled tap callback. The idle tick
        // will check the refreshed state before copying anything.
        if (CCPSplitNeedsTheme(CCActive())) [weakSession prepareArtwork];
    });
}
@end

// Note the identity of Focus through existing styling callbacks. Its own
// size, button hierarchy and presentation are never changed by this code.
static __weak UIView *focusModule;
static UIView *moduleFor(UIView *v) {
    Class cls=objc_lookUpClass("CCUIContentModuleContainerView");
    return cls && [v isKindOfClass:cls]?v:ancestor(v,cls);
}
void CCPSplitNoteFocus(UIView *v) {
    if (!v || !NSThread.isMainThread || !CCPUseSplit(CCActive())) return;
    UIView *module=moduleFor(v);
    if (!module || module==focusModule || !module.window || CCExpanded(module)) return;
    focusModule=module; // identity only, never retain a foreign module
    // Focus can arrive after Connectivity during the first presentation.
    // Defer measurement until the next normal layout pass.
    for (UIViewController *owner in owners.allObjects) {
        UIView *root=owner.viewIfLoaded;
        if (root.window==module.window && moduleFor(root).superview==module.superview)
            [root setNeedsLayout];
    }
}
static CCPReference nativeReference(UIView *platter,CCPGrid grid,CGSize size,
                                    CGFloat scale,CGFloat *radius) {
    UIView *module=moduleFor(platter);
    CCPReference best={0};
    if (!module.superview) return best;
    UIView *focus=focusModule;
    Class base=objc_lookUpClass("CCUIContentModuleContainerView");
    for (UIView *view in module.superview.subviews) {
        if (view==module || view.hidden || view.window!=module.window ||
            ![view isKindOfClass:base] || CCExpanded(view)) continue;
        CGSize ref=view.bounds.size;
        best=CCPConsiderReference(best,grid,size.width,size.height,ref.width,ref.height,view==focus,scale);
        if (best.priority==3) {
            CGFloat corner=CCPSplitSystemRadius(view);
            if (corner>0 && corner<=ref.height/2) *radius=corner;
            break;
        }
    }
    return best;
}
static CGRect compactFrame(CCRect b) {
    return CGRectMake(b.x,b.y,b.width,b.height);
}
// Prefer a stencil on the material sibling so content can animate freely.
@interface CCPSplitSurface : NSObject
@property(nonatomic,weak) UIView *view;
@property(nonatomic,weak) CCPSplitSession *session;
@property(nonatomic,strong) CALayer *stencil;
@property(nonatomic) CGRect lastBounds;
@property(nonatomic) CCPCompactLayout layout;
@property(nonatomic) CGFloat radius;
- (void)apply:(const CCPCompactLayout *)layout radius:(CGFloat)radius;
- (void)refresh;
- (void)remove;
@end
@implementation CCPSplitSurface
- (void)refresh {
    CCPSplitSession *s=_session;
    if (!s || s.detached || !s.owner) { [self remove]; return; }
    if (s.applying) return;
    // If iOS resized the background before the owner (rotation or row
    // change), an old 4x2 mask would visibly cut off the third row.
    UIView *v=_view;
    CGSize size=v.bounds.size;
    if (!CCPCompatibleSurface(_layout.width,_layout.height,size.width,size.height,_layout.scale)) {
        if (_stencil && v.layer.mask==_stencil) {
            v.layer.mask=nil;
            [s.owner.viewIfLoaded setNeedsLayout];
        }
        return;
    }
    [self apply:&_layout radius:_radius];
}
- (void)apply:(const CCPCompactLayout *)layout radius:(CGFloat)radius {
    UIView *view=_view;
    CGRect bounds=view.bounds;
    if (!view || CGRectIsEmpty(bounds) || (view.layer.mask && view.layer.mask!=_stencil)) return;
    CGFloat scale=layout->scale;
    if (!CCPCompatibleSurface(layout->width,layout->height,bounds.size.width,bounds.size.height,scale)) return;
    if (_stencil && _radius==radius && CGRectEqualToRect(_lastBounds,bounds) &&
        (layout==&_layout || !memcmp(layout,&_layout,sizeof(_layout))) && view.layer.mask==_stencil) return;
    if (!_stencil) {
        _stencil=[CALayer layer];
        for (int k=0;k<CCPCount;k++) {
            CALayer *cell=[CALayer layer];
            cell.backgroundColor=UIColor.blackColor.CGColor;
            cell.cornerCurve=kCACornerCurveContinuous;
            [_stencil addSublayer:cell];
        }
    }
    _stencil.contentsScale=scale;
    _stencil.frame=bounds;
    for (int k=0;k<CCPCount;k++) {
        CALayer *cell=_stencil.sublayers[k];
        CGRect r=compactFrame(layout->boxes[k]);
        cell.contentsScale=scale;
        cell.hidden=CGRectIsEmpty(r);
        cell.frame=r;
        cell.cornerRadius=MIN(radius,MIN(r.size.width,r.size.height)/2);
    }
    if (layout!=&_layout) _layout=*layout;
    _lastBounds=bounds; _radius=radius;
    if (view.layer.mask!=_stencil) view.layer.mask=_stencil;
}
- (void)remove {
    UIView *v=_view;
    if (_stencil && v.layer.mask==_stencil) v.layer.mask=nil;
    if (objc_getAssociatedObject(v,&materialKey)==self)
        objc_setAssociatedObject(v,&materialKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
@end
void CCPSplitMaterialLayout(UIView *v) {
    CCPSplitSurface *surface=objc_getAssociatedObject(v,&materialKey);
    if (!surface || !NSThread.isMainThread) return;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    [surface refresh];
    [CATransaction commit];
}
static BOOL compatible(UIView *v,UIView *root) {
    CGSize a=v.bounds.size,b=root.bounds.size;
    return CCPCompatibleSurface(a.width,a.height,b.width,b.height,
                                root.window.screen.scale ?: UIScreen.mainScreen.scale);
}
static BOOL canStencil(UIView *v,CCPSplitSession *s) {
    CCPSplitSurface *ours=objc_getAssociatedObject(v,&materialKey);
    if (ours && !ours.session) { [ours remove]; ours=nil; }
    if (ours && ![s.surfaces containsObject:ours]) return NO;
    return !v.layer.mask || (ours && v.layer.mask==ours.stencil);
}
static UIView *platterFor(UIView *root) {
    UIView *inner=nil;
    for (UIView *v=root.superview;v;v=v.superview) {
        if (CCNamed(v,@"CCUIContentModuleContainerView")) return compatible(v,root)?v:inner;
        if (!inner && CCNamed(v,@"CCUIContentModuleContentContainerView") && compatible(v,root)) inner=v;
    }
    return inner;
}
static NSArray *materialsFor(UIView *root,UIView *platter,CCPSplitSession *session) {
    NSMutableArray *result=[NSMutableArray arrayWithCapacity:2];
    UIView *fallback=nil;
    for (UIView *branch=root;branch && branch!=platter;branch=branch.superview) {
        UIView *host=branch.superview;
        if (!host) break;
        if (!fallback && compatible(host,root) && canStencil(host,session) &&
            (host==platter || CCNamed(host,@"CCUIContentModuleContentContainerView"))) fallback=host;
        for (UIView *v in host.subviews) {
            if (v==branch || !compatible(v,root)) continue;
            if (!(CCNamed(v,@"MaterialView") || CCNamed(v,@"BackgroundView") ||
                  [v isKindOfClass:UIVisualEffectView.class])) continue;
            if (!canStencil(v,session)) continue;
            [result addObject:v];
        }
    }
    // Some iOS hierarchies paint directly in the content container. Prefer
    // that nearest matching host over an independently animated ancestor.
    if (!result.count && fallback) [result addObject:fallback];
    return result;
}
static void clearSession(UIViewController *vc);
static unsigned missingArtwork(CCPSplitSession *session);
static void prepareIdleArtwork(CCPSplitSession *session,int job);
@implementation CCPSplitSession
- (void)stopPreparing {
    [_idleClock invalidate];
    _idleClock=nil; _idleJobs=0;
}
- (void)prepareArtwork {
    UIView *root=_owner.viewIfLoaded;
    if (overlayDismissed || _idleClock || _detached || !root.window || root.window.hidden || !CCPConnectivityCompact(_owner) ||
        _links.count!=CCPCount || UIAccessibilityIsReduceMotionEnabled()) return;
    if (NSProcessInfo.processInfo.thermalState>=NSProcessInfoThermalStateSerious) return;
    _idleJobs=missingArtwork(self);
    if (!_idleJobs) return;
    _idleStart=CACurrentMediaTime();
    _idleClock=[CADisplayLink displayLinkWithTarget:self selector:@selector(prepareFrame:)];
    _idleClock.preferredFramesPerSecond=30;
    [_idleClock addToRunLoop:NSRunLoop.mainRunLoop forMode:NSDefaultRunLoopMode];
}
- (void)prepareFrame:(CADisplayLink *)clock {
    if (clock!=_idleClock) return;
    if (!_idleJobs) { [self stopPreparing]; return; }
    int job=__builtin_ctz(_idleJobs);
    UIViewController *owner=_owner;
    UIWindow *window=owner.viewIfLoaded.window;
    CFTimeInterval now=CACurrentMediaTime();
    CCPPressTracker *tracker=objc_getAssociatedObject(owner,&pressKey);
    BOOL touching=CCPFreshPress(tracker.pressedAt,tracker.endedAt,now);
    BOOL visible=window && !window.hidden && !_detached && !_applying &&
        objc_getAssociatedObject(owner,&sessionKey)==self && !objc_getAssociatedObject(owner,&expandedKey);
    CCPIdleAction action=CCPIdleStep(job,now-_idleStart,clock.targetTimestamp-now,
                                     visible,window.screen.isCaptured,touching);
    if (action==CCPStopIdle) { [self stopPreparing]; return; }
    if (action!=CCPCopyIdle) return;
    _idleJobs&=~(1u<<job);
    prepareIdleArtwork(self,job);
    if (!_idleJobs) [self stopPreparing];
}
- (void)detach {
    if (_detached) return;
    _detached=YES;
    CCPPressTracker *tracker=objc_getAssociatedObject(_owner,&pressKey);
    tracker.observingCompact=NO;
    _pendingCells=0;
    [self stopPreparing];
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    [UIView performWithoutAnimation:^{
        for (CCPSplitSurface *surface in self.surfaces) [surface remove];
        for (CCPSplitLink *link in self.links) [link restore];
    }];
    _surfaces=nil; _links=nil;
    CCPGlowLayout();
    [CATransaction commit];
}
- (void)requestUpdate:(int)kind {
    if (_detached || _applying) return;
    // A title change or layout belongs to one tile. A tap or radio state
    // change can affect several radios, e.g. when turning on airplane mode.
    unsigned pending=_pendingCells;
    _pendingCells=CCPQueueCell(pending,kind);
    if (pending) return;
    __weak typeof(self) weakSelf=self;
    dispatch_async(dispatch_get_main_queue(),^{
        CCPSplitSession *s=weakSelf;
        unsigned cells=s.pendingCells;
        s.pendingCells=0;
        [s refreshStatus:cells];
    });
}
- (void)refreshStatus:(unsigned)cells {
    NSDictionary *p=CCActive();
    if (!_links || _detached || _applying || !CCPUseSplit(p) || !CCPConnectivityCompact(_owner)) return;
    _applying=YES;
    @try {
        BOOL needsFit=NO;
        for (CCPSplitLink *link in _links) {
            if (!(cells & (1u<<link.tile.kind))) continue;
            if (!_priorGrid.cell[link.tile.kind].w) { [link suppress]; continue; }
            [link update:p grid:_priorGrid radius:_priorRadius];
            if (!link.checkDisc) continue;
            link.checkDisc=NO;
            if (needsFit || !link.lastWide || !link.applied) continue;
            // Some themes provide their round face after the parent's
            // layout. Only remeasure a changed button, outside its callback.
            CGRect current=measuredButton(link.button,link.original);
            CGRect old=link.measuredDisc;
            CGFloat epsilon=.5/MAX(1,link.tile.window.screen.scale);
            if (!CGRectIsEmpty(current) && (fabs(old.origin.x-current.origin.x)>epsilon ||
                fabs(old.origin.y-current.origin.y)>epsilon || fabs(old.size.width-current.size.width)>epsilon ||
                fabs(old.size.height-current.size.height)>epsilon)) needsFit=YES;
        }
        if (needsFit) [_owner.viewIfLoaded setNeedsLayout];
    } @finally {
        _applying=NO;
        if (_detachPending) clearSession(_owner);
    }
}
- (void)layout:(NSDictionary *)p grid:(CCPGrid)grid platter:(UIView *)platter materials:(NSArray *)materials {
    if (_applying || _detached) return;
    _applying=YES;
    UIView *root=_owner.viewIfLoaded;
    CGSize size=root.bounds.size;
    CGFloat scale=root.window.screen.scale ?: UIScreen.mainScreen.scale;
    CGFloat system=CCPSplitSystemRadius(platter);
    CCPReference reference=nativeReference(platter,grid,size,scale,&system);
    CCPCompactLayout layout=CCPResolveLayout(grid,size.width,size.height,reference,scale);
    CGFloat radius=CCPRadius(p,system>0?system:19);
    BOOL theme=CCPSplitNeedsTheme(p);
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    @try {
        for (CCPSplitSurface *surface in _surfaces)
            if (!surface.view || ![materials containsObject:surface.view]) [surface remove];
        NSMutableArray *next=[NSMutableArray arrayWithCapacity:materials.count];
        BOOL visibleMaterial=NO;
        for (UIView *view in materials) {
            CCPSplitSurface *surface=objc_getAssociatedObject(view,&materialKey);
            if (!surface) {
                surface=[CCPSplitSurface new]; surface.view=view; surface.session=self;
                objc_setAssociatedObject(view,&materialKey,surface,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
            [surface apply:&layout radius:radius];
            if (!view.hidden && view.alpha>.01 && surface.stencil && view.layer.mask==surface.stencil &&
                ![root isDescendantOfView:view]) visibleMaterial=YES;
            [next addObject:surface];
        }
        if (![_surfaces isEqualToArray:next]) _surfaces=[next copy];
        _priorGrid=grid; _priorRadius=radius;
        // A stock material supplies its own tint, including contrast changes.
        // An extra dark tile on top used to double the apparent edge.
        UIColor *fallback=(theme || CCFlag(p,@"ccbHideModuleBackground"))?UIColor.clearColor:[UIColor colorWithWhite:.02 alpha:.36];
        BOOL videoGeometryChanged=NO;
        for (CCPSplitLink *link in _links) {
            if (_detachPending) break;
            CCPConnectionTile *tile=link.tile;
            int k=tile.kind;
            if (!grid.cell[k].w) {
                videoGeometryChanged|=!tile.hidden;
                [link suppress]; continue;
            }
            videoGeometryChanged|=tile.hidden || tile.superview!=root;
            if (tile.hidden) tile.hidden=NO;
            CGRect frame=compactFrame(layout.boxes[k]);
            frame=CGRectOffset(frame,root.bounds.origin.x,root.bounds.origin.y);
            if (tile.superview!=root) [root addSubview:tile];
            if (!CGRectEqualToRect(tile.frame,frame)) {
                tile.frame=frame;
                videoGeometryChanged=YES;
            }
            BOOL nativeIcon=theme && !CCPGIFReady(k);
            link.native=nativeIcon;
            [link update:p grid:grid radius:radius];
            CGRect icon=CGRectOffset(tile.iconFrame,frame.origin.x,frame.origin.y);
            UIView *parent=link.original.superview;
            if (parent!=root) icon=[root convertRect:icon toView:parent];
            [link showNative:nativeIcon frame:icon];
            CCPGIFSplit(tile,tile.compactSymbol,k,tile.iconFrame);
            UIColor *tint=(visibleMaterial && grid.cell[k].w==2)?UIColor.clearColor:fallback;
            if (![tile.backgroundColor isEqual:tint]) tile.backgroundColor=tint;
        }
        if (videoGeometryChanged) CCVConnectionChanged();
        CCPGlowLayout();
    } @finally {
        _applying=NO;
        if (_detachPending) clearSession(_owner);
        [CATransaction commit];
    }
}
@end


static void clearSession(UIViewController *vc) {
    CCPSplitSession *s=objc_getAssociatedObject(vc,&sessionKey);
    if (!s || s.detached) return;
    // layoutIfNeeded can call back into a native expansion. In that case
    // the active pass must restore all six wrappers before it commits.
    if (s.applying) { s.detachPending=YES; return; }
    [s detach];
    if (objc_getAssociatedObject(vc,&sessionKey)==s)
        objc_setAssociatedObject(vc,&sessionKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
static void updateOwner(UIViewController *vc) {
    if (!NSThread.isMainThread) return;
    CCPSplitSession *s=objc_getAssociatedObject(vc,&sessionKey);
    if (s.applying || s.detached) return;
    NSDictionary *p=CCActive();
    if (!CCPUseSplit(p) || !CCPConnectivityCompact(vc)) { if (s) clearSession(vc);return; }
    UIView *root=vc.viewIfLoaded;
    if (CGRectIsEmpty(root.bounds)) return;
    CCPGrid grid=CCPGridForOptions(p);
    // Do not draw into an old 2 by 2 footprint when a different layout
    // provider has not applied the new grid or is overriding it.
    if (root.bounds.size.width<44*grid.columns || root.bounds.size.height<42*grid.rows) {
        clearSession(vc);return;
    }
    NSArray *items=controllers(vc);
    UIView *platter=platterFor(root);
    if (!items || !platter) { clearSession(vc); return; }
    for (int k=0;k<CCPCount;k++) {
        UIViewController *controller=items[k];
        CCPSplitLink *link=s.links[k];
        CGAffineTransform t=controller.viewIfLoaded.transform;
        if (!CGAffineTransformIsIdentity(t) && !(link.applied && link.original==controller.viewIfLoaded &&
            CGAffineTransformEqualToTransform(t,link.appliedTransform))) { clearSession(vc); return; }
        if (s && (link.controller!=controller || link.original!=controller.viewIfLoaded ||
                  link.button!=buttonFor(controller))) {
            clearSession(vc); s=nil;
        }
    }
    BOOL newSession=!s;
    if (!s) {
        NSMutableArray *links=[NSMutableArray arrayWithCapacity:CCPCount];
        s=[CCPSplitSession new];s.owner=vc;
        CCPPressTracker *press=objc_getAssociatedObject(vc,&pressKey);
        if (!press || press.view!=root) {
            if (press.view) [press.view removeGestureRecognizer:press];
            press=[CCPPressTracker new];
            [root addGestureRecognizer:press];
            objc_setAssociatedObject(vc,&pressKey,press,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        for(int k=0;k<CCPCount;k++) {
            UIViewController *controller=items[k];
            UIControl *b=buttonFor(controller);
            BOOL direct=acceptsTap(controller);
            if (!b || (!direct && !(b.allControlEvents & (UIControlEventTouchUpInside|UIControlEventPrimaryActionTriggered)))) return;
            CCPSplitLink *link=[CCPSplitLink new];
            link.session=s; link.button=b; link.controller=controller;link.hasAction=direct;
            link.original=controller.viewIfLoaded;
            CCPNativeTile *tile=[[CCPNativeTile alloc] initWithKind:k];tile.link=link;
            link.tile=tile;
            [tile addTarget:link action:@selector(tap) forControlEvents:UIControlEventTouchUpInside];
            [links addObject:link];
        }
        s.links=links;
        objc_setAssociatedObject(vc,&sessionKey,s,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        for (CCPSplitLink *link in links) {
            if (CCPGIFReady(link.tile.kind)) CCPGIFClearUnder(link.original);
            objc_setAssociatedObject(link.button,&linkKey,link,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(link.controller,&linkKey,link,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }
    NSArray *materials=materialsFor(root,platter,s);
    if (!materials.count) { clearSession(vc); return; }
    [UIView performWithoutAnimation:^{
        [s layout:p grid:grid platter:platter materials:materials];
    }];
    if (newSession && !s.detached) {
        CCPPressTracker *tracker=objc_getAssociatedObject(vc,&pressKey);
        tracker.observingCompact=YES;
        [s prepareArtwork];
    }
}
void CCPSplitBeforeLayout(UIViewController *vc) {
    CCPSplitSession *s=objc_getAssociatedObject(vc,&sessionKey);
    if (!s || s.detached) return;
    if (!CCPUseSplit(CCActive()) || !CCPConnectivityCompact(vc)) { clearSession(vc); return; }
    if (s.applying) return;
    // UIKit may set frame during its own layout. It needs an identity transform.
    [UIView performWithoutAnimation:^{
        for (CCPSplitLink *link in s.links) [link releaseScale];
    }];
}
// Do not leave a 4-column empty shell on a system with different private
// controllers. Retry once after the presentation settles. Toggling split or
// the master switch permits a fresh probe.
static void checkBinding(UIViewController *vc) {
    if (!CCPUseSplit(CCActive()) || objc_getAssociatedObject(vc,&sessionKey) ||
        objc_getAssociatedObject(vc,&probeKey) || !CCPConnectivityCompact(vc) || CGRectIsEmpty(vc.viewIfLoaded.bounds)) return;
    objc_setAssociatedObject(vc,&probeKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIViewController *weakOwner=vc;
    NSUInteger serial=optionSerial;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,550*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
        UIViewController *owner=weakOwner;
        if (!owner) return;
        objc_setAssociatedObject(owner,&probeKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (serial!=optionSerial || !CCPUseSplit(CCActive()) || !CCPConnectivityCompact(owner) ||
            objc_getAssociatedObject(owner,&sessionKey) || CGRectIsEmpty(owner.viewIfLoaded.bounds)) return;
        updateOwner(owner);
        if (objc_getAssociatedObject(owner,&sessionKey)) return;
        for(UIViewController *other in owners.allObjects) if (objc_getAssociatedObject(other,&sessionKey)) return;
        atomic_store_explicit(&unavailable,true,memory_order_relaxed);
        CCRebuildLayout();
        [owner.viewIfLoaded setNeedsLayout];
    });
}
// The system can reorder the expanded row (notably Bluetooth / Wi-Fi).
// Follow the controller identity and its actual disc, even after a re-layout.
static void measureDestination(UIViewController *vc,CCPSplitGate *gate) {
    CCPSplitMotion *motion=gate.motion;
    UIView *root=vc.viewIfLoaded;
    UIWindow *window=root.window;
    if (!motion || !window || gate.host.window!=window) return;
    // Freeze one complete geometry. UIKit may have already hidden the
    // last two buttons when the collapse callback arrives.
    if (!gate.expanding || !motion.acceptsMeasurement) return;
    NSArray *items=controllers(vc);
    if (items.count!=CCPCount) return;
    CGRect panel=[gate.host convertRect:gate.host.bounds toView:window];
    if (!CGRectContainsRect(CGRectInset(window.bounds,-3,-3),panel)) return;
    CCPExpandedLayout layout={.panel=CCPWindowRect(panel)};
    for (int i=0;i<CCPCount;i++) {
        UIViewController *controller=items[i];
        UIView *wrapper=controller.viewIfLoaded;
        if (!wrapper || wrapper.hidden || wrapper.window!=window || wrapper.alpha<.01) return;
        CGRect disc=measuredButton(buttonFor(controller),wrapper);
        if (CGRectIsEmpty(disc)) return;
        CGRect slot=[wrapper convertRect:disc toView:window];
        if (CGRectIsEmpty(slot)) return;
        layout.slot[i]=CCPWindowRect(slot);
    }
    [motion measureExpandedLayout:layout controllers:items];
}

void CCPSplitCommitTransition(UIView *host,BOOL expanded) {
    if (!host || !NSThread.isMainThread || !CCPUseSplit(CCActive())) return;
    for (UIViewController *vc in owners.allObjects) {
        CCPSplitGate *gate=objc_getAssociatedObject(vc,&expandedKey);
        if (gate.host!=host || gate.expanding!=expanded || !gate.motion) continue;
        if (expanded) measureDestination(vc,gate);
        [gate.motion commitMotion];
    }
}
// A backdrop-only disc can disappear from an individual snapshot. Keep
// the actual theme artwork and put the neutral backing under it. Saturated
// active backgrounds already travel with the snapshot.
static UIView *copyButton(UIControl *button,BOOL active,NSDictionary *options) {
    UIView *shot=[button snapshotViewAfterScreenUpdates:NO];
    if (!shot || CGRectIsEmpty(shot.bounds)) return nil;
    if (active || CCFlag(options,@"ccbConnectivityHideMaskEnabled")) return shot;
    UIView *disc=[[UIView alloc] initWithFrame:(CGRect){CGPointZero,shot.bounds.size}];
    disc.backgroundColor=[UIColor colorWithWhite:1 alpha:.14];
    disc.layer.cornerRadius=disc.bounds.size.width*.5;
    shot.center=CGPointMake(CGRectGetMidX(disc.bounds),CGRectGetMidY(disc.bounds));
    [disc addSubview:shot];
    return disc;
}
// Bound the cache to the current presentation and fixed button slots.
// Compact and expanded poses share a pair when dimensions and state match.
// A different expanded size has a separate slot and cannot evict the compact pair.
static CCPArtworkMap *artworkFor(UIViewController *owner) {
    CCPArtworkMap *map=objc_getAssociatedObject(owner,&artworkKey);
    if (map) return map;
    map=[NSMutableDictionary dictionaryWithCapacity:CCPCount];
    objc_setAssociatedObject(owner,&artworkKey,map,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return map;
}
static CCPCompactArtwork *captureCompact(UIControl *button,BOOL active,
                                         NSString *detail,NSDictionary *options) {
    UIView *view=copyButton(button,active,options);
    if (!view) return nil;
    CCPCompactArtwork *a=[CCPCompactArtwork new];
    a.view=view;
    a.button=button;
    a.state=button.state;
    a.active=active;
    a.detail=detail;
    a.options=options;
    a.size=button.bounds.size;
    return a;
}
static BOOL canReuse(CCPCompactArtwork *art,UIControl *button,BOOL active,
                     NSString *detail,NSDictionary *options) {
    return button && art && art.button==button && art.options==options &&
        art.active==active && art.state==button.state && !button.highlighted && !button.tracking &&
        CGSizeEqualToSize(art.size,button.bounds.size) &&
        (art.detail==detail || [art.detail isEqualToString:detail]) &&
        !art.view.superview && !art.expandedCopy.superview;
}
// A close can also reuse the expanded-only images on a stock layout.
// Never attach a cached view twice or retain a highlighted control state.
static CCPCompactArtwork *peerArtwork(CCPArtworkMap *peers,int i,BOOL expanded,
    UIControl *button,BOOL active,NSString *detail,NSDictionary *options) {
    NSNumber *key=@(i);
    CCPCompactArtwork *art=peers[key];
    if (canReuse(art,button,active,detail,options)) return art;
    if (expanded) {
        key=@(i+CCPCount);
        art=peers[key];
        if (canReuse(art,button,active,detail,options)) return art;
    }
    art=captureCompact(button,active,detail,options);
    if (art && !button.highlighted && !button.tracking) peers[key]=art;
    return art;
}
static BOOL visibleFace(UIControl *button,UIViewController *controller) {
    return button.window && !controller.viewIfLoaded.hidden && !button.hidden &&
        button.bounds.size.width>0 && fabs(button.bounds.size.width-button.bounds.size.height)<2;
}
static unsigned missingArtwork(CCPSplitSession *s) {
    CCPArtworkMap *peers=objc_getAssociatedObject(s.owner,&artworkKey);
    unsigned jobs=0;
    for (CCPSplitLink *link in s.links) {
        if (!link.native || link.tile.hidden) continue;
        int i=link.tile.kind;
        CCPCompactArtwork *art=peers[@(i)];
        BOOL valid=canReuse(art,link.button,link.lastActive,link.lastDetail,link.lastOptions);
        if (!valid) jobs|=1u<<i;
        if (!valid || !art.expandedCopy) jobs|=1u<<(i+CCPCount);
    }
    return jobs;
}
static void prepareIdleArtwork(CCPSplitSession *s,int job) {
    if (s.links.count!=CCPCount || job<0 || job>=2*CCPCount) return;
    int i=job%CCPCount;
    CCPSplitLink *link=s.links[i];
    UIControl *button=link.button;
    if (!link.native || link.tile.hidden || button.highlighted || button.tracking ||
        link.tile.tracking || link.lastOptions!=CCActive() || !visibleFace(button,link.controller)) return;
    CCPArtworkMap *peers=artworkFor(s.owner);
    CCPCompactArtwork *art=peers[@(i)];
    BOOL valid=canReuse(art,button,link.lastActive,link.lastDetail,link.lastOptions);
    if (job<CCPCount) {
        if (!valid) {
            art=captureCompact(button,link.lastActive,link.lastDetail,link.lastOptions);
            if (art) peers[@(i)]=art;
        }
    } else if (valid && !art.expandedCopy) {
        art.expandedCopy=copyButton(button,link.lastActive,link.lastOptions);
    }
}
static void startMotion(UIViewController *vc,CCPSplitGate *gate) {
    CCPSplitMotion *motion=gate.motion;
    UIView *host=gate.host,*root=vc.viewIfLoaded;
    NSDictionary *p=CCActive();
    CCPSplitSession *session=objc_getAssociatedObject(vc,&sessionKey);
    if (!motion || !root.window || !CCPUseSplit(p) || session.applying) {
        clearSession(vc); [motion stop];return;
    }
    UIView *surface=moduleFor(host);
    if (!surface || ![host isDescendantOfView:surface] || !compatible(surface,host)) surface=host;
    if (motion.running) {
        clearSession(vc);
        [motion begin:gate.expanding host:host surface:surface tiles:@[] icons:@{} faces:@[]];
        return;
    }
    NSArray *items=controllers(vc);
    if (!items && gate.expanding) { clearSession(vc);return; }
    // A controller can be detached as the menu closes. Reuse the weak
    // references captured at entry without retaining the owner hierarchy.
    if (items) {
        NSPointerArray *refs=[NSPointerArray weakObjectsPointerArray];
        for (UIViewController *item in items) [refs addPointer:(__bridge void *)item];
        motion.references=refs;
    }
    CCPGrid grid=CCPGridForOptions(p);
    CCPFlightOrigin origin=motion.origin;
    NSMutableArray *tiles=[NSMutableArray arrayWithCapacity:CCPCount];
    NSMutableArray *faces=[NSMutableArray arrayWithCapacity:CCPCount];
    NSMutableDictionary *icons=[NSMutableDictionary dictionary];
    BOOL themed=CCPSplitNeedsTheme(p);
    CCPArtworkMap *peers=(themed || !gate.expanding)?artworkFor(vc):nil;
    CCPSplitReplicas *replicas=objc_getAssociatedObject(vc,&replicaKey);
    if (!replicas) {
        replicas=[CCPSplitReplicas new];
        objc_setAssociatedObject(vc,&replicaKey,replicas,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    for (int i=0;i<CCPCount;i++) {
        UIViewController *controller=items?items[i]:(i<(int)motion.references.count?
            (__bridge UIViewController *)[motion.references pointerAtIndex:i]:nil);
        UIControl *button=buttonFor(controller);
        BOOL active=boolProperty(controller,@"isEnabled",button.selected);
        NSString *text=connectionDetail(controller);
        if (gate.expanding && !text.length) {
            CCPSplitLink *link=objc_getAssociatedObject(controller,&linkKey);
            if (link && link.controller==controller && link.lastActive==active)
                text=link.lastDetail;
        }
        NSString *title=controller.title;
        if (![title isKindOfClass:NSString.class]) title=nil;
        // Only copy an individual square face. A whole host snapshot may
        // already contain four buttons or have an animated aspect ratio.
        BOOL visible=visibleFace(button,controller);
        UIView *copy=nil,*expandedIcon=nil;
        BOOL useGIF=CCPGIFReady(i);
        if (useGIF) {
            if (grid.cell[i].w) copy=CCPGIFTransitionIcon(i,active,NO);
            expandedIcon=CCPGIFTransitionIcon(i,active,YES);
        } else if (visible && themed && grid.cell[i].w) {
            if (i==origin.kind) copy=copyButton(button,active,p);
            else {
                CCPCompactArtwork *art=peerArtwork(peers,i,!gate.expanding,button,active,text,p);
                if (art && !art.expandedCopy) art.expandedCopy=copyButton(button,active,p);
                expandedIcon=art.expandedCopy;
                copy=art.view;
            }
        }
        if (i==origin.kind && copy) expandedIcon=copy;
        // For a hidden compact slot or a stock (non-theme) close, only
        // the expanded glyph needs a snapshot. Do not retry failed captures.
        if (!useGIF && visible && ((themed && !grid.cell[i].w) || (!gate.expanding && !themed))) {
            expandedIcon=i==origin.kind ? copyButton(button,active,p)
                : peerArtwork(peers,i,!gate.expanding,button,active,text,p).view;
        }
        CCPExpandedFace *face=replicas->faces[i];
        if (!face || face.caption.superview) replicas->faces[i]=face=[CCPExpandedFace new];
        [face configureKind:i active:active title:title detail:text glyph:expandedIcon];
        [faces addObject:face];
        if (!grid.cell[i].w || !CCPFlightRectOK(origin.tile[i])) continue;
        // No touch target is transferred or stripped of its actions.
        CCPConnectionTile *tile=replicas->tiles[i];
        if (!tile || tile.superview) {
            tile=[[CCPConnectionTile alloc] initWithKind:i];
            tile.userInteractionEnabled=NO;
            tile.isAccessibilityElement=NO;
        }
        // takeTransitionIcon transfers the stock symbol out of the pressed
        // tile. Do not save a stripped tile for the next gesture.
        replicas->tiles[i]=(i==origin.kind && !copy)?nil:tile;
        tile.alpha=1;
        if (copy) icons[@(i)]=copy;
        [tile applyOptions:p wide:grid.cell[i].w==2 active:active detail:text
                nativeIcon:copy!=nil radius:origin.radius];
        if (controller && button && !readyToTap(button,controller)) tile.alpha=.52;
        [tiles addObject:tile];
    }
    clearSession(vc);
    [motion begin:gate.expanding host:host surface:surface tiles:tiles icons:icons faces:faces];
}
// A passive recognizer observes this touch without delaying or dispatching
// it. A ready native button should show feedback even if a late display
// callback has not yet removed the temporary artwork.
void CCPExpandedTouch(UIView *root) {
    for (UIViewController *vc in owners.allObjects) {
        if (vc.viewIfLoaded!=root) continue;
        CCPSplitGate *g=objc_getAssociatedObject(vc,&expandedKey);
        if (!g.motion.running || !root.window) return;
        if (CCPHandOffOnTouch(g.expanding,g.completed || CCExpanded(g.host) || CCExpanded(vc),
             !g.completed && boolProperty(g.host,@"isTransitioning",NO),!root.window.hidden,g.host.window==root.window)) {
            [g.motion freezeExpandedLayout];
            [g.motion stop];
        }
        return;
    }
}
static void finishCollapse(UIViewController *vc,CCPSplitGate *gate,unsigned retry);
static void checkInterruptedReturn(UIViewController *vc,CCPSplitGate *gate) {
    if (!gate || !gate.expanding || gate.settling || !settledCompact(vc) ||
        CCExpanded(gate.host) || boolProperty(gate.host,@"isTransitioning",NO)) return;
    // Some iOS versions omit begin(NO) or still report transitioning at
    // didEnd(NO). Recheck outside the layout pass. Never act on a new gate.
    __weak UIViewController *weakOwner=vc;
    gate.settling=YES;
    dispatch_async(dispatch_get_main_queue(),^{
        gate.settling=NO;
        UIViewController *owner=weakOwner;
        if (!owner || objc_getAssociatedObject(owner,&expandedKey)!=gate ||
            !gate.expanding || !settledCompact(owner) || CCExpanded(gate.host) ||
            boolProperty(gate.host,@"isTransitioning",NO)) return;
        gate.expanding=NO;
        [gate.motion stop];
        finishCollapse(owner,gate,0);
    });
}
static unsigned refreshRadioGlyphs(UIViewController *vc) {
    if (!CCPGIFHasRadios() || !vc.viewIfLoaded.window || objc_getAssociatedObject(vc,&sessionKey)) return 0;
    unsigned found=0;
    for (UIViewController *item in vc.childViewControllers) {
        int k=kindOf(item);
        if (k<0 || k>=CCPCount || !item.viewIfLoaded.window) continue;
        UIControl *button=buttonFor(item);
        if (button) CCPGIFObserve(k,boolProperty(item,@"isEnabled",button.selected));
        if (CCPGIFReady(k) && CCPGIFRadioOwner(button,k)) found|=1u<<(unsigned)k;
    }
    return found;
}
static void didLayout(UIViewController *vc,SEL cmd) {
    didLayoutOriginal(vc,cmd);
    if (!NSThread.isMainThread) return;
    if (!owners) owners=[NSHashTable weakObjectsHashTable];
    if (![owners containsObject:vc]) [owners addObject:vc];
    updateOwner(vc);
    refreshRadioGlyphs(vc);
    CCPSplitGate *gate=objc_getAssociatedObject(vc,&expandedKey);
    if (gate.expanding && [gate.motion takeLayoutCheck]) measureDestination(vc,gate);
    if (gate.expanding && !gate.motion.running && CACurrentMediaTime()-gate.began>.55)
        checkInterruptedReturn(vc,gate);
    if (!gate) checkBinding(vc);
}
static void discardCopies(UIViewController *owner) {
    [((CCPSplitSession *)objc_getAssociatedObject(owner,&sessionKey)) stopPreparing];
    objc_setAssociatedObject(owner,&artworkKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(owner,&replicaKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
static void discardAllCopies(void) {
    if (!NSThread.isMainThread) return;
    for (UIViewController *owner in owners.allObjects) discardCopies(owner);
}
// The collection owns the native sheet. Scope its signal to the matching
// Connectivity controller, even if the host moves to another window.
void CCPConnectivitySheet(id container,BOOL opening) {
    if (!NSThread.isMainThread || ![container isKindOfClass:UIViewController.class]) return;
    if (!opening) {
        if (sheetContainer!=container) return;
        UIViewController *vc=sheetOwner;
        sheetOwner=nil;sheetContainer=nil;
        CCPSplitGate *gate=objc_getAssociatedObject(vc,&expandedKey);
        if (gate.expanding) checkInterruptedReturn(vc,gate);
        else if (gate) {
            finishCollapse(vc,gate,6);
        } else if (vc.viewIfLoaded.window && !overlayDismissed && settledCompact(vc)) {
            // Sheet-only devices have no host callback to request this.
            // Clearing sheetContainer above makes a duplicate close inert.
            [UIView performWithoutAnimation:^{
                [vc.viewIfLoaded setNeedsLayout];
                [vc.viewIfLoaded layoutIfNeeded];
            }];
        }
        return;
    }
    NSDictionary *p=CCActive();
    if (!CCPUseSplit(p) && !CCFlag(p,@"ccbConnectivityLayoutEnabled")) return;
    for (UIViewController *vc in owners.allObjects) {
        UIViewController *parent=vc.parentViewController;
        while (parent && parent!=container) parent=parent.parentViewController;
        UIView *view=[container viewIfLoaded];
        if (!parent && !(view && [vc.viewIfLoaded isDescendantOfView:view])) continue;
        if (sheetOwner!=vc || sheetContainer!=container) {
            sheetOwner=vc;sheetContainer=container;sheetBegan=CACurrentMediaTime();
        }
        CCPRestoreConnectionButtons(vc);
        return;
    }
}
static void cancelPresentation(UIWindow *window) {
    for (UIViewController *vc in owners.allObjects) {
        CCPSplitGate *gate=objc_getAssociatedObject(vc,&expandedKey);
        if (window && vc.viewIfLoaded.window!=window && gate.host.window!=window) continue;
        if (vc==sheetOwner) {sheetOwner=nil;sheetContainer=nil;}
        if (gate) {
            objc_setAssociatedObject(vc,&expandedKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            [gate.motion stop];
            clearSession(vc);
        }
        [(CCPPressTracker *)objc_getAssociatedObject(vc,&pressKey) cancelObservation];
        discardCopies(vc);
    }
}
void CCPSplitSetPresented(BOOL presented) {
    overlayDismissed=!presented;
    if (!presented) cancelPresentation(nil);
    else if (CCPUseSplit(CCActive())) CCPSplitRefresh();
}
// A late GIF read must not tear down a press or an expansion in progress.
unsigned CCPRefreshGIFConnections(void) {
    if (overlayDismissed) return 0;
    unsigned found=0;
    for (UIViewController *vc in owners.allObjects) {
        found|=refreshRadioGlyphs(vc);
        if (!CCPUseSplit(CCActive())) continue;
        CCPSplitSession *s=objc_getAssociatedObject(vc,&sessionKey);
        if (!s || s.applying || s.detached || !vc.viewIfLoaded.window || objc_getAssociatedObject(vc,&expandedKey)) continue;
        if (CCPConnectivityCompact(vc)) {
            updateOwner(vc);
            if (!s.detached && s.links.count==CCPCount && objc_getAssociatedObject(vc,&sessionKey)==s)
                found|=(1u<<CCPCount)-1;
        }
    }
    return found;
}
void CCPSplitRefresh(void) {
    if (!NSThread.isMainThread) return;
    NSDictionary *options=CCActive();
    BOOL enabled=CCPUseSplit(options);
    int rows=enabled?CCPGridForOptions(options).rows:0;
    for(UIViewController *vc in owners.allObjects) {
        discardCopies(vc);
        CCPSplitGate *gate=objc_getAssociatedObject(vc,&expandedKey);
        if (gate) {
            // A changed grid makes the old return position invalid.
            [gate.motion stop]; gate.motion=nil;
            if ((!enabled && !CCFlag(options,@"ccbConnectivityLayoutEnabled")) ||
                !gate.host || !vc.viewIfLoaded.window || settledCompact(vc))
                objc_setAssociatedObject(vc,&expandedKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        if (!enabled) {
            CCPPressTracker *press=objc_getAssociatedObject(vc,&pressKey);
            [press.view removeGestureRecognizer:press];
            objc_setAssociatedObject(vc,&pressKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        CCPSplitSession *session=objc_getAssociatedObject(vc,&sessionKey);
        if (enabled && session && session.priorGrid.rows!=rows && CCPConnectivityCompact(vc)) {
            // The collection has scheduled a change in host height. Keep
            // the previous fitted controls until its next layout pass.
            // Laying out immediately would squash three rows into two.
            [vc.viewIfLoaded setNeedsLayout];
            continue;
        }
        CCPSplitBeforeLayout(vc);
        if (vc.viewIfLoaded.window) {
            [vc.viewIfLoaded setNeedsLayout];
            // Apply new sessions only after viewWillLayoutSubviews has
            // released the visibility saved by the legacy compact layout.
            if (objc_getAssociatedObject(vc,&sessionKey)) {
                updateOwner(vc);
                CCPSplitSession *shown=objc_getAssociatedObject(vc,&sessionKey);
                [shown prepareArtwork];
            }
        }
    }
}
BOOL CCPGIFRadioMasked(UIView *v) {
    // During a split session the touch target stays native, but exactly
    // one animation belongs to the visible tile, never to the masked copy.
    UIResponder *item=v;
    for (int i=0;item && i<16;i++,item=item.nextResponder) {
        if (objc_getAssociatedObject(item,&linkKey)) return YES;
        if ([item isKindOfClass:UIViewController.class]) break;
    }
    return NO;
}
void CCPSplitControlChanged(UIView *v,BOOL stateChanged) {
    if (!NSThread.isMainThread) return;
    CCPSplitLink *link=objc_getAssociatedObject(v,&linkKey);
    CCPSplitSession *s=link.session;
    if (!s || s.applying || s.detached) return;
    if (stateChanged) {
        CCPArtworkMap *art=objc_getAssociatedObject(s.owner,&artworkKey);
        [art removeObjectForKey:@(link.tile.kind)];
        [art removeObjectForKey:@(link.tile.kind+CCPCount)];
    }
    link.checkDisc=YES;
    [s requestUpdate:stateChanged?-1:link.tile.kind];
}
// The private begin callback only starts the zoom. Require stable native
// bounds at landing before reattaching the compact controls.
static void finishCollapse(UIViewController *vc,CCPSplitGate *gate,unsigned retry) {
    if (!vc || !gate) return;
    BOOL current=objc_getAssociatedObject(vc,&expandedKey)==gate;
    if (!current) return;
    UIView *root=vc.viewIfLoaded;
    UIView *host=gate.host;
    CALayer *live=host.layer.presentationLayer;
    BOOL moving=live && (fabs(live.bounds.size.width-host.bounds.size.width)>.5 ||
                         fabs(live.bounds.size.height-host.bounds.size.height)>.5);
    // A quick confirmed return can precede didClose (or replace it).
    // Do not let the opening grace period hide the compact layout then.
    if (!gate.expanding && gate.completed && !moving && vc==sheetOwner &&
        !CCExpanded(host) && !boolProperty(host,@"isTransitioning",NO) &&
        !CCExpanded(vc) && !CCExpanded(sheetContainer) && !boolProperty(sheetContainer,@"isTransitioning",NO)) {
        sheetOwner=nil; sheetContainer=nil;
    }
    BOOL ready=!moving && settledCompact(vc) && !CCExpanded(host) &&
        !boolProperty(host,@"isTransitioning",NO);
    CCPReturnAction action=CCPReturnStep(current,
        root.window!=nil,gate.expanding,gate.motion.returning,ready,gate.settling,retry);
    if (action==CCPNoChange) return;
    if (action==CCPWaitForLayout) {
        __weak UIViewController *weakOwner=vc;
        gate.settling=YES;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,16*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
            gate.settling=NO;
            finishCollapse(weakOwner,gate,retry-1);
        });
        return;
    }
    // Release our mask and lay out the real controls in ONE transaction.
    // The compositor never sees the native compact frame between them.
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    objc_setAssociatedObject(vc,&expandedKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [gate.motion stop]; gate.motion=nil;
    NSDictionary *options=CCActive();
    BOOL split=CCPUseSplit(options);
    // A stale close must not request another layout of a still-open host.
    // Unstable bounds are left to the next native layout or didClose.
    if (ready && root.window && !root.window.hidden && !overlayDismissed &&
        (split || CCFlag(options,@"ccbConnectivityLayoutEnabled"))) {
        [root setNeedsLayout];
        if (CCPConnectivityCompact(vc)) [UIView performWithoutAnimation:^{
            [root layoutIfNeeded];
            if (split && !objc_getAssociatedObject(vc,&sessionKey)) updateOwner(vc);
            // A late split landing can follow didClose. Bind only to the
            // real controls in this same transaction, before the next draw.
            CCVConnectionLanded118(host);
            CCPGlowLanding();
        }];
    }
    [CATransaction commit];
}
BOOL CCPSplitTransition(UIView *host,BOOL expanded,BOOL completion) {
    if (!host || !NSThread.isMainThread || !owners.count) return NO;
    BOOL handled=NO;
    NSDictionary *p=CCActive();
    BOOL split=CCPUseSplit(p),custom=split || CCFlag(p,@"ccbConnectivityLayoutEnabled");
    for (UIViewController *vc in owners.allObjects) {
        CCPSplitGate *gate=objc_getAssociatedObject(vc,&expandedKey);
        if (!custom && !gate && !objc_getAssociatedObject(vc,&sessionKey)) continue;
        if (gate.host!=host && ![vc.viewIfLoaded isDescendantOfView:host]) continue;
        handled=YES;
        BOOL nativeCompact=NO;
        if (!expanded && !completion && !gate)
            nativeCompact=!CCExpanded(host) && !CCExpanded(vc);
        else if (!expanded && completion && gate.expanding) {
            // A matching didEnd(NO) can be the sole closing callback.
            // Only an already confirmed opening can supersede its reservation.
            BOOL reserved=gate.completed ? (sheetOwner==vc && (CCExpanded(sheetContainer) ||
                boolProperty(sheetContainer,@"isTransitioning",NO))) : reservedBySheet(vc);
            nativeCompact=!CCExpanded(host) && !boolProperty(host,@"isTransitioning",NO) &&
                          nativeCompactLayout(vc,reserved);
        }
        CCPTransitionAction event=CCPConnectionEvent(gate!=nil,gate.host==host,gate.expanding,
                                                      gate.completed,expanded,completion,nativeCompact);
        if (event==CCPTransitionIgnore) continue;
        if (event==CCPTransitionOpened) {
            gate.completed=YES;
            measureDestination(vc,gate);
            [gate.motion freezeExpandedLayout];
            continue;
        }
        if (event==CCPTransitionVerifyClose) {
            // didEnd(NO) may be a cancellation or a previous close. Check
            // once outside UIKit's layout pass, coalescing duplicate signals.
            if (gate.settling) continue;
            gate.settling=YES;
            __weak UIViewController *weakOwner=vc;
            dispatch_async(dispatch_get_main_queue(),^{
                UIViewController *owner=weakOwner;
                gate.settling=NO;
                if (owner && objc_getAssociatedObject(owner,&expandedKey)==gate) {
                    if (gate.expanding) checkInterruptedReturn(owner,gate);
                    else finishCollapse(owner,gate,6);
                }
            });
            continue;
        }
        if (event==CCPTransitionClosed) {
            BOOL cancelled=gate.expanding;
            gate.expanding=NO;
            gate.completed=YES;
            __weak UIViewController *weakOwner=vc;
            if (cancelled && gate.motion.running) {
                startMotion(vc,gate);
                [gate.motion commitMotion];
                __weak CCPSplitGate *weakGate=gate;
                gate.motion.didLand=^{ finishCollapse(weakOwner,weakGate,6); };
            }
            // If UIKit cancels the running animator in this callback,
            // didLand may be discarded. Recheck its identity on the next
            // turn only in this case. A settled grid lands immediately.
            if (gate.motion.returning)
                dispatch_async(dispatch_get_main_queue(),^{ finishCollapse(weakOwner,gate,6); });
            else finishCollapse(vc,gate,6);
            continue;
        }
        CCPSplitMotion *motion=gate.motion;
        if (!split || gate.host!=host) { [motion stop]; motion=nil; }
        if (expanded && split && !motion && !UIAccessibilityIsReduceMotionEnabled()) {
            CCPPressTracker *press=objc_getAssociatedObject(vc,&pressKey);
            if (press && CCPFreshPress(press.pressedAt,press.endedAt,CACurrentMediaTime()) &&
                press.view==vc.viewIfLoaded && press.origin.kind>=0) {
                CCPFlightOrigin origin=[press consumeOrigin];
                motion=[[CCPSplitMotion alloc] initWithOrigin:origin window:host.window];
            }
        }
        gate=[CCPSplitGate new]; gate.expanding=expanded; gate.host=host;
        gate.motion=motion;
        gate.began=CACurrentMediaTime();
        objc_setAssociatedObject(vc,&expandedKey,gate,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [CATransaction begin]; [CATransaction setDisableActions:YES];
        [UIView performWithoutAnimation:^{
            // Snapshot themed glyphs while the split wrappers are still
            // visible. Detach only after the copies have been prepared.
            CCPRestoreConnectionButtons(vc);
            if (motion) startMotion(vc,gate);
            else clearSession(vc);
        }];
        [CATransaction commit];
        __weak UIViewController *weakOwner=vc;
        if (!expanded && motion.returning) {
            __weak CCPSplitGate *weakGate=gate;
            // Release the temporary surface at the landing frame, even
            // on iOS builds that omit the matching didEnd callback.
            motion.didLand=^{ finishCollapse(weakOwner,weakGate,6); };
        }
        // Interrupted transitions and versions without a didEnd callback.
        // A new gesture owns a different gate and invalidates this callback.
        __weak CCPSplitGate *pending=gate;
        __weak CCPSplitMotion *pendingMotion=motion;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,650*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
            UIViewController *owner=weakOwner;
            CCPSplitGate *gate=pending;
            // A display link can outlive its owner. A reversal can share
            // the very same renderer, so only stop an orphan or our gate.
            if (!owner) { [pendingMotion stop]; return; }
            BOOL current=gate && objc_getAssociatedObject(owner,&expandedKey)==gate;
            UIWindow *window=owner.viewIfLoaded.window;
            BOOL visible=window && !window.hidden && !overlayDismissed;
            BOOL nativeExpanded=current && gate.expanding && (CCExpanded(gate.host) ||
                CCExpanded(owner) || reservedBySheet(owner));
            CCPExpiry expiry=CCPConnectionExpiry(current,visible,gate.expanding,nativeExpanded);
            if (expiry==CCPLeaveAlone) return;
            [gate.motion stop];
            if (expiry==CCPReleaseArtwork) return;
            gate.expanding=NO;
            gate.settling=NO;
            finishCollapse(owner,gate,0);
        });
    }
    return handled;
}
static void (*subtitleOriginal)(id,SEL,id);
static void subtitle(id vc,SEL s,id value) {
    subtitleOriginal(vc,s,value);
    if (NSThread.isMainThread) {
        CCPSplitLink *link=objc_getAssociatedObject(vc,&linkKey);
        [link.session requestUpdate:link.tile.kind];
    }
}
void CCPInstallSplit(void) {
    HOOK("CCUIConnectivityModuleViewController","viewDidLayoutSubviews",'v',didLayout);
    if (didLayoutOriginal) {
        HOOK("CCUILabeledRoundButtonViewController","setSubtitle:",'v',subtitle);
        static dispatch_once_t once;
        dispatch_once(&once,^{
            [NSNotificationCenter.defaultCenter addObserverForName:UIWindowDidBecomeHiddenNotification
                object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
                    UIWindow *window=note.object;
                    if ([window isKindOfClass:UIWindow.class] && window.hidden) cancelPresentation(window);
                }];
            [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidEnterBackgroundNotification
                object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
                    cancelPresentation(nil);
                }];
            [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidReceiveMemoryWarningNotification
                object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
                    discardAllCopies();
                }];
            [NSNotificationCenter.defaultCenter addObserverForName:UIScreenCapturedDidChangeNotification
                object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
                    for (UIViewController *owner in owners.allObjects) {
                        CCPSplitSession *session=objc_getAssociatedObject(owner,&sessionKey);
                        if (!session || owner.viewIfLoaded.window.screen!=note.object) continue;
                        [session stopPreparing];
                        if (CCPUseSplit(CCActive())) [session prepareArtwork];
                    }
                }];
        });
        atomic_store_explicit(&installed,true,memory_order_release);
    }
}


// nil means an ordinary module. An empty list represents a split
// layout without any visible controls, never a perimeter around the gaps.
NSArray<CCPConnectionTile *> *CCPSplitGlowTiles(UIView *module) {
    if (!CCPUseSplit(CCActive())) return nil;
    for (UIViewController *vc in owners) {
        if (moduleFor(vc.viewIfLoaded)!=module && ![vc.viewIfLoaded isDescendantOfView:module]) continue;
        CCPSplitSession *session=objc_getAssociatedObject(vc,&sessionKey);
        if (objc_getAssociatedObject(vc,&expandedKey)) return @[];
        if (!session || session.detached) return @[];
        NSMutableArray *tiles=[NSMutableArray array];
        for (CCPSplitLink *link in session.links)
            if (link.tile && !link.tile.hidden && link.tile.superview==vc.viewIfLoaded)
                [tiles addObject:link.tile];
        return tiles;
    }
    return nil;
}
