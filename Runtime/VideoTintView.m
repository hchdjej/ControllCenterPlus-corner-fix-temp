#import "PowerSync.h"
#import "VideoTintView.h"

// No reader, gesture, timer or touchable view. The surface owns its tint
// objects. Keep only weak references to the system controls they decorate.
static NSString *const plateKey=@"com.saoqiang.controllcenter.tint.plate35";
static const UIControlEvents tintEvents=UIControlEventValueChanged|UIControlEventTouchUpInside|UIControlEventPrimaryActionTriggered;

@interface CCVMark : NSObject
@property(nonatomic,weak) UIView *target,*muted;
@property(nonatomic,strong) CALayer *white,*blank;
@property(nonatomic) BOOL ready,expanded;
- (void)clear;
- (void)releasePlate;
- (void)changed:(UIControl *)sender;
@end
@implementation CCVMark
- (void)changed:(UIControl *)sender {
    if (sender==_target) CCVTintControlChanged();
}
- (void)releasePlate {
    UIView *v=_muted;
    if (!v) return;
    [v.layer removeAnimationForKey:plateKey];
    if (_blank && v.layer.mask==_blank) v.layer.mask=nil;
    _muted=nil;
}
- (void)clear {
    if ([_target isKindOfClass:UIControl.class])
        [(UIControl *)_target removeTarget:self action:@selector(changed:) forControlEvents:tintEvents];
    [self releasePlate];
    [_white removeAnimationForKey:@"CCPVideoTintFade"];
    [_white removeFromSuperlayer];
    _white=nil;_ready=NO;
    _target=nil;
}
- (void)dealloc { [self clear]; }
@end

static BOOL flag(id v,NSString *key) {
    if (![v respondsToSelector:NSSelectorFromString(key)]) return NO;
    id value=CCField(v,key);
    return [value isKindOfClass:NSNumber.class] && [value boolValue];
}
static UIView *part(UIView *v,NSString *key) {
    if (![v respondsToSelector:NSSelectorFromString(key)] &&
        !class_getInstanceVariable(v.class,[@"_" stringByAppendingString:key].UTF8String)) return nil;
    id item=CCField(v,key);
    return [item isKindOfClass:UIView.class] && item!=v && [item isDescendantOfView:v]?item:nil;
}
static BOOL selected(UIView *v,int slot) {
    if (!v) return NO;
    if ((slot==4 || [v isKindOfClass:UIControl.class]) &&
        (v.accessibilityTraits&UIAccessibilityTraitSelected)) return YES;
    if ([v isKindOfClass:UIControl.class] && ((UIControl *)v).selected) return YES;
    if ([v isKindOfClass:UITableViewCell.class] && ((UITableViewCell *)v).selected) return YES;
    if ([v isKindOfClass:UICollectionViewCell.class] && ((UICollectionViewCell *)v).selected) return YES;
    if (flag(v,@"isOn") || flag(v,@"isActive") || flag(v,@"isSelected")) return YES;
    if (slot==4) {
        if (flag(part(v,@"button"),@"isSelected") || flag(part(v,@"activityButton"),@"isSelected")) return YES;
        for (UIView *child in v.subviews)
            if (CCNamed(child,@"RoundButton") && flag(child,@"isSelected")) return YES;
        // A shared Focus controller must not activate all its rows.
        return NO;
    }
    UIViewController *controller=CCController(v,@"ModuleViewController");
    if (flag(controller,@"isSelected") || flag(controller,@"isOn")) return YES;
    NSString *state=nil;
    switch (slot) {
        case 9: state=@"isRecording";break;
        case 10: state=@"isListening";break;
        case 11: state=@"isTorchOn";break;
        case 13: state=@"isRunning";break;
        case 14: state=@"isMirroring";break;
        default: return NO;
    }
    if (flag(v,state) || flag(controller,state)) return YES;
    if (slot==11) return flag(v,@"isFlashlightOn") || flag(controller,@"isFlashlightOn");
    if (slot==13) return flag(v,@"isTimerRunning") || flag(controller,@"isTimerRunning");
    return NO;
}
// A cached control can still be attached while its old wrapper is hidden.
BOOL CCVTintVisibleIn(UIView *view,UIView *root) {
    if (!root || !root.window) return NO;
    for (UIView *p=view;p;p=p.superview) {
        if (p.hidden || p.alpha<=.001 || !p.window) return NO;
        if (p==root) return YES;
    }
    return NO;
}
static BOOL excluded(UIView *v) {
    return [v isKindOfClass:UISlider.class] || CCNamed(v,@"ContinuousSlider") ||
        CCNamed(v,@"AddActivity") || CCNamed(v,@"AddFocus") || CCNamed(v,@"MoreButton") ||
        CCNamed(v,@"CloseButton") || CCNamed(v,@"Disclosure") ||
        CCNamed(v,@"SegmentedControl") || CCNamed(v,@"Stepper") || CCNamed(v,@"TextField");
}
// Prefer the actual module button. For renamed classes, accept only a large
// control in the matched compact tile, never an arbitrary child of a sheet.
static int rankButton(UIView *v,int slot,CGSize tile,BOOL expanded) {
    if ([v isKindOfClass:objc_lookUpClass("CCUIButtonModuleView")]) return 5;
    if (slot==4 && CCNamed(v,@"ActivityControl")) return 5;
    if (![v isKindOfClass:UIControl.class]) return 0;
    if (slot==4 && CCNamed(v,@"CCUIRoundButton")) return 4;
    if (CCNamed(v,@"Toggle") || CCNamed(v,@"ModuleButton") || CCNamed(v,@"Flashlight") ||
        CCNamed(v,@"ScreenRecording") || CCNamed(v,@"Mirroring")) return 4;
    CGSize b=v.bounds.size;
    if (expanded || tile.width<=0 || tile.height<=0 ||
        b.width<tile.width*.65 || b.height<tile.height*.55 ||
        b.width>tile.width*1.2 || b.height>tile.height*1.2) return 0;
    if ([v respondsToSelector:@selector(isOn)] || part(v,@"highlightedBackgroundView")) return 3;
    return 2;
}
static void findButton(UIView *v,int slot,CGSize tile,BOOL expanded,int depth,int *budget,
                       UIView *__strong *best,int *score) {
    if (!v || depth<0 || --*budget<0 || !v.window || v.hidden || v.alpha<=.001 ||
        [v isKindOfClass:UILabel.class] || [v isKindOfClass:UIImageView.class] || excluded(v)) return;
    int rank=rankButton(v,slot,tile,expanded);
    if (rank && rank>=*score) {*best=v;*score=rank;}
    if (rank==5) return;
    for (UIView *child in v.subviews) {
        findButton(child,slot,tile,expanded,depth-1,budget,best,score);
        if (*budget<=0) break;
    }
}
static BOOL decorative(UIView *v,int depth) {
    if (depth<0 || [v isKindOfClass:UIControl.class] || [v isKindOfClass:UILabel.class] ||
        [v isKindOfClass:UIImageView.class] || CCNamed(v,@"Glyph") || CCNamed(v,@"Package")) return NO;
    for (UIView *child in v.subviews) if (!decorative(child,depth-1)) return NO;
    return YES;
}
static void setWhite(CCVMark *mark,float alpha,BOOL animate) {
    CALayer *layer=mark.white;
    if (!layer || layer.opacity==alpha) return;
    CALayer *sample=layer.presentationLayer;
    float start=sample?sample.opacity:layer.opacity;
    layer.opacity=alpha;
    if (animate && !UIAccessibilityIsReduceMotionEnabled() && fabsf(start-alpha)>.001f) {
        CABasicAnimation *fade=[CABasicAnimation animationWithKeyPath:@"opacity"];
        fade.fromValue=@(start);fade.toValue=@(alpha);fade.duration=.17;
        fade.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        [layer addAnimation:fade forKey:@"CCPVideoTintFade"];
    } else [layer removeAnimationForKey:@"CCPVideoTintFade"];
}
static void paint(CCVMark *mark,UIView *target,CALayer *video,int slot,BOOL expanded) {
    BOOL power=slot==CCPPowerSlot;
    BOOL on=CCPPowerHighlight(slot,power && CCPPowerDisplayOn(),
                             !power && selected(target,slot));
    if (mark.target!=target) {
        [mark clear];mark.target=target;
        if (!power && [target isKindOfClass:UIControl.class])
            [(UIControl *)target addTarget:mark action:@selector(changed:) forControlEvents:tintEvents];
    }
    CALayer *host=video;
    BOOL animate=mark.ready && mark.expanded==expanded &&
        (!mark.white || mark.white.superlayer==host);
    mark.ready=YES;mark.expanded=expanded;
    UIView *fill=part(target,@"highlightedBackgroundView");
    if (!fill) fill=part(target,@"selectedBackgroundView");
    if (fill && (fill.superview!=target || !decorative(fill,5) ||
        fill.bounds.size.width<target.bounds.size.width*.65 ||
        fill.bounds.size.height<target.bounds.size.height*.55)) fill=nil;
    // Keep the original model opacity and the theme's mask intact. A stopped
    // zero-opacity animation hides only a dedicated background while the
    // video supplies its own highlight. Cleanup removes our key exclusively.
    if (mark.muted!=fill) [mark releasePlate];
    if (fill && (on || mark.muted==fill)) {
        CALayer *mask=fill.layer.mask;
        if (mask && mask!=mark.blank) {
            if (![fill.layer animationForKey:plateKey]) {
                CABasicAnimation *mute=[CABasicAnimation animationWithKeyPath:@"opacity"];
                mute.fromValue=@(0.f);mute.toValue=@(0.f);mute.duration=1;
                mute.speed=0;mute.timeOffset=.5;
                [fill.layer addAnimation:mute forKey:plateKey];
            }
        } else if (!mask) {
            [fill.layer removeAnimationForKey:plateKey];
            if (!mark.blank) {
                mark.blank=[CALayer layer];
                mark.blank.name=@"CCPVideoPlateMask";
            }
            mark.blank.frame=fill.bounds;fill.layer.mask=mark.blank;
        }
        mark.muted=fill;
    }
    float alpha=CCVTintSelection(slot,YES,on,expanded);
    if (!alpha) {
        setWhite(mark,0,animate);
        return;
    }
    if (!mark.white) {
        mark.white=[CALayer layer];mark.white.name=@"CCPVideoSelection";
        mark.white.opacity=0;mark.white.backgroundColor=UIColor.whiteColor.CGColor;
        mark.white.cornerCurve=kCACornerCurveContinuous;
    }
    CALayer *layer=mark.white;
    if (layer.superlayer!=host) {
        [layer removeFromSuperlayer];
        [host addSublayer:layer];
    }
    CGRect rect=host.bounds;
    CGFloat r=0;
    if (fill && fill.window && fill.layer.superlayer && video.superlayer) {
        CGRect mapped=[fill.layer convertRect:fill.layer.bounds toLayer:video];
        CGRect fit=CGRectIntersection(mapped,rect);
        if (!CGRectIsEmpty(fit) && fit.size.width>=rect.size.width*.65 &&
            fit.size.height>=rect.size.height*.55) {
            rect=fit;r=fill.layer.cornerRadius;
        }
    }
    if (!CGRectEqualToRect(layer.frame,rect)) layer.frame=rect;
    if (layer.cornerRadius!=r) layer.cornerRadius=r;
    setWhite(mark,alpha,animate);
}
@implementation CCVTileTint {
    NSMutableArray<CCVMark *> *_marks;
    __weak UIView *_button;
}
- (void)clear {
    for (CCVMark *m in _marks) [m clear];
    [_marks removeAllObjects];_button=nil;
}
- (CCVMark *)at:(NSUInteger)i {
    if (!_marks) _marks=[NSMutableArray array];
    if (_marks.count<=i) [_marks addObject:[CCVMark new]];
    return _marks[i];
}
- (void)applyTo:(UIView *)content video:(CALayer *)video slot:(int)slot expanded:(BOOL)expanded {
    if (slot==1 || !video || !CCVTintVisibleIn(content,content)) { [self clear];return; }
    UIView *button=_button;
    if (slot==4 && expanded) button=content;
    else if (!CCVTintVisibleIn(button,content) || button==content ||
             ![button isKindOfClass:objc_lookUpClass("CCUIButtonModuleView")] ||
             _marks.lastObject.expanded!=expanded) {
        int budget=160,score=0;
        button=nil;
        findButton(content,slot,content.bounds.size,expanded,14,&budget,&button,&score);
    }
    _button=button;
    paint([self at:0],button ?: content,video,slot,expanded);
}
@end
