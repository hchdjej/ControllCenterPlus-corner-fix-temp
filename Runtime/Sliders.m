#import "ModuleGIFRuntime.h"
#import "SquareSlider.h"
#import "ModuleGlow.h"
#import "SliderTheme.h"
#import "Runtime.h"
#import "Split.h"
#import "ModuleIDs.h"
#import "SliderReadout.h"
#import "WideTrack.h"
#import "VideoBackdrop.h"
#import "VolumeFace.h"
#import "VideoLayout.h"
#import "VideoTargets.h"

static char hiddenGlyphs,artworkKey,textKey,positionKey,originalGlyph,expansionKey,updateKey,registered;
static NSHashTable<UIView *> *liveSliders;
extern BOOL CCThemeMayRefresh119(void);

// Restrict updates to the two controls. On iOS 16 MRUVolumeView can be
// hosted separately, without a CCUIContentModule ancestor or CC window.
// The system HUD and e.g. white-point controls also use this slider class.
static CCModuleKind role(UIView *slider) {
    if (CCNamed(slider,@"SBElastic")) return CCModuleOther;
    UIResponder *r=slider;
    for (int i=0;r && i<36;i++,r=r.nextResponder) {
        NSString *name=NSStringFromClass(r.class);
        if ([name containsString:@"CCUIDisplayModule"] ||
            [name containsString:@"CCUIBrightnessModule"]) return CCModuleBrightness;
        if ([name containsString:@"MRUVolumeView"] || [name containsString:@"CCUIVolumeModule"] ||
            [name containsString:@"MediaControlsVolumeModule"]) return CCModuleVolume;
        // Some iOS builds rename the controller but keep its module bundle.
        if ([r isKindOfClass:UIViewController.class]) {
            NSBundle *bundle=[NSBundle bundleForClass:r.class];
            CCModuleKind owner=CCMatchModule(bundle.bundleIdentifier.UTF8String).kind;
            if (owner==CCModuleBrightness || owner==CCModuleVolume) return owner;
        }
        if ([name containsString:@"CCUIContentModuleContainerView"] &&
            [r respondsToSelector:sel_registerName("moduleIdentifier")]) {
            id identifier=CCField(r,@"moduleIdentifier");
            if ([identifier isKindOfClass:NSString.class]) {
                CCModuleKind kind=CCMatchModule([identifier UTF8String]).kind;
                if (kind==CCModuleBrightness || kind==CCModuleVolume) return kind;
                if ([identifier hasPrefix:@"com.apple."] && CCVModule([identifier UTF8String])==3)
                    return CCModuleVolume;
            }
        }
    }
    if ((CCNamed(slider,@"MRUContinuousSliderView") || CCNamed(slider,@"MediaControlsVolumeSliderView")) &&
        (CCInside(slider,@"CCUIContentModule") || CCInside(slider,@"MRUControlCenterView"))) return CCModuleVolume;
    return CCModuleOther;
}
static BOOL expandedSlider(UIView *slider) {
    UIView *host=nil;
    for (UIView *v=slider.superview;v;v=v.superview) {
        NSNumber *flag=objc_getAssociatedObject(v,&expansionKey);
        if (flag) return flag.boolValue;
        if (!host && (CCNamed(v,@"MRUVolumeView") || CCNamed(v,@"CCUIContentModuleContentContainerView")) &&
            [v respondsToSelector:sel_registerName("isExpanded")]) host=v;
    }
    if (host) return CCExpanded(host);
    if ([slider respondsToSelector:sel_registerName("isExpanded")]) return CCExpanded(slider);
    UIViewController *controller=CCController(slider,@"CCUIContentModuleContainer");
    if ([controller respondsToSelector:sel_registerName("isExpanded")]) return CCExpanded(controller);
    if (class_getInstanceVariable(slider.class,"_expanded")) {
        id flag=CCField(slider,@"expanded");
        if ([flag isKindOfClass:NSNumber.class]) return [flag boolValue];
    }
    // Fall back to the host size only when no expansion state is exposed.
    CGSize size=slider.bounds.size;
    return size.height>210 || (size.width>205 && size.height>=84);
}
static BOOL validProperty(id obj,SEL get,SEL set,const char *types) {
    NSMethodSignature *g=[obj methodSignatureForSelector:get],*s=[obj methodSignatureForSelector:set];
    return g.numberOfArguments==2 && s.numberOfArguments==3 && s.methodReturnType[0]=='v' &&
           strchr(types,g.methodReturnType[0]) && g.methodReturnType[0]==[s getArgumentTypeAtIndex:2][0];
}
static BOOL multipleTracks(UIView *host) {
    if (!CCNamed(host,@"MRUVolumeView")) return NO;
    for (NSString *key in @[@"showSecondarySlider",@"showStepper"]) {
        id value=CCField(host,key);
        if ([value respondsToSelector:@selector(boolValue)] && [value boolValue]) return YES;
    }
    return NO;
}
static BOOL continuous(UIView *v);
// A remembered second audio route is not necessarily visible. Check live
// tracks before suppressing a compact slider. Keep the system stepper intact.
static BOOL multipleVisible(UIView *host) {
    unsigned shown=0;
    for (UIView *v in host.subviews) {
        if (continuous(v) && v.window && !v.hidden && v.alpha>.005 &&
            !CGRectIsEmpty(v.bounds) && CGRectIntersectsRect(host.bounds,v.frame) && ++shown>1) return YES;
    }
    return NO;
}
static BOOL squareSplit(UIView *host) {
    if (!CCNamed(host,@"MRUVolumeView")) return NO;
    id stepper=CCField(host,@"showStepper");
    if ([stepper respondsToSelector:@selector(boolValue)] && [stepper boolValue]) return YES;
    id secondary=CCField(host,@"showSecondarySlider");
    return [secondary respondsToSelector:@selector(boolValue)] && [secondary boolValue] && multipleVisible(host);
}
// Moving the native centre also moves the secondary punch-out glyph and
// keeps theme animations, route-specific volume icons and mute transitions.
static CGPoint (*glyphCenterOriginal)(UIView *,SEL);
static CGPoint glyphCenter(UIView *v,SEL s) {
    NSValue *custom=objc_getAssociatedObject(v,&positionKey);
    if (!custom) return glyphCenterOriginal(v,s);
    return custom.CGPointValue;
}
static void placeGlyph(UIView *v,BOOL enabled,CCRect glyph) {
    if (!glyphCenterOriginal || ![v isKindOfClass:objc_lookUpClass("CCUIContinuousSliderView")]) return;
    NSValue *saved=objc_getAssociatedObject(v,&positionKey);
    if (!enabled && !saved) return;
    CGPoint center=CGPointMake(glyph.x+glyph.width/2,glyph.y+glyph.height/2);
    if (enabled && (!isfinite(center.x) || !isfinite(center.y))) return;
    if (enabled && saved && CGPointEqualToPoint(center,saved.CGPointValue)) return;
    objc_setAssociatedObject(v,&positionKey,enabled?[NSValue valueWithCGPoint:center]:nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [v setNeedsLayout];
}
// Some MRU wrappers expose individual glyphs but no visibility setter.
// Never hide a whole material, track, control or elastic container for DIY.
static void collectGlyphs(UIView *view,int depth,NSMutableArray *targets) {
    if (!view || depth<0 || [view isKindOfClass:UIControl.class] ||
        [view isKindOfClass:ControllCenterPlusSliderReadout.class] ||
        [view isKindOfClass:CCPLevelArtwork.class] || [view isKindOfClass:CCPVolumeFace.class]) return;
    if ([view isKindOfClass:UIImageView.class] ||
        [view isKindOfClass:objc_lookUpClass("CCUICAPackageView")]) {
        if (![targets containsObject:view]) [targets addObject:view];
        return;
    }
    if (depth) for (UIView *child in view.subviews) collectGlyphs(child,depth-1,targets);
}
static BOOL replaceIndividualGlyphs(UIView *slider,BOOL enabled) {
    NSHashTable *saved=objc_getAssociatedObject(slider,&hiddenGlyphs);
    NSMutableArray *targets=nil;
    if (enabled) {
        targets=[NSMutableArray array];
        for (NSString *name in @[@"activeGlyphView",@"inactiveGlyphView",@"glyphView",@"glyphContainerView"]) {
            if (![slider respondsToSelector:NSSelectorFromString(name)] &&
                !class_getInstanceVariable(slider.class,[@"_" stringByAppendingString:name].UTF8String)) continue;
            UIView *v=CCField(slider,name);
            if ([v isKindOfClass:UIView.class] && v!=slider && [v isDescendantOfView:slider])
                collectGlyphs(v,3,targets);
        }
    }
    for (UIView *prior in saved.allObjects) {
        if (![targets containsObject:prior]) {
            prior.hidden=NO;
            [saved removeObject:prior];
        }
    }
    for (UIView *v in targets) if (!v.hidden) {
        if (!saved) {
            saved=[NSHashTable weakObjectsHashTable];
            objc_setAssociatedObject(slider,&hiddenGlyphs,saved,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        [saved addObject:v];
        v.hidden=YES;
    }
    if (saved && !saved.count)
        objc_setAssociatedObject(slider,&hiddenGlyphs,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return targets.count>0;
}
static BOOL replaceGlyph(UIView *slider,BOOL enabled) {
    NSNumber *saved=objc_getAssociatedObject(slider,&originalGlyph);
    if (!enabled && !saved && !objc_getAssociatedObject(slider,&hiddenGlyphs)) return NO;
    SEL get=sel_registerName("isGlyphVisible"),set=sel_registerName("setGlyphVisible:");
    if (!validProperty(slider,get,set,"Bc")) return replaceIndividualGlyphs(slider,enabled);
    BOOL current=((BOOL(*)(id,SEL))objc_msgSend)(slider,get);
    if (enabled && (!saved || current)) {
        saved=@(current);
        objc_setAssociatedObject(slider,&originalGlyph,saved,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    BOOL desired=enabled?NO:saved.boolValue;
    if (desired!=current) ((void(*)(id,SEL,BOOL))objc_msgSend)(slider,set,desired);
    if (!enabled) objc_setAssociatedObject(slider,&originalGlyph,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    BOOL hidden=enabled && !((BOOL(*)(id,SEL))objc_msgSend)(slider,get);
    if (enabled && !hidden) return replaceIndividualGlyphs(slider,YES);
    if (objc_getAssociatedObject(slider,&hiddenGlyphs)) replaceIndividualGlyphs(slider,NO);
    return hidden;
}
static CGFloat levelForSlider(UIView *slider,CCModuleKind kind) {
    id value=CCField(slider,@"value");
    double raw=[value respondsToSelector:@selector(doubleValue)]?[value doubleValue]:NAN;
    if (isfinite(raw)) return CCSliderClamp(raw,0,1);
    if (kind==CCModuleOther) kind=role(slider);
    if (kind==CCModuleBrightness) return UIScreen.mainScreen.brightness;
    Class audio=NSClassFromString(@"AVAudioSession");
    SEL shared=sel_registerName("sharedInstance");
    id session=[audio respondsToSelector:shared]?((id(*)(id,SEL))objc_msgSend)(audio,shared):nil;
    return CCNumber(CCField(session,@"outputVolume"),0,0,1);
}

// Match the actual native edge when iOS rounds or filters the displayed
// level. Ignore unrelated/full-size containers and fall back to the value.
static CGRect readoutFill(UIView *slider,BOOL horizontal,double value) {
    CGFloat w=slider.bounds.size.width,h=slider.bounds.size.height;
    CGRect result=CCSliderRect(CCSliderFill(w,h,horizontal,value));
    if (horizontal || ![slider respondsToSelector:sel_registerName("valueIndicatorClippingView")]) return result;
    UIView *indicator=CCField(slider,@"valueIndicatorClippingView");
    if (![indicator isKindOfClass:UIView.class] || ![indicator isDescendantOfView:slider] ||
        indicator.hidden || CGRectIsEmpty(indicator.bounds)) return result;
    CGRect frame=[indicator convertRect:indicator.bounds toView:slider];
    CGFloat edge=CGRectGetMinY(frame)-slider.bounds.origin.y;
    // Allow round-off at the inclusive two-point native alignment limit.
    if (edge>=0 && edge<=h && fabs(edge-h*(1-value))<=2.+1e-7) {
        result.origin.y=edge;
        result.size.height=h-edge;
    }
    return result;
}
static BOOL dragging(UIView *v) {
    if (CCHasWideTrack(v)) return CCWideIsTracking(v);
    if ([v isKindOfClass:UIControl.class] && [(UIControl *)v isTracking]) return YES;
    for (UIGestureRecognizer *g in v.gestureRecognizers)
        if ([g isKindOfClass:UIPanGestureRecognizer.class] &&
            (g.state==UIGestureRecognizerStateBegan || g.state==UIGestureRecognizerStateChanged)) return YES;
    return NO;
}
// A compact volume or brightness row is horizontal only inside its group.
// Long press and the rest of the Control Center keep the global preference.
BOOL CCVolumeTrackExpanded(UIView *slider) {return slider && expandedSlider(slider);}
BOOL CCVolumeTrackDragging(UIView *slider) {return slider && dragging(slider);}
BOOL CCPSquareOnHost(UIView *host,UIView *track,BOOL expanded) {
    if (!CCFlag(CCActive(),CCPSquareEnabled) || !host || expanded) return NO;
    return CCPSquareVisible(YES,NO,CCPGroupedView(host),squareSplit(track.superview),
                          host.bounds.size.width,host.bounds.size.height);
}
static BOOL useHorizontal(UIView *slider,NSDictionary *p) {
    if (!CCFlag(p,CCPSquareEnabled))
        return CCFlag(p,@"ccbSliderLandscapeEnabled") || (p && CCPGroupedView(slider) && !expandedSlider(slider));
    return CCPSquareHorizontal(YES,NO,CCPGroupedView(slider),expandedSlider(slider),CCFlag(p,@"ccbSliderLandscapeMode"));
}
static void applySlider(UIView *slider,NSDictionary *p,BOOL bright) {
    ControllCenterPlusSliderReadout *overlay=objc_getAssociatedObject(slider,&textKey);
    CCPLevelArtwork *art=objc_getAssociatedObject(slider,&artworkKey);
    if (!p && !art && !overlay && !objc_getAssociatedObject(slider,&positionKey) &&
        !CCHasWideTrack(slider) && !objc_getAssociatedObject(slider,&originalGlyph) &&
        !objc_getAssociatedObject(slider,&hiddenGlyphs)) return;
    BOOL expanded=expandedSlider(slider);
    CGFloat w=slider.bounds.size.width,h=slider.bounds.size.height;
    BOOL squareEnabled=CCFlag(p,CCPSquareEnabled);
    BOOL split=(squareEnabled && !expanded)?squareSplit(slider.superview):multipleTracks(slider.superview);
    BOOL grouped=squareEnabled && CCPGroupedView(slider);
    BOOL square=CCPSquareVisible(squareEnabled,expanded,grouped,split,w,h);
    BOOL openWide=CCFlag(p,@"ccbSliderLandscapeMode");
    BOOL axis=squareEnabled?CCPSquareHorizontal(YES,NO,grouped,expanded,openWide):useHorizontal(slider,p);
    BOOL wide=CCUseWideSlider(p!=nil,axis,expanded,openWide,split,w,h);
    double value=p?levelForSlider(slider,bright?CCModuleBrightness:CCModuleVolume):0;
    BOOL horizontal=CCConfigureWideTrack(slider,wide,value);
    // In a 1x1 tile UIKit still draws its own white vertical fill and
    // runs its normal pan and long press. No opaque view or extra HUD.
    // Expanded controls already have a separate system header. Do not
    // duplicate their label or icon, or steal space from multiple outputs.
    // Only one owner for the glyph and percentage. An opaque video face
    // already renders its own readout, even for the manual tile option.
    BOOL compact=CCLevelShowsReadout(p!=nil,expanded,split,w,h) && !CCVFrontReadout(slider,bright);
    BOOL text=compact && (CCFlag(p,@"ccbSliderPercentEnabled") || CCSliderCaption(p).length);
    square=square && compact;
    CCSliderLayout l=square?CCPSquareForSize(slider.bounds.size,p):CCSliderContents(w,h,horizontal,NO,NO,13,0);
    int gifSlot=bright?CCGIFBrightness:CCGIFVolume;
    BOOL gif=compact && CCPGIFReady(gifSlot);
    // iOS punches its glyph through the material. The cutout loses its
    // contrast when the plate is gone. Reuse the foreground renderer only
    // for a standalone, transparent 1x1. GIF and video keep their own paths.
    BOOL floatingSquare=square && !gif && CCFlag(p,@"ccbHideModuleBackground");
    BOOL covered=floatingSquare || (compact && horizontal && CCWideNeedsSymbol(slider));
    BOOL enabled=compact && !gif && CCSafeName(p[CCTheme]) &&
        (CCFlag(p,@"ccbDIYIconEnabled") || (covered && CCFlag(p,@"ccbMountlessEnabled")));
    if (enabled && !art) {
        art=[[CCPLevelArtwork alloc] initWithFrame:CCSliderRect(l.glyph)];
        objc_setAssociatedObject(slider,&artworkKey,art,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    BOOL themed=NO;
    if (enabled) {
        CGRect box=CCSliderRect(l.glyph);
        if (!CGRectEqualToRect(art.frame,box)) art.frame=box;
        themed=[art displayTrack:slider state:CCPLevelState(bright,CCSliderPercent(value)) covered:covered];
    } else if (art) {
        [art clearArtwork];[art removeFromSuperview];
        objc_setAssociatedObject(slider,&artworkKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    // On a visible native track, swap only if the original can be hidden.
    // A transparent square still needs foreground artwork even on wrappers
    // that expose no native glyph setter or individual glyph views.
    BOOL hidden=replaceGlyph(slider,(covered || themed || gif) && !CCWideGlyphClipped(slider));
    CCPGIFSlider(slider,gifSlot,CCSliderRect(l.glyph),gif,!covered && !hidden);
    if (!covered && !hidden) themed=NO;
    if (!themed && art.superview) [art removeFromSuperview];
    BOOL alignNative=(horizontal || (square && text)) && !covered && !themed;
    placeGlyph(slider,alignNative || (floatingSquare && text && !hidden),l.glyph);
    if (!text && !covered && !themed) {
        if (overlay) {
            [overlay removeFromSuperview];
            objc_setAssociatedObject(slider,&textKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return;
    }
    if (!overlay) {
        overlay=[[ControllCenterPlusSliderReadout alloc] initWithFrame:slider.bounds];
        objc_setAssociatedObject(slider,&textKey,overlay,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (!overlay.superview) [slider addSubview:overlay];
    if (!CGRectEqualToRect(overlay.frame,slider.bounds)) overlay.frame=slider.bounds;
    if (slider.subviews.lastObject!=overlay) [slider bringSubviewToFront:overlay];
    if (themed && art.superview!=overlay) [overlay addSubview:art];
    overlay.square=square;
    overlay.videoForeground=CCVSliderMovie(slider,bright);
    CGRect fill=readoutFill(slider,horizontal,value);
    [overlay render:p brightness:bright level:value horizontal:horizontal dragging:dragging(slider)
              symbol:(covered && !themed && !gif) scale:1 fill:fill];
}

@interface ControllCenterPlusSliderObserver : NSObject
@end
@implementation ControllCenterPlusSliderObserver
+ (void)pan:(UIPanGestureRecognizer *)pan {
    // Only observe UIKit's recognizer; do not replace its target or delegate.
    UIView *v=pan.view;
    if (objc_getAssociatedObject(v,&textKey)) [v setNeedsLayout];
}
+ (void)changed:(UIControl *)v {
    if (!NSThread.isMainThread || CCVHoldVolumeArtwork(v)) return;
    CCVVolumeValueChanged(v);
    if (CCHasWideTrack(v)) {
        // A pan repaints once after the system value callback has returned.
        if (CCWideIsTracking(v)) return;
        CCWideValueChanged(v,levelForSlider(v,CCModuleOther));
        [v setNeedsLayout];
    } else if (objc_getAssociatedObject(v,&textKey) || objc_getAssociatedObject(v,&artworkKey)) [v setNeedsLayout];
}
@end

static CGRect sliderRect(UIView *v,CGRect requested);
static void registerVideoTarget(UIView *slider,CCModuleKind kind) {
    UIView *host=slider.superview;
    id secondary=CCNamed(host,@"MRUVolumeView")?CCField(host,@"showSecondarySlider"):nil;
    BOOL multi=[secondary respondsToSelector:@selector(boolValue)] && [secondary boolValue] && multipleVisible(host);
    CCVSliderLayout(slider,kind==CCModuleBrightness,CCVSingleVolume(kind==CCModuleVolume,multi));
}
// A video preference does not modify value, text, geometry, pan gestures
// or any wide-track delegate. Discover only a newly enabled video sink.
void CCRegisterVideoSliders(BOOL brightness,BOOL volume) {
    if (!NSThread.isMainThread || (!brightness && !volume)) return;
    for (UIView *slider in liveSliders.allObjects) {
        if (!slider.window || slider.hidden) continue;
        CCModuleKind kind=role(slider);
        if ((brightness && kind==CCModuleBrightness) || (volume && kind==CCModuleVolume))
            registerVideoTarget(slider,kind);
    }
}
static void update(UIView *slider) {
    if (!NSThread.isMainThread || objc_getAssociatedObject(slider,&updateKey)) return;
    if (slider.window && CCVHoldVolumeArtwork(slider)) return;
    CCModuleKind kind=slider.window?role(slider):CCModuleOther;
    BOOL known=kind==CCModuleBrightness || kind==CCModuleVolume;
    BOOL tracked=[liveSliders containsObject:slider];
    if (!known && !tracked) return;
    if (known && !tracked) {
        if (!liveSliders) liveSliders=[NSHashTable weakObjectsHashTable];
        [liveSliders addObject:slider];
    }
    if (!known) { [liveSliders removeObject:slider];CCVSliderRemoved(slider); }
    NSDictionary *p=known?CCActive():nil;
    BOOL horizontal=useHorizontal(slider,p);
    BOOL observe=p && [slider isKindOfClass:UIControl.class] &&
        (horizontal || CCFlag(p,@"ccbDIYIconEnabled") || CCVSliderMovie(slider,kind==CCModuleBrightness) ||
         CCFlag(p,@"ccbSliderPercentEnabled") ||
         CCFlag(p,@"ccbSliderCustomIDEnabled"));
    if (observe!=(objc_getAssociatedObject(slider,&registered)!=nil)) {
        if (observe) [(UIControl *)slider addTarget:ControllCenterPlusSliderObserver.class action:@selector(changed:)
                                  forControlEvents:UIControlEventValueChanged];
        else [(UIControl *)slider removeTarget:ControllCenterPlusSliderObserver.class action:@selector(changed:)
                              forControlEvents:UIControlEventValueChanged];
        for (UIGestureRecognizer *g in slider.gestureRecognizers) {
            if (![g isKindOfClass:UIPanGestureRecognizer.class]) continue;
            if (observe) [g addTarget:ControllCenterPlusSliderObserver.class action:@selector(pan:)];
            else [g removeTarget:ControllCenterPlusSliderObserver.class action:@selector(pan:)];
        }
        objc_setAssociatedObject(slider,&registered,observe?@YES:nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    // Attaching a gesture or toggling glyphs can synchronously re-enter layout.
    objc_setAssociatedObject(slider,&updateKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    @try {
        // UIKit can assign the frame before the module has a responder chain.
        // Repair the initial layout only inside a correctly sized compact host.
        if (CCFlag(p,CCPSquareEnabled) && continuous(slider) && !expandedSlider(slider) &&
            !CCPGroupedView(slider) && !CCPSquareFits(slider.bounds.size.width,slider.bounds.size.height)) {
            CGRect corrected=sliderRect(slider,slider.frame);
            if (CCPSquareFits(corrected.size.width,corrected.size.height) && !CGRectEqualToRect(slider.frame,corrected))
                slider.frame=corrected;
        } else if (horizontal && continuous(slider) &&
            slider.bounds.size.height>slider.bounds.size.width && !expandedSlider(slider)) {
            CGRect corrected=sliderRect(slider,slider.frame);
            if (corrected.size.width>corrected.size.height && !CGRectEqualToRect(slider.frame,corrected))
                slider.frame=corrected;
        }
        if (known) CCStyleSlider(slider);
        applySlider(slider,p,kind==CCModuleBrightness);
        if (known) {
            registerVideoTarget(slider,kind);
        }
    } @finally { objc_setAssociatedObject(slider,&updateKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
}
static BOOL continuous(UIView *v) {
    return [v isKindOfClass:objc_lookUpClass("CCUIContinuousSliderView")] ||
           [v isKindOfClass:objc_lookUpClass("MRUContinuousSliderView")];
}
// The enclosing panel traversal will update each track. For wrapper routing
// alone, stop as soon as one real descendant is found, even on dual outputs.
static BOOL wrapperHasTrack119(UIView *v,unsigned depth) {
    if (!depth) return NO;
    for (UIView *child in v.subviews)
        if (continuous(child) || wrapperHasTrack119(child,depth-1)) return YES;
    return NO;
}
static void updateVolumeWrapper(UIView *v,BOOL updateChildren) {
    // Some releases wrap primary and secondary controls in a separate host.
    __block BOOL found=NO;
    if (!updateChildren) found=wrapperHasTrack119(v,6);
    else CCVisit(v,6,^(UIView *child){
        if (child!=v && continuous(child)) {
            found=YES;
            update(child);
        }
    });
    if (!found && CCNamed(v,@"MediaControlsVolumeSliderView")) update(v);
    // A few releases draw the slider inside an opaque MRU view. Keep the
    // wrapper as a video-only candidate until a real track materializes.
    if (CCNamed(v,@"MRUVolumeView")) {
        if (found || !v.window) CCVSliderRemoved(v);
        else if (role(v)==CCModuleVolume) CCVSliderLayout(v,NO,YES);
    }
}
// Cache only class-name decisions within one synchronous CCVisit. A view
// can move between windows or change role, so never cache its membership.
typedef struct {
    __unsafe_unretained Class type;
    BOOL wrapper,layout;
} CCSliderClass119;
static CCSliderClass119 classifySlider119(CCSliderClass119 *table,Class type,BOOL invalidate) {
    uintptr_t hash=(uintptr_t)(__bridge void *)type;
    CCSliderClass119 *entry=table+(((hash>>4)^(hash>>11))&63);
    if (entry->type!=type) {
        NSString *name=NSStringFromClass(type);
        entry->type=type;
        entry->wrapper=[name containsString:@"MediaControlsVolumeSliderView"] ||
                       [name containsString:@"MRUVolumeView"];
        entry->layout=invalidate && ([name containsString:@"CCUI"] ||
                       [name containsString:@"FCUI"] || [name containsString:@"MRU"]);
    }
    return *entry;
}
// A settings refresh used to walk the entire panel for invalidation,
// then revisit it for theme and slider updates, including live tracks
// already refreshed separately. Keep the separate pass only for tracks
// outside the visited tree (MediaRemoteUI, or a temporarily detached view).
static void visitSliders(UIView *root,BOOL refresh,BOOL invalidateLayout) {
    // A master switch change goes through the full restoration path, even
    // for detached tracks. A previously themed, suspended module can also
    // need restoration when it reappears after the switch was turned off.
    BOOL themes=CCThemeMayRefresh119();
    if (!refresh && !themes && !CCActive()) return;
    NSMutableArray<UIView *> *remaining=refresh?[liveSliders.allObjects mutableCopy]:nil;
    NSMutableArray<UIView *> *pending=refresh && root?[NSMutableArray array]:nil;
    for (UIView *v in remaining) {
        [v.superview setNeedsLayout];
        [v setNeedsLayout];
    }
    Class sliderClass=objc_lookUpClass("CCUIContinuousSliderView");
    Class mediaClass=objc_lookUpClass("MRUContinuousSliderView");
    CCSliderClass119 entries[64]={0};
    CCSliderClass119 *table=entries;
    CCVisit(root,24,^(UIView *v){
        CCSliderClass119 tag=classifySlider119(table,v.class,invalidateLayout);
        if (invalidateLayout && (v==root || tag.layout)) [v setNeedsLayout];
        if (themes) CCRefreshThemeView(v);
        BOOL track=[v isKindOfClass:sliderClass] || [v isKindOfClass:mediaClass];
        if (!track && !tag.wrapper) return;
        if (pending) {
            [remaining removeObjectIdenticalTo:v];
            [pending addObject:v];
        } else if (track) update(v);
        else updateVolumeWrapper(v,NO);
    });
    // During a refresh, finish theming child glyphs before updating their
    // sliders. A previously opaque volume wrapper may now contain a track.
    for (UIView *v in pending) {
        if (continuous(v) || ([liveSliders containsObject:v] && CCNamed(v,@"MediaControlsVolumeSliderView")))
            update(v);
        else updateVolumeWrapper(v,NO);
    }
    for (UIView *v in remaining) {
        if (themes) CCVisit(v,8,^(UIView *child){ CCRefreshThemeView(child); });
        update(v);
    }
    if (refresh) CCLevelThemeRefreshFaces();
}
// Presentation and layout register real tracks. A GIF completion needs
// only the affected tracks, without a second traversal of unrelated themes.
void CCPRefreshGIFSliders(unsigned mask) {
    if (!NSThread.isMainThread) return;
    for (UIView *v in liveSliders.allObjects) {
        if (!v.window) continue;
        CCModuleKind kind=role(v);
        if ((kind==CCModuleBrightness && (mask&(1u<<CCGIFBrightness))) ||
            (kind==CCModuleVolume && (mask&(1u<<CCGIFVolume)))) update(v);
    }
}
void CCUpdateSliders(UIView *root) {
    if (NSThread.isMainThread) visitSliders(root,!root,NO);
}
void CCRefreshPanelSliders(UIView *root,BOOL invalidateLayout) {
    if (NSThread.isMainThread) visitSliders(root,YES,invalidateLayout);
}

static BOOL horizontalExpansion(NSDictionary *p) {
    return (CCFlag(p,CCPSquareEnabled) || CCFlag(p,@"ccbSliderLandscapeEnabled")) && CCFlag(p,@"ccbSliderLandscapeMode");
}
static CGRect sliderRect(UIView *v,CGRect requested) {
    NSDictionary *p=CCActive();
    if (!NSThread.isMainThread || !p || !v.superview || CGRectIsEmpty(requested) ||
        !CGAffineTransformIsIdentity(v.transform)) return requested;
    BOOL squareEnabled=CCFlag(p,CCPSquareEnabled);
    if (!squareEnabled && !useHorizontal(v,p)) return requested;
    UIView *host=v.superview;
    if (role(v)==CCModuleOther) return requested;
    CGRect b=host.bounds;
    if (CGRectIsEmpty(b)) return requested;
    BOOL expanded=expandedSlider(v);
    if ((squareEnabled && !expanded)?squareSplit(host):multipleTracks(host)) return requested;
    if (squareEnabled && !expanded && !CCPGroupedView(v)) {
        if (CCPSquareFits(b.size.width,b.size.height) &&
            (CCNamed(host,@"MRUVolumeView") || CCInside(v,@"CCUIContentModule"))) return b;
        return requested;
    }
    if (expanded && !horizontalExpansion(p)) return requested;
    // Only fill a module-sized host. Never stretch a slider to a window.
    if (b.size.width>b.size.height && b.size.width<=360 && b.size.height<=160 &&
        (CCNamed(host,@"MRUVolumeView") || CCInside(v,@"CCUIContentModule"))) return b;
    // Older hosts have no preferredExpandedContentWidth override.
    if (expanded && requested.size.height>=200 && b.size.width>=220 && b.size.height>=110) {
        CCRect track=CCExpandedTrack(CGRectGetMidX(requested),CGRectGetMidY(requested),b.size.width,b.size.height);
        CGRect target=CCSliderRect(track);
        if (CGRectContainsRect(b,target)) return target;
    }
    return requested;
}
// Set the expanded size on each module controller so its content, mask,
// hit testing and the track agree before the transition starts.
static CGFloat preferred(UIViewController *vc,CGFloat stock,BOOL width) {
    if (!NSThread.isMainThread || !horizontalExpansion(CCActive()) || multipleTracks(vc.viewIfLoaded)) return stock;
    CGSize screen=vc.viewIfLoaded.window.bounds.size;
    if (screen.width<=0 || screen.height<=0) screen=UIScreen.mainScreen.bounds.size;
    CGFloat shortSide=MIN(screen.width,screen.height);
    return round(width?CCWideTrackWidth(shortSide):CCWideTrackHeight(shortSide));
}
#define DIMENSION(fn,width) \
static CGFloat (*fn##Original)(UIViewController *,SEL); \
static CGFloat fn(UIViewController *vc,SEL s) { return preferred(vc,fn##Original(vc,s),width); }
DIMENSION(displayWidth,YES)
DIMENSION(displayHeight,NO)
DIMENSION(volumeWidth,YES)
DIMENSION(volumeHeight,NO)
#undef DIMENSION

static void (*sliderLayoutOriginal)(UIView *,SEL);
static void sliderLayout(UIView *v,SEL cmd) { sliderLayoutOriginal(v,cmd); update(v); }
static NSArray *(*blockingGesturesOriginal)(UIView *,SEL);
static NSArray *blockingGestures(UIView *v,SEL cmd) {
    return CCWideBlockingGestures(v,blockingGesturesOriginal(v,cmd));
}
// On iOS 17 a hardware-button or external level update can bypass
// layoutSubviews and go straight to the elastic content layout.
static void (*elasticLayoutOriginal)(UIView *,SEL);
static void elasticLayout(UIView *v,SEL cmd) {
    elasticLayoutOriginal(v,cmd);
    if (CCVHoldVolumeArtwork(v)) return;
    CCVVolumeValueChanged(v);
    if (CCHasWideTrack(v) && !CCWideIsTracking(v)) CCWideValueChanged(v,levelForSlider(v,CCModuleOther));
    if (!objc_getAssociatedObject(v,&updateKey) &&
        (objc_getAssociatedObject(v,&artworkKey) || [objc_getAssociatedObject(v,&textKey) square]))
        update(v);
}
static void (*setAnimatedValueOriginal)(UIControl *,SEL,float,BOOL);
static void setAnimatedValue(UIControl *v,SEL cmd,float value,BOOL animated) {
    setAnimatedValueOriginal(v,cmd,value,animated);
    [ControllCenterPlusSliderObserver changed:v];
}
static BOOL (*isEditingOriginal)(UIView *,SEL);
static BOOL isEditing(UIView *v,SEL cmd) {
    return CCWideIsTracking(v) || isEditingOriginal(v,cmd);
}
static void (*mediaLayoutOriginal)(UIView *,SEL);
static void mediaLayout(UIView *v,SEL cmd) { mediaLayoutOriginal(v,cmd); update(v); }
static void (*sliderMovedOriginal)(UIView *,SEL);
static void sliderMoved(UIView *v,SEL cmd) { sliderMovedOriginal(v,cmd); update(v); }
static void (*volumeLayoutOriginal)(UIView *,SEL);
static void volumeLayout(UIView *v,SEL cmd) { volumeLayoutOriginal(v,cmd); updateVolumeWrapper(v,YES); }
static void (*mediaHostLayoutOriginal)(UIView *,SEL);
static void mediaHostLayout(UIView *v,SEL cmd) { mediaHostLayoutOriginal(v,cmd); updateVolumeWrapper(v,YES); }
static void (*setSliderFrameOriginal)(UIView *,SEL,CGRect);
static void setSliderFrame(UIView *v,SEL cmd,CGRect r) { setSliderFrameOriginal(v,cmd,sliderRect(v,r)); }
static void (*setMediaFrameOriginal)(UIView *,SEL,CGRect);
static void setMediaFrame(UIView *v,SEL cmd,CGRect r) { setMediaFrameOriginal(v,cmd,sliderRect(v,r)); }
static void (*setSliderValueOriginal)(UIControl *,SEL,float);
static void setSliderValue(UIControl *v,SEL cmd,float value) {
    setSliderValueOriginal(v,cmd,value);
    [ControllCenterPlusSliderObserver changed:v];
}
static void (*setMediaValueOriginal)(UIControl *,SEL,float);
static void setMediaValue(UIControl *v,SEL cmd,float value) {
    setMediaValueOriginal(v,cmd,value);
    [ControllCenterPlusSliderObserver changed:v];
}
static void (*beginExpansionOriginal)(UIView *,SEL,BOOL,BOOL);
static void beginExpansion(UIView *v,SEL cmd,BOOL expand,BOOL force) {
    if (expand) CCPGlowZoom(v,YES);
    CCVContentTransition(v,expand,NO);
    objc_setAssociatedObject(v,&expansionKey,@(expand),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    BOOL split=CCPSplitTransition(v,expand,NO);
    // This connectivity host has no sliders. Avoid walking every radio
    // subview and testing its theme twice on each direction change.
    if (!split && expand && CCActive()) CCUpdateSliders(v);
    beginExpansionOriginal(v,cmd,expand,force);
    if (split) CCPSplitCommitTransition(v,expand);
    else if (!expand && CCActive()) CCUpdateSliders(v);
}
static void (*endExpansionOriginal)(UIView *,SEL,BOOL);
static void endExpansion(UIView *v,SEL cmd,BOOL expand) {
    endExpansionOriginal(v,cmd,expand);
    CCVContentTransition(v,expand,YES);
    BOOL split=CCPSplitTransition(v,expand,YES);
    if (!expand) CCPGlowZoom(v,NO);
    objc_setAssociatedObject(v,&expansionKey,@(expand),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!split && CCActive()) CCUpdateSliders(v);
}
static BOOL arguments(const char *cls,const char *sel,const char *types) {
    Class target=objc_lookUpClass(cls);
    if (!target) return NO;
    Method m=class_getInstanceMethod(target,sel_registerName(sel));
    if (!m || method_getNumberOfArguments(m)!=strlen(types)+2) return NO;
    for (unsigned i=0;types[i];i++) {
        char arg[16]={0}; method_getArgumentType(m,i+2,arg,sizeof(arg));
        if (arg[0]!=types[i] && !(types[i]=='B' && arg[0]=='c')) return NO;
    }
    return YES;
}
static BOOL mediaOverrides(const char *selector) {
    Class cls=objc_lookUpClass("MRUContinuousSliderView");
    Class base=objc_lookUpClass("CCUIContinuousSliderView");
    SEL s=sel_registerName(selector);
    return cls && (!base || class_getInstanceMethod(cls,s)!=class_getInstanceMethod(base,s));
}
// Do not change just one dimension on hosts with a different private API.
static BOOL canResize(const char *name) {
    Class cls=objc_lookUpClass(name);
    if (!cls) return NO;
    const char *selectors[]={"preferredExpandedContentWidth","preferredExpandedContentHeight"};
    for (unsigned i=0;i<2;i++) {
        Method m=class_getInstanceMethod(cls,sel_registerName(selectors[i]));
        if (!m || method_getNumberOfArguments(m)!=2) return NO;
        char type[32]={0};
        method_getReturnType(m,type,sizeof(type));
        if (strcmp(type,@encode(CGFloat))) return NO;
    }
    return YES;
}
void CCInstallSliders(void) {
    const char *container="CCUIContentModuleContentContainerView";
    if (arguments(container,"_transitionToExpandedMode:force:","BB"))
        HOOK(container,"_transitionToExpandedMode:force:",'v',beginExpansion);
    if (arguments(container,"didEndTransitionToExpandedMode:","B"))
        HOOK(container,"didEndTransitionToExpandedMode:",'v',endExpansion);
    const char *display=objc_lookUpClass("CCUIDisplayModuleViewController")?
        "CCUIDisplayModuleViewController":"CCUIBrightnessModuleViewController";
    if (canResize(display)) {
        HOOK(display,"preferredExpandedContentWidth",'d',displayWidth);
        HOOK(display,"preferredExpandedContentHeight",'d',displayHeight);
    }
    const char *volume=objc_lookUpClass("MRUVolumeViewController")?
        "MRUVolumeViewController":"CCUIVolumeModuleViewController";
    if (canResize(volume)) {
        HOOK(volume,"preferredExpandedContentWidth",'d',volumeWidth);
        HOOK(volume,"preferredExpandedContentHeight",'d',volumeHeight);
    }
    HOOK("CCUIContinuousSliderView","glyphCenter",'{',glyphCenter);
    HOOK("CCUIContinuousSliderView","layoutSubviews",'v',sliderLayout);
    HOOK("CCUIContinuousSliderView","topLevelBlockingGestureRecognizers",'@',blockingGestures);
    HOOK("CCUIContinuousSliderView","layoutElasticContentViews",'v',elasticLayout);
    HOOK("CCUIContinuousSliderView","isEditingValue",'B',isEditing);
    if (arguments("CCUIContinuousSliderView","setValue:animated:","fB"))
        HOOK("CCUIContinuousSliderView","setValue:animated:",'v',setAnimatedValue);
    HOOK("CCUIContinuousSliderView","didMoveToWindow",'v',sliderMoved);
    HOOK("CCUIContinuousSliderView","setFrame:",'v',setSliderFrame);
    if (arguments("CCUIContinuousSliderView","setValue:","f"))
        HOOK("CCUIContinuousSliderView","setValue:",'v',setSliderValue);
    // MRUContinuousSliderView inherits frame and value handling on iOS 16.
    // Only intercept its own overrides or an independent implementation.
    if (mediaOverrides("layoutSubviews"))
        HOOK("MRUContinuousSliderView","layoutSubviews",'v',mediaLayout);
    if (mediaOverrides("setFrame:"))
        HOOK("MRUContinuousSliderView","setFrame:",'v',setMediaFrame);
    if (mediaOverrides("setValue:") && arguments("MRUContinuousSliderView","setValue:","f"))
        HOOK("MRUContinuousSliderView","setValue:",'v',setMediaValue);
    HOOK("MRUVolumeView","layoutSubviews",'v',mediaHostLayout);
    HOOK("MediaControlsVolumeSliderView","layoutSubviews",'v',volumeLayout);
}
