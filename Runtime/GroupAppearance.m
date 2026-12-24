#import "AnimationRate93.h"
#import "StackSeam.h"
#import "GroupAppearance.h"
#import "VideoBackdrop.h"
#import "StackMotion.h"

// Only the three tints are ours. Keep weak links to native views, which
// can disappear independently when Control Center replaces a module.
@interface CCPRowSurface : NSObject {
@public
    __weak UIView *tile;
    __weak UIView *host;
    __weak UIView *wrapper[2];
    CALayer *base;
    CCPRowMotion motion;
    BOOL adjusted[2];
}
@end
@implementation CCPRowSurface
@end
static CCPRowSurface *rows[3];
static char recenteredKey;
static unsigned deferred;
// Measure only during an opening/closing animation. Never move, clip, or
// retime native controls. Two passive layers live below the row contents.
static CADisplayLink *seamClock;
static CALayer *bridges[2];
static CFTimeInterval seamEnd;
static void clearBridges(void) {
    for (int i=0;i<2;i++) {
        [bridges[i] removeFromSuperlayer];bridges[i]=nil;
    }
}
void CCPStopSeams(void) {
    [seamClock invalidate];seamClock=nil;clearBridges();
}
@interface CCPSeamSampler : NSObject
@end
@implementation CCPSeamSampler
+ (void)sample:(CADisplayLink *)link {
    if (link!=seamClock) return;
    if (CCFlag(CCActive(),@"ccbHideModuleBackground") || CACurrentMediaTime()>=seamEnd || !rows[0] || !rows[1] || !rows[2]) {
        CCPStopSeams();return;
    }
    UIView *grid=rows[0]->tile.superview;
    CALayer *parent=grid.layer;
    if (!grid.window || grid.window.hidden || !parent || grid.hidden) {clearBridges();return;}
    CGFloat scale=grid.window.screen.scale;
    CCPSeamRect r[3];
    float opacity[3];
    for (int i=0;i<3;i++) {
        UIView *tile=rows[i]->tile,*host=rows[i]->host;
        if (!host || tile.superview!=grid || tile.hidden || host.hidden || ![host isDescendantOfView:tile]) {
            clearBridges();return;
        }
        CALayer *p=host.layer.presentationLayer;
        if (!p) {clearBridges();return;}
        CALayer *ancestor=p;
        float alpha=1;
        for (int depth=0;ancestor && ancestor.modelLayer!=parent && depth<18;depth++,ancestor=ancestor.superlayer) {
            CATransform3D transform=ancestor.transform;
            if (ancestor.hidden || !CATransform3DIsAffine(transform) ||
                fabs(transform.m12)>.001 || fabs(transform.m21)>.001) {
                clearBridges();return;
            }
            alpha*=ancestor.opacity;
        }
        if (!ancestor || ancestor.modelLayer!=parent || alpha<.01) {clearBridges();return;}
        CGRect b=[p convertRect:p.bounds toLayer:ancestor];
        r[i]=(CCPSeamRect){b.origin.x,b.origin.y,b.size.width,b.size.height};
        opacity[i]=alpha;
    }
    // Still sample both joins at native cadence. Most frames have no gap
    // or round to the same physical pixels, so skip redundant layer writes.
    BOOL changed=NO;
    for (int i=0;i<2;i++) {
        CCPSeamRect gap=CCPJoinGap(r[i],r[i+1],scale);
        CALayer *strip=bridges[i];
        if (gap.h<=0 && (!strip || strip.hidden)) continue;
        // Round outwards vertically, behind the native rows. Avoid a hairline
        // on fractional pixels without changing the touch rectangles.
        CCPSeamRect aligned=CCPPixelBridge(gap,scale);
        CGRect box=CGRectMake(aligned.x,aligned.y,aligned.w,aligned.h);
        float amount=.19f*fminf(opacity[i],opacity[i+1]);
        if (gap.h>0 && strip && !strip.hidden && strip.superlayer==parent &&
            strip.opacity==amount && CGRectEqualToRect(strip.frame,box)) continue;
        if (!changed) {
            [CATransaction begin];[CATransaction setDisableActions:YES];
            changed=YES;
        }
        if (gap.h<=0) {strip.hidden=YES;continue;}
        if (!strip) {
            strip=[CALayer layer];
            strip.name=@"CCPGroupJoin";
            strip.backgroundColor=UIColor.blackColor.CGColor;
            bridges[i]=strip;
        }
        if (strip.superlayer!=parent) [parent insertSublayer:strip atIndex:0];
        if (!CGRectEqualToRect(strip.frame,box)) strip.frame=box;
        if (strip.opacity!=amount) strip.opacity=amount;
        if (strip.hidden) strip.hidden=NO;
    }
    if (changed) [CATransaction commit];
}
@end
void CCPStartSeams(void) {
    if (CCFlag(CCActive(),@"ccbHideModuleBackground")) return;
    if (!NSThread.isMainThread || !rows[0] || !rows[1] || !rows[2] ||
        UIAccessibilityIsReduceMotionEnabled() ||
        NSProcessInfo.processInfo.thermalState>=NSProcessInfoThermalStateSerious) return;
    seamEnd=CACurrentMediaTime()+.85;
    if (seamClock) return;
    seamClock=[CADisplayLink displayLinkWithTarget:CCPSeamSampler.class selector:@selector(sample:)];
    CCPTransitionRate114(seamClock,rows[0]->tile.window.screen,NO);
    [seamClock addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
}


static BOOL matchesTile(UIView *v,UIView *tile) {
    return v && v!=tile && [v isDescendantOfView:tile] &&
        CCPTracksRow(tile.bounds.size.width,tile.bounds.size.height,v.bounds.size.width,v.bounds.size.height);
}
static UIView *animationView(UIView *tile,SEL selector) {
    if (![tile respondsToSelector:selector]) return nil;
    Method m=class_getInstanceMethod(tile.class,selector);
    const char *signature=m?method_getTypeEncoding(m):NULL;
    if (!signature || signature[0]!='@' || method_getNumberOfArguments(m)!=2) return nil;
    id v=((id(*)(id,SEL))objc_msgSend)(tile,selector);
    return [v isKindOfClass:UIView.class] && matchesTile(v,tile)?v:nil;
}

// Read-only, shared with the wallpaper observer. Prefer the deepest
// matching wrapper so that the enclosing layer is sampled as well.
UIView *CCPAnimationHost(UIView *tile) {
    if (!tile) return nil;
    UIView *a=animationView(tile,sel_registerName("caAnimationContainerView"));
    UIView *b=animationView(tile,sel_registerName("c2AnimationContainerView"));
    if (!a || (b && [b isDescendantOfView:a])) return b;
    return a;
}

// Position and anchor move together. The resting frame, bounds, transform,
// hit region and the animation installed by the system stay untouched.
static void undoPivot(CCPRowSurface *s,int k) {
    if (!s || !s->adjusted[k]) return;
    s->adjusted[k]=NO;
    UIView *v=s->wrapper[k];
    CALayer *l=v.layer;
    if (!v || l.anchorPoint.x!=.5 || l.anchorPoint.y!=s->motion.anchor) return;
    CGPoint position=l.position;
    CGFloat shift=(l.anchorPoint.y-.5)*l.bounds.size.height;
    if (!CCPSystemRecentered(position.y-CGRectGetMidY(v.superview.bounds),shift))
        position.y-=shift;
    l.anchorPoint=CGPointMake(.5,.5);
    if (!CGPointEqualToPoint(l.position,position)) l.position=position;
}
static void clearRow(int i) {
    CCPRowSurface *s=rows[i];
    if (!s) return;
    clearBridges();
    for (int k=0;k<2;k++) undoPivot(s,k);
    [s->base removeFromSuperlayer];
    rows[i]=nil;
}
void CCPRemovePlate(void) {
    CCPStopSeams();
    deferred=0;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    for (int i=0;i<3;i++) clearRow(i);
    [CATransaction commit];
}
void CCPDetachRow(UIView *view,int row) {
    if (row<0 || row>=3 || !rows[row] || rows[row]->tile!=view) return;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    clearRow(row);
    [CATransaction commit];
}

// If a UIKit variant explicitly sets center during layout, relinquish the
// anchors on the whole path. Never fight it on subsequent layout passes.
void CCPCheckRowCenter(UIView *view,int row) {
    if (row<0 || row>=3) return;
    CCPRowSurface *s=rows[row];
    if (!s || s->tile!=view) return;
    for (int k=0;k<2;k++) {
        if (!s->adjusted[k]) continue;
        UIView *v=s->wrapper[k];
        if (!v) continue;
        if (v.layer.anchorPoint.y==s->motion.anchor && v.layer.anchorPoint.x==.5 &&
            !CCPSystemRecentered(v.layer.position.y-CGRectGetMidY(v.superview.bounds),s->motion.offset)) continue;
        objc_setAssociatedObject(v,&recenteredKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [CATransaction begin]; [CATransaction setDisableActions:YES];
        for (int i=0;i<3;i++) undoPivot(rows[i],k);
        [CATransaction commit];
    }
}

static BOOL eligible(UIView *v) {
    if (!v || !v.superview || !v.translatesAutoresizingMaskIntoConstraints || [v isKindOfClass:UIControl.class] ||
        objc_getAssociatedObject(v,&recenteredKey)) return NO;
    CALayer *l=v.layer;
    CGRect b=v.superview.bounds;
    return CCPTracksRow(b.size.width,b.size.height,l.bounds.size.width,l.bounds.size.height) &&
        CCPMaySharePivot(CATransform3DIsIdentity(l.transform),l.anchorPoint.x,l.anchorPoint.y,
                         l.position.x-CGRectGetMidX(b),l.position.y-CGRectGetMidY(b));
}
static void alignWrappers(int k) {
    unsigned mask=0;
    deferred&=~(1u<<k);
    for (int i=0;i<3;i++) {
        CCPRowSurface *s=rows[i];
        UIView *v=s->wrapper[k];
        // A first presentation may arrive with a transform already in
        // flight. Retry only at didAppear, never poll the presentation layer.
        if (v && !s->adjusted[k] && !CATransform3DIsIdentity(v.layer.transform))
            deferred|=1u<<k;
        if (v && ((s->adjusted[k] && v.layer.anchorPoint.y==s->motion.anchor &&
                   v.layer.anchorPoint.x==.5) || eligible(v))) mask|=1u<<i;
    }
    if (!CCPHasAllPivots(mask)) {
        for (int i=0;i<3;i++) undoPivot(rows[i],k);
        return;
    }
    for (int i=0;i<3;i++) {
        CCPRowSurface *s=rows[i];
        if (s->adjusted[k] || fabs(s->motion.offset)<.001) continue;
        CALayer *l=s->wrapper[k].layer;
        CGPoint position=l.position;
        position.y+=(s->motion.anchor-.5)*l.bounds.size.height;
        l.anchorPoint=CGPointMake(.5,s->motion.anchor);
        l.position=position;
        s->adjusted[k]=YES;
    }
}

BOOL CCPRowReady(UIView *view,int row) {
    if (row<0 || row>=3 || !view || view.hidden) return NO;
    CCPRowSurface *s=rows[row];
    if (!s || s->tile!=view) return NO;
    UIView *host=s->host;
    for (int k=0;k<2;k++) {
        if (!s->adjusted[k]) continue;
        UIView *parent=s->wrapper[k];
        if (!parent || ![host isDescendantOfView:parent] || !matchesTile(parent,view)) return NO;
    }
    return matchesTile(host,view) && s->base.superlayer==host.layer &&
           CGRectEqualToRect(s->base.frame,host.bounds);
}

void CCPFinishRowMotion(void) {
    if (!deferred) return;
    for (int i=0;i<3;i++) if (!rows[i] || !CCPRowReady(rows[i]->tile,i)) return;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    for (int k=0;k<2;k++) if (deferred&(1u<<k)) alignWrappers(k);
    [CATransaction commit];
}

// Resolve a full-size descendant, never fall back to the stationary
// collection. The innermost wrapper inherits both interactive and CA
// transforms, clipping and opacity, even when the gesture reverses.
BOOL CCPPlaceRows(UIView *__strong *tiles,UIView *__strong *contents,CGRect area,CGFloat scale,CGFloat radius) {
    UIView *hosts[3]={nil};
    UIView *wrappers[3][2]={{nil}};
    CCPRowMotion plan[3];
    for (int i=0;i<3;i++) {
        UIView *v=tiles[i];
        plan[i]=CCPPlanMotion(area.size.width,area.size.height,scale,i,v.bounds.size.width,v.bounds.size.height,radius);
        if (!plan[i].valid || !v || v.hidden || CCExpanded(v)) return NO;
        wrappers[i][0]=animationView(v,sel_registerName("caAnimationContainerView"));
        wrappers[i][1]=animationView(v,sel_registerName("c2AnimationContainerView"));
        if (wrappers[i][0]==wrappers[i][1]) wrappers[i][1]=nil;
        // Prefer the native content that owns the material. It may fade
        // separately from both wrappers while the wallpaper is blurring.
        UIView *content=contents[i];
        UIView *host=matchesTile(content,v)?content:animationView(v,sel_registerName("containerView"));
        for (int k=0;k<2;k++) {
            UIView *wrapper=wrappers[i][k];
            if (!wrapper) continue;
            if (host==content && content) {
                if (![content isDescendantOfView:wrapper]) wrappers[i][k]=nil;
            } else if (!host || [wrapper isDescendantOfView:host]) host=wrapper;
            else if (![host isDescendantOfView:wrapper]) return NO;
        }
        if (!host || [host isKindOfClass:UIControl.class]) return NO;
        hosts[i]=host;
    }
    for (int i=0;i<3;i++) {
        CCPRowSurface *s=rows[i];
        if (s && (s->tile!=tiles[i] || s->host!=hosts[i] ||
                  s->motion.anchor!=plan[i].anchor || s->wrapper[0]!=wrappers[i][0] ||
                  s->wrapper[1]!=wrappers[i][1])) {
            clearRow(i); s=nil;
        }
        if (!s) {
            rows[i]=s=[CCPRowSurface new];
            s->tile=tiles[i]; s->host=hosts[i];
            for (int k=0;k<2;k++) s->wrapper[k]=wrappers[i][k];
            s->base=[CALayer layer];
            s->base.name=@"CCPGroupBase";
            s->base.backgroundColor=[UIColor colorWithWhite:0 alpha:.19].CGColor;
            s->base.cornerCurve=kCACornerCurveContinuous;
        }
        s->motion=plan[i];
        CALayer *base=s->base;
        base.hidden=CCFlag(CCActive(),@"ccbHideModuleBackground");
        UIView *host=hosts[i];
        if (base.superlayer!=host.layer) [host.layer insertSublayer:base atIndex:0];
        if (!CGRectEqualToRect(base.frame,host.bounds)) base.frame=host.bounds;
        if (base.maskedCorners!=plan[i].corners) base.maskedCorners=plan[i].corners;
        if (base.cornerRadius!=plan[i].radius) base.cornerRadius=plan[i].radius;
    }
    for (int k=0;k<2;k++) alignWrappers(k);
    return YES;
}

// Never resize the native highlight. UIKit can autosize it or detach the
// control before teardown. A saved CGRect cannot undo those mutations.
@interface CCPSelectionStyle : NSObject
@property(nonatomic,weak) UIView *host;
@property(nonatomic,strong) CALayer *clip,*stroke;
- (void)detach;
@end
@implementation CCPSelectionStyle
- (void)detach {
    CALayer *layer=_host.layer;
    if (_clip && layer.mask==_clip) layer.mask=nil;
    [_stroke removeFromSuperlayer];
    _host=nil;
}
- (void)dealloc { [self detach]; }
@end
static char selectionKey;
static NSHashTable<UIView *> *styledButtons;
void CCPReleaseSelection(UIView *button) {
    CCPSelectionStyle *s=objc_getAssociatedObject(button,&selectionKey);
    if (!s) return;
    [s detach];
    [styledButtons removeObject:button];
    objc_setAssociatedObject(button,&selectionKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
void CCPReleaseAllSelections(void) {
    for (UIView *button in styledButtons.allObjects) CCPReleaseSelection(button);
}
static UIView *highlight(UIView *button) {
    if (!class_getInstanceVariable(button.class,"_highlightedBackgroundView")) return nil;
    id v=CCField(button,@"_highlightedBackgroundView");
    return [v isKindOfClass:UIView.class] && [v superview]==button?v:nil;
}
void CCPDrawSelection(UIView *view,BOOL grouped) {
    if (![view isKindOfClass:UIControl.class] || ![view isKindOfClass:objc_lookUpClass("CCUIButtonModuleView")]) return;
    CCPSelectionStyle *s=objc_getAssociatedObject(view,&selectionKey);
    BOOL selected=grouped && [(UIControl *)view isSelected];
    if (!grouped || (!selected && !s)) { CCPReleaseSelection(view);return; }
    CGFloat scale=view.traitCollection.displayScale ?: 2;
    CCRect b=CCPInsetHighlight(view.bounds.size.width,view.bounds.size.height,scale);
    UIView *fill=highlight(view);
    // If UIKit replaces its material, relinquish our original layer first.
    // Only older variants with no separate highlight use a button clip.
    UIView *host=fill ?: view;
    if (s && (s.host!=host || host.layer.mask!=s.clip)) {
        CCPReleaseSelection(view);s=nil;
    }
    if (!b.width || (!selected && !s) || (host.layer.mask && host.layer.mask!=s.clip) ||
        (fill && (!CGAffineTransformIsIdentity(fill.transform) ||
         fill.bounds.size.width<view.bounds.size.width*.80))) {
        CCPReleaseSelection(view);return;
    }
    CGRect r=CGRectMake(view.bounds.origin.x+b.x,view.bounds.origin.y+b.y,b.width,b.height);
    if (fill) r=[view convertRect:r toView:fill];
    if (CGRectIsEmpty(r) || CGRectIsInfinite(r) || !isfinite(r.origin.x) || !isfinite(r.origin.y)) {
        CCPReleaseSelection(view);return;
    }
    if (!s) {
        s=[CCPSelectionStyle new];
        s.host=host;
        s.clip=[CALayer layer];
        s.clip.name=@"CCPGroupSelectionClip";
        s.clip.backgroundColor=UIColor.blackColor.CGColor;
        s.clip.cornerCurve=kCACornerCurveContinuous;
        host.layer.mask=s.clip;
        if (fill) {
            s.stroke=[CALayer layer];
            s.stroke.name=@"CCPGroupSelectionBorder";
            s.stroke.cornerCurve=kCACornerCurveContinuous;
            s.stroke.borderColor=UIColor.whiteColor.CGColor;
            [fill.layer addSublayer:s.stroke];
        }
        objc_setAssociatedObject(view,&selectionKey,s,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (!styledButtons) styledButtons=[NSHashTable weakObjectsHashTable];
        [styledButtons addObject:view];
    }
    // Keep the clip through the native fade. Only our border is removed
    // on deselection. Both disappear as soon as the row is ungrouped.
    CGFloat radius=r.size.height*.5;
    if (!CGRectEqualToRect(s.clip.frame,r)) s.clip.frame=r;
    if (s.clip.cornerRadius!=radius) s.clip.cornerRadius=radius;
    if (s.stroke) {
        if (!CGRectEqualToRect(s.stroke.frame,r)) s.stroke.frame=r;
        if (s.stroke.cornerRadius!=radius) s.stroke.cornerRadius=radius;
        CGFloat line=selected?1./scale:0;
        if (s.stroke.borderWidth!=line) s.stroke.borderWidth=line;
    }
}
static void (*updateSelectionOriginal)(UIView *,SEL);
static void updateSelection(UIView *button,SEL cmd) {
    updateSelectionOriginal(button,cmd);
    if (NSThread.isMainThread) {
        if (CCPGroupedView(button)) CCPGroupStyle(button);
        else if (objc_getAssociatedObject(button,&selectionKey)) {
            [CATransaction begin];[CATransaction setDisableActions:YES];
            CCPReleaseSelection(button);
            [CATransaction commit];
        }
    }
    CCVButtonLayout(button);
}
void CCPInstallStackSurface(void) {
    HOOK("CCUIButtonModuleView","_updateForStateChange",'v',updateSelection);
}

// Slice one continuous perimeter across the real, pixel-aligned rows.
// All slices use the same dimensions, clock and phase.
UIView *CCPGlowRow(UIView *tile,CGSize *size,CGFloat *top,CGFloat *radius) {
    int index=-1;
    CGFloat height=0,width=CGFLOAT_MAX,corner=CGFLOAT_MAX;
    for (int i=0;i<3;i++) {
        CCPRowSurface *s=rows[i];
        if (!s || !s->tile || !s->host || s->tile.hidden || s->host.hidden ||
            s->host.window!=tile.window || s->base.superlayer!=s->host.layer) return nil;
        if (!CGRectEqualToRect(s->base.frame,s->host.bounds)) return nil;
        width=MIN(width,s->host.bounds.size.width);
        if(i!=1)corner=MIN(corner,s->base.cornerRadius);
        if (s->tile==tile) {index=i;*top=height;}
        height+=s->host.bounds.size.height;
    }
    if (index<0) return nil;
    for(int i=0;i<3;i++) if(rows[i]->host.bounds.size.width-width>1.)return nil;
    *size=CGSizeMake(width,height);
    *radius=corner;
    return rows[index]->host;
}
