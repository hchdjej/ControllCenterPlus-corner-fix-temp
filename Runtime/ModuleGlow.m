#import "AnimationRate93.h"
#import "ModuleGlow.h"
#import "Glow.h"
#import "GroupAppearance.h"
#import "Split.h"
#import "GlowCell56.h"
#import "GlowContent111.h"

static __weak UIViewController *panel;
static __weak UIView *lastWindow,*zoomHost;
static __weak id sheet;
static NSHashTable<UIView *> *mounted,*spare;
static BOOL pending,dirty,expanded,suspended,usingGrid;
static BOOL windowLost,watching,heatLimited;
static CCGGate gate;
static double edge=1,travel122;
static __weak UIViewController *limitOwner;
static double ceiling=1;
static BOOL entryDriven,firstLayout;
static CADisplayLink *clock111;
static double until111,lateUntil122;
static BOOL closing111,legacyPull111;
static double native111,rawNative122=-1,rawGrid122=-1;
static BOOL live121,nativeMoved121,nativeZero121;
static BOOL gridZero122,tail122,waiting122,settling122,lit122;
static void stop111(void) {
    [clock111 invalidate];clock111=nil;
}
static BOOL partial122(void) {
    double p=usingGrid?rawGrid122:rawNative122;
    return p>.001 && p<.999;
}
static BOOL following111(void) {
    return gate.stage==CCGOpening || entryDriven || closing111 || tail122 || settling122 ||
        (gate.stage==CCGShown && (ceiling<1 || edge<1 || gate.alpha<1 || partial122() ||
            CCPGlowTracksClose122(panel)));
}
static BOOL blocked122(void) {
    return expanded || suspended || windowLost || nativeZero121 || gridZero122 ||
        CCPGlowBlocked122(panel) || gate.stage==CCGHidden || (gate.stage==CCGClosing && !tail122);
}
static BOOL canTrack122(void) {
    if (blocked122() || !watching || !panel || panel!=limitOwner) return NO;
    if (gate.stage==CCGOpening) return CCPGlowTracksOpen121(panel);
    return tail122 || (gate.stage==CCGShown && (closing111 || settling122 || edge<1 ||
        gate.alpha<1 || partial122() || CCPGlowTracksClose122(panel) ||
        ((entryDriven || ceiling<1) && CCPGlowTracksOpen121(panel))));
}
static BOOL visible122(UIView *host) {
    if (!lastWindow || host.window!=lastWindow || lastWindow.hidden || host.hidden) return NO;
    CALayer *shown=host.layer.presentationLayer;
    if (!shown || shown.hidden || !(shown.opacity>.001) || CGRectIsEmpty(shown.bounds)) return NO;
    CATransform3D t=shown.transform;
    return !CATransform3DIsAffine(t) || fabs(t.m11*t.m22-t.m12*t.m21)>.0001;
}
static double target111(UIView *host,double value) {
    // CA applies the parent's opacity and transform. Follow the child
    // once, even while reversing or when the estimated edge cap is zero.
    // A committed close can only dim an existing clip, never relight it.
    if (live121) {
        if (!visible122(host)) return 0;
        value=1;
    }
    return following111()?localTarget111(host,value):value;
}
static void present122(UIView *host,double value,double seconds) {
    CCPGlowContent111 *s=[sources111 objectForKey:host];
    double target=target111(host,value);
    if (s) {
        if (tail122) target=fmin(s->last122,target);
        s->last122=target;
    } else if (tail122) target=0;
    waiting122 |= target<.999;
    lit122 |= target>0;
    CCGSetPresentation(host,target,seconds);
}
static double displayed(void) {
    if (blocked122() || tail122) return 0;
    if (entryDriven && (gate.stage==CCGOpening || gate.stage==CCGShown) &&
        panel==limitOwner) return fmin(ceiling,edge);
    double value=CCGSurface55(gate,expanded,edge);
    return ceiling<1 && panel==limitOwner ? fmin(value,ceiling) : value;
}
static void applyGlows(double seconds) {
    waiting122=lit122=NO;
    if (!mounted.count) return;
    if (live121 && !canTrack122()) live121=NO;
    double value=displayed();
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    for (UIView *v in mounted) present122(v,value,seconds);
    [CATransaction commit];
}
static void endTail122(void) {
    tail122=live121=NO;stop111();applyGlows(0);
}
// A single display link samples the committed layer tree, not the model
// pose from the previous pull. Normal callbacks only update the inputs.
@interface CCPGlowSampler111 : NSObject
@end
@implementation CCPGlowSampler111
+ (void)sample:(CADisplayLink *)link {
    if (clock111!=link) return;
    double now=CACurrentMediaTime();
    if (!lastWindow || lastWindow.hidden || panel.viewIfLoaded.window!=lastWindow) {
        live121=tail122=settling122=NO;stop111();
        [CATransaction begin];[CATransaction setDisableActions:YES];
        for (UIView *v in mounted) present122(v,0,0);
        [CATransaction commit];
        return;
    }
    live121=canTrack122();
    if (tail122 && (!live121 || now>=until111)) {endTail122();return;}
    if (!panel || !watching || !mounted.count || expanded || suspended || windowLost ||
        !following111() || (!live121 && displayed()<=0)) {
        if (watching && !suspended && !windowLost) applyGlows(0);
        stop111();return;
    }
    applyGlows(0);
    if (tail122) {
        if (!lit122) endTail122();
        return;
    }
    // A slow first presentation gets a bounded grace period only when
    // some content is missing. Repeated identical samples never extend it.
    if (settling122) {
        if (!waiting122 || now>=lateUntil122) {settling122=live121=NO;stop111();}
        return;
    }
    if (now>=until111 && (!waiting122 || !live121 ||
        (gate.stage!=CCGOpening && !entryDriven) || now>=lateUntil122)) stop111();
}
@end
static void follow111(void) {
    if (tail122) {
        if (!canTrack122()) {endTail122();return;}
        if (clock111) return; // the deadline was set at commit
    } else {
        if (!watching || !panel || !mounted.count || expanded || suspended || windowLost ||
            blocked122() || !following111() || (!canTrack122() && displayed()<=0)) {
            live121=NO;stop111();
            if (watching && !suspended && !windowLost && mounted.count) applyGlows(0);
            return;
        }
        double now=CACurrentMediaTime();
        until111=now+.35;lateUntil122=now+.65;
        if (clock111) return;
    }
    clock111=[CADisplayLink displayLinkWithTarget:CCPGlowSampler111.class selector:@selector(sample:)];
    CCPTransitionRate114(clock111,panel.viewIfLoaded.window.screen,heatLimited);
    [clock111 addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
}
// A verified appearance may arrive while individual glyphs are still
// animating. Finish sampling just those transitions, with a hard timeout.
static void settle122(double seconds) {
    settling122=panel==limitOwner && !blocked122() && gate.stage==CCGShown && mounted.count &&
        (waiting122 || (clock111 && !live121));
    live121=settling122;
    applyGlows(seconds);
    if (settling122 && waiting122) {follow111();return;}
    settling122=live121=NO;stop111();
}
// Overlay callbacks have already been de-duplicated by the driver. Never
// infer an actual dismissal from a conservative numeric cap.
static void setOverlayLimit(UIViewController *owner,double value,BOOL settled,BOOL entry) {
    if (!owner || !isfinite(value) || value<0 || value>1) return;
    if (!entry) legacyPull111=NO;
    limitOwner=owner;ceiling=value;entryDriven=entry;
    if (owner!=panel) return;
    // The cancellation coordinator can confirm a return before Present.
    // Clear all latches but leave the committed gate closed until then.
    if (settled) {
        closing111=nativeMoved121=nativeZero121=gridZero122=NO;
        rawNative122=rawGrid122=-1;
    }
    if (!watching || expanded || suspended || windowLost) return;
    if (gate.stage==CCGClosing) {
        if (tail122 && blocked122()) endTail122();
        return;
    }
    if (settled && gate.stage!=CCGHidden) {
        edge=1;usingGrid=NO;gate=(CCGGate){CCGShown,1,false};
        settle122(0);return;
    }
    settling122=NO;
    follow111();
}
void CCPGlowSetCeiling(UIViewController *owner,double value,BOOL settled) {
    setOverlayLimit(owner,value,settled,NO);
}
void CCPGlowSetEntry(UIViewController *owner,double value) {
    setOverlayLimit(owner,value,NO,YES);
}
void CCPGlowLegacyPull111(UIViewController *owner,BOOL down) {
    legacyPull111=down;
    CCPGlowSetEntry(owner,down && owner==panel?native111:0);
}
void CCPGlowThermal(BOOL hot) {
    if (!NSThread.isMainThread || hot==heatLimited) return;
    heatLimited=hot;
    CCPTransitionRate114(clock111,panel.viewIfLoaded.window.screen,hot);
    if (!mounted.count) return;
    double now=CACurrentMediaTime();
    [CATransaction begin];[CATransaction setDisableActions:YES];
    for (UIView *v in mounted) CCGSetThermal(v,hot,now);
    [CATransaction commit];
}
void CCPGlowCapture(BOOL captured) {
    if (!NSThread.isMainThread || !watching || !panel || !mounted.count) return;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    CCPTransitionRate114(clock111,panel.viewIfLoaded.window.screen,heatLimited);
    for (UIView *v in mounted) CCGCaptureChanged(v,captured);
    [CATransaction commit];
}
static void clearGlows(void) {
    live121=tail122=settling122=waiting122=NO;stop111();sources111=nil;
    if (mounted.count) {
        [CATransaction begin];[CATransaction setDisableActions:YES];
        for (UIView *host in mounted) CCGRemove(host);
        [CATransaction commit];
    }
    mounted=nil;spare=nil;dirty=NO;
}
// A confirmed open panel may disappear temporarily without another
// didAppear. Its last drag sample belongs to the interrupted presentation.
// Discard it before the next mount, but preserve a real open/close in flight.
static void interruptGlows(void) {
    clearGlows();
    if (gate.stage!=CCGShown) return;
    gate=(CCGGate){CCGShown,1,false};
    usingGrid=NO;edge=1;
}
BOOL CCPGlowWatching(void) {
    return watching && panel!=nil;
}
// Entry calls this on adoption and when a glow/master preference changes.
// Disabled progress callbacks must never update a later presentation.
static void syncGlowFeature(void) {
    NSDictionary *p=CCActive();
    watching=panel && CCFlag(p,CCMaster) && CCFlag(p,CCGEnabled);
    CCPGlowObserveWindows(watching);
}
static BOOL enabled(void) {
    return !expanded && !suspended && CCPGlowWatching();
}
// One lookup per class, not per descendant. Retry absent optional
// classes once per refresh as iOS can load modules lazily.
static Class containerType,contentType,buttonType,sliderType,mediaType,volumeType;
static void resolveTypes(void) {
    if (!containerType) containerType=objc_lookUpClass("CCUIContentModuleContainerView");
    if (!contentType) contentType=objc_lookUpClass("CCUIContentModuleContentContainerView");
    if (!buttonType) buttonType=objc_lookUpClass("CCUIButtonModuleView");
    if (!sliderType) sliderType=objc_lookUpClass("CCUIContinuousSliderView");
    if (!mediaType) mediaType=objc_lookUpClass("MRUContinuousSliderView");
    if (!volumeType) volumeType=objc_lookUpClass("MediaControlsVolumeSliderView");
}
static BOOL isContainer(UIView *v) {
    return [v isKindOfClass:containerType] || [v isKindOfClass:contentType];
}
// Stop at the module boundary. Never decorate a nested system button,
// playback surface or a private subview inside a third-party module.
static void collect(UIView *v,NSMutableArray *tiles,int depth) {
    if (!v || depth<0 || v.hidden) return;
    if (isContainer(v)) { [tiles addObject:v];return; }
    for (UIView *child in v.subviews) collect(child,tiles,depth-1);
}
// Use one co-located surface for the size, radius and curve. A nearby
// glyph or a round control within the module is not the module background.
typedef struct {CGRect box; CGFloat radius; BOOL continuous; int score;} CCGFace;
static CGRect centerBox(CGRect rect,CGRect from,CGRect to) {
    return CGRectMake(CGRectGetMinX(rect)-CGRectGetMinX(from)+CGRectGetMinX(to)+(to.size.width-from.size.width)*.5,
                      CGRectGetMinY(rect)-CGRectGetMinY(from)+CGRectGetMinY(to)+(to.size.height-from.size.height)*.5,
                      rect.size.width,rect.size.height);
}
static void findFace(UIView *v,UIView *host,int depth,CCGFace *face,UIView *rest) {
    if(!v || depth<0 || v.window!=host.window) return;
    if(v.hidden && v!=rest && !(rest && [rest isDescendantOfView:v])) return;
    CGRect b=host.bounds;
    CGFloat w=b.size.width,h=b.size.height;
    BOOL near=fabs(v.bounds.size.width-w)<=6 && fabs(v.bounds.size.height-h)<=6;
    if(!near && depth<5) return;
    CALayer *shape=v.layer;
    CALayer *mask=shape.mask;
    if(mask.cornerRadius>0 && CGRectEqualToRect(mask.frame,v.bounds))
        shape=mask;
    CGFloat radius=shape.cornerRadius;
    int priority=0;
    if (near && isfinite(radius) && radius>0) {
        BOOL background=CCNamed(v,@"MaterialView")||CCNamed(v,@"ModuleBackgroundView");
        priority=background?6:v==host?5:isContainer(v)?4:2;
    }
    if(priority>face->score) {
        CGRect rect=b;
        // The background can sit BESIDE the animation wrapper. Never
        // assume coincident bounds merely because it is not a child.
        if(v!=host) {
            if (rest && (v==rest || [v isDescendantOfView:rest])) {
                // UIKit scales the selected control. Keep its original
                // radius and inset so the rim is not contracted twice.
                CGRect local=v==rest?v.bounds:[v.layer convertRect:v.bounds toLayer:rest.layer];
                rect=centerBox(local,rest.bounds,b);
            } else rect=[v.layer convertRect:v.bounds toLayer:host.layer];
        }
        CGFloat dx=CGRectGetMinX(rect)-CGRectGetMinX(b),dy=CGRectGetMinY(rect)-CGRectGetMinY(b);
        CGFloat right=w-rect.size.width-dx,bottom=h-rect.size.height-dy;
        if(dx>=-.01 && dy>=-.01 && right>=-.01 && bottom>=-.01 &&
           dx<=3 && dy<=3 && right<=3 && bottom<=3 &&
           fabs(dx-right)<=.55 && fabs(dy-bottom)<=.55 &&
           rect.size.width>=24 && rect.size.height>=24){
            face->box=rect;
            face->radius=radius;
            face->continuous=[shape.cornerCurve isEqual:kCACornerCurveContinuous];
            face->score=priority;
        }
    }
    if(face->score==6 || !depth)return;
    for(UIView *child in v.subviews) {
        findFace(child,host,depth-1,face,rest);
        if (face->score==6) break;
    }
}
// Rank full-size native controls over their content container. A hidden
// control is still preferable to an empty, opaque parent. UIKit then owns
// the visibility, including the instant it unhides without another layout.
// Only a visible, aligned replacement can win over an existing leaf.
typedef struct {
    __unsafe_unretained UIView *view;
    int score;
    BOOL pressed;
} CCGChoice;
static void pickControl(UIView *v,UIView *host,int depth,BOOL obscured,CCGChoice *choice) {
    if (!v || depth<0 || v.window!=host.window ||
        (v!=host && [v isKindOfClass:containerType])) return;
    BOOL content=[v isKindOfClass:contentType];
    BOOL control=[v isKindOfClass:buttonType] ||
                 [v isKindOfClass:sliderType] ||
                 [v isKindOfClass:mediaType] ||
                 [v isKindOfClass:volumeType];
    obscured=obscured || v.hidden || v.alpha<=.001;
    if (control || content) {
        CGRect b=host.bounds,a=v.bounds;
        CGFloat w=b.size.width,h=b.size.height;
        BOOL known=[mounted containsObject:v];
        int score=(control?8:2)+(obscured?0:2)+(known?1:0);
        if (score>choice->score && fabs(a.size.width-w)<=1.1 && fabs(a.size.height-h)<=1.1) {
            CGRect r=v==host?b:[v.layer convertRect:a toLayer:host.layer];
            CGFloat x=CGRectGetMinX(r)-CGRectGetMinX(b),y=CGRectGetMinY(r)-CGRectGetMinY(b);
            BOOL aligned=CCGAligned(w,h,x,y,r.size.width,r.size.height);
            BOOL pressed=known && control && v!=host &&
                (fabs(r.size.width-a.size.width)>.001 || fabs(r.size.height-a.size.height)>.001) &&
                CCGPressFit56(w,h,a.size.width,a.size.height,x,y,r.size.width,r.size.height);
            if ((aligned || pressed) && !CCExpanded(v))
                *choice=(CCGChoice){v,score,pressed};
        }
    }
    if (control || !depth) return;
    for (UIView *child in v.subviews) {
        pickControl(child,host,depth-1,obscured,choice);
        if (choice->score==11) break;
    }
}
static CCGChoice singleChoice(UIView *host) {
    CCGChoice choice={0};
    pickControl(host,host,5,NO,&choice);
    return choice;
}
// Resolve the material in local points. For a centred press use the
// resting pose. The control itself applies the scale exactly once.
static UIView *singleHost(UIView *host,CCGFace *face,CCGChoice chosen) {
    UIView *v=chosen.view;
    if (!v || v==host) return host;
    CGRect b=v.bounds,r=face->box;
    if (chosen.pressed) r=centerBox(r,host.bounds,b);
    else r=[host.layer convertRect:r toLayer:v.layer];
    CGFloat x=fmax(CGRectGetMinX(r),CGRectGetMinX(b)),y=fmax(CGRectGetMinY(r),CGRectGetMinY(b));
    CGFloat w=fmin(CGRectGetMinX(r)+r.size.width,CGRectGetMinX(b)+b.size.width)-x;
    CGFloat h=fmin(CGRectGetMinY(r)+r.size.height,CGRectGetMinY(b)+b.size.height)-y;
    if (w<24 || h<24 || !isfinite(w+h+x+y)) return host;
    face->box=CGRectMake(x,y,w,h);
    return v;
}
static BOOL changed122;
static void registerHost(NSHashTable *all,UIView *v,BOOL changed,BOOL resume,BOOL small) {
    bindContent111(v,small);
    [all addObject:v];
    if (changed && heatLimited) CCGSetThermal(v,YES,CACurrentMediaTime());
    changed122 |= changed;
    if (changed || resume || (following111() && !clock111)) present122(v,displayed(),
        resume && !UIAccessibilityIsReduceMotionEnabled()?.080:0);
}
static void refreshGlows(BOOL resume) {
    dirty=NO;
    UIView *root=panel.viewIfLoaded;
    if (!enabled()) {clearGlows();return;}
    if (!root.window || root.window.hidden) {
        windowLost=YES;interruptGlows();return;
    }
    changed122=resume || !mounted.count;
    if (live121 && !canTrack122()) live121=NO;
    windowLost=NO;lastWindow=root.window;
    UIView *grid=CCPVisibleModuleCollection();
    if (!grid || grid.window!=root.window) grid=root;
    resolveTypes();
    NSMutableArray *tiles=[NSMutableArray array];
    collect(grid,tiles,grid==root?24:6);
    if (!tiles.count && grid!=root) collect(root,tiles,24);
    CGSize unit=CCPGlowUnit(grid);
    NSDictionary *p=CCActive();
    int width=CCGThickness(p),style=CCGSelection(p);
    NSHashTable *next=spare ?: [NSHashTable weakObjectsHashTable];
    BOOL override=CCFlag(p,@"ccbRadiusEnabled");
    CGFloat custom=CCNumber(p[@"ccbRadiusValue"],19,0,38);
    [CATransaction begin];[CATransaction setDisableActions:YES];
    for (UIView *tile in tiles) {
        if (tile.window!=root.window || CCExpanded(tile) || CGRectIsEmpty(tile.bounds)) continue;
        NSArray *parts=CCPSplitGlowTiles(tile);
        if (parts) {
            for (CCPConnectionTile *part in parts) {
                if (part.hidden || part.window!=root.window) continue;
                CGFloat radius=override?custom:(part.layer.cornerRadius ?: 19);
                CGSize size=part.bounds.size;
                BOOL changed=CCGAttach(part,part.bounds,size,0,radius,width,.163*part.kind,YES,style);
                registerHost(next,part,changed,resume,YES);
            }
            continue;
        }
        if (CCPGroupedView(tile)) {
            CGSize size=CGSizeZero; CGFloat y=0,r=0;
            UIView *host=CCPGlowRow(tile,&size,&y,&r);
            if (host && host.window==root.window) {
                BOOL changed=CCGAttach(host,host.bounds,size,y,r,width,.34,YES,style);
                registerHost(next,host,changed,resume,NO);
            }
            continue;
        }
        UIView *host=CCPAnimationHost(tile) ?: tile;
        if (host.hidden || CCExpanded(host)) continue;
        CCGFace face={host.bounds,19,YES,0};
        CGSize size=tile.bounds.size;
        BOOL one=CCGSingleCell(size.width,size.height,unit.width,unit.height);
        CCGChoice choice=one?singleChoice(host):(CCGChoice){0};
        UIView *rest=(choice.pressed || (choice.score>=8 && choice.score<10))?choice.view:nil;
        findFace(tile,host,5,&face,rest);
        if (choice.view) host=singleHost(host,&face,choice);
        if(override){face.radius=custom;face.continuous=YES;}
        NSString *identifier=[tile respondsToSelector:NSSelectorFromString(@"moduleIdentifier")]?
            CCField(tile,@"moduleIdentifier"):nil;
        NSUInteger identity=[identifier isKindOfClass:NSString.class]?identifier.hash:
            ((uintptr_t)(__bridge void *)tile>>8);
        double phase=(identity%997)/997.;
        BOOL changed=CCGAttach(host,face.box,face.box.size,0,face.radius,width,phase,face.continuous,style);
        registerHost(next,host,changed,resume,one);
    }
    for (UIView *v in mounted) if (![next containsObject:v]) { [sources111 removeObjectForKey:v];CCGRemove(v); }
    // Alternate two weak tables. Never keep a strong view cache.
    spare=mounted;mounted=next;
    if (mounted.count) firstLayout=NO;
    [spare removeAllObjects];
    [CATransaction commit];
    if (changed122 && following111()) follow111();
    else if (!mounted.count) stop111();
}
// A synchronous landing consumes a previously queued dirty pass. A new
// invalidation can still use that same queued block, even on a new panel.
void CCPGlowLayout(void) {
    if (!NSThread.isMainThread || gate.stage==CCGClosing || !enabled()) return;
    dirty=YES;
    if (pending) return;
    pending=YES;
    dispatch_async(dispatch_get_main_queue(),^{
        pending=NO;
        if (dirty && enabled() && gate.stage!=CCGClosing && gate.stage!=CCGHidden)
            refreshGlows(NO);
    });
}
// Consume the coalesced first layout inside the system layout transaction
// when possible. Never walk the tree again for ordinary layout callbacks.
void CCPGlowFirstLayout(UIViewController *owner) {
    if (!firstLayout || !NSThread.isMainThread || owner!=panel || !enabled() ||
        (gate.stage!=CCGOpening && gate.stage!=CCGShown) || !owner.viewIfLoaded.window) return;
    // A zero-sized/hidden first layout must not consume the first real one.
    firstLayout=NO;
    if (!mounted.count) refreshGlows(NO);
    if (!mounted.count && gate.stage==CCGOpening) firstLayout=YES;
}
void CCPGlowLanding(void) {
    if (NSThread.isMainThread && enabled() && gate.stage==CCGShown && !windowLost)
        refreshGlows(NO);
}
static void adoptPanel(UIViewController *owner) {
    if (panel!=owner) {
        clearGlows();panel=owner;expanded=NO;zoomHost=nil;sheet=nil;
        suspended=NO;lastWindow=nil;windowLost=NO;
    }
    usingGrid=NO;edge=1;travel122=0;
    syncGlowFeature();
}
void CCPGlowOpening(UIViewController *owner,BOOL animated,CGFloat early) {
    if (!NSThread.isMainThread || !owner) return;
    live121=nativeZero121=gridZero122=tail122=settling122=NO;
    rawNative122=rawGrid122=-1;
    nativeMoved121=isfinite(early) && early>.001 && early<.999;
    closing111=NO;stop111();
    adoptPanel(owner);
    firstLayout=watching && !mounted.count;
    gate=CCGEntry55(animated,early);
    native111=G111Legacy(early,gate.sampled);
    if (legacyPull111 && limitOwner==owner) ceiling=native111;
    applyGlows(0);
    if (mounted.count) follow111();
    CCPGlowLayout();
}
void CCPGlowPresent(UIViewController *owner) {
    if (!NSThread.isMainThread || !owner) return;
    BOOL restoring=gate.stage==CCGClosing && panel==owner;
    closing111=tail122=NO;
    adoptPanel(owner);
    gate=(CCGGate){CCGShown,1,false};
    if (!expanded) {
        if (following111() && !settling122) follow111();
        else settle122(restoring && !UIAccessibilityIsReduceMotionEnabled()?.08:0);
    }
    CCPGlowLayout();
}
void CCPGlowWillClose111(UIViewController *owner) {
    if (owner==panel && gate.stage==CCGShown && owner.transitionCoordinator.isInteractive) {
        settling122=NO;
        if (!closing111) {closing111=YES;follow111();}
    } else CCPGlowClosing(owner);
}
void CCPGlowClosing(UIViewController *owner) {
    if (!NSThread.isMainThread || !owner || owner!=panel || gate.stage==CCGClosing) return;
    // UIKit may commit before the last visible frame. Track only already
    // mounted, lit clips and only for the remaining system animation.
    tail122=gate.stage==CCGShown && !blocked122() && mounted.count && watching &&
        panel==limitOwner && !UIAccessibilityIsReduceMotionEnabled();
    firstLayout=closing111=settling122=dirty=NO;
    gate=(CCGGate){CCGClosing,0,false};
    if (!tail122) {endTail122();return;}
    live121=YES;until111=CACurrentMediaTime()+.35;
    applyGlows(0);
    if (lit122) follow111();else endTail122();
}
// The passive edge pan supplies a fallback estimate, not a hard veto.
void CCPGlowEdge(UIViewController *owner,double cap,BOOL restore) {
    if (!NSThread.isMainThread || !watching || !owner || owner!=panel ||
        suspended || windowLost || expanded || gate.stage!=CCGShown) return;
    if (!isfinite(cap) || cap<0 || cap>1 || (!restore && edge==cap)) return;
    edge=cap;settling122=NO;
    if (restore) {
        closing111=NO;gate=(CCGGate){CCGShown,1,false};usingGrid=NO;edge=1;travel122=0;
        if (!following111()) {settle122(0);return;}
    }
    follow111();
}
// Even after the fallback cap reaches zero, real upward travel can
// continue for longer than the settling interval on a slow swipe.
void CCPGlowEdgeMotion122(UIViewController *owner,double travel,double height) {
    if (!NSThread.isMainThread || owner!=panel || !watching || suspended || windowLost ||
        expanded || gate.stage!=CCGShown || !isfinite(travel) || !(height>0)) return;
    double cap=CCGEdge55(travel,height);
    BOOL moved=travel122!=travel;travel122=travel;
    if (cap!=edge) CCPGlowEdge(owner,cap,NO);
    else if (moved && cap==0) follow111();
}
void CCPGlowRecoverEdge(UIViewController *owner) {
    if (!NSThread.isMainThread || !watching || !owner || owner!=panel || edge!=0 ||
        suspended || windowLost || expanded || gate.stage!=CCGShown) return;
    edge=1;
    if (gate.alpha<=0) {usingGrid=YES;gate.sampled=NO;}
    settling122=NO;
    if (!following111()) settle122(0);
    else follow111();
}
void CCPGlowGridVisibility(UIViewController *owner,CGFloat value) {
    if (!NSThread.isMainThread || !owner || owner!=panel || !isfinite(value) ||
        suspended || expanded || !mounted.count || gate.sampled || gate.stage!=CCGShown) return;
    double alpha=CCGVisibility(value);
    if (alpha==gate.alpha && rawGrid122==value) return;
    rawGrid122=value;
    gridZero122=value<=.001;
    usingGrid=value<.999;
    if (!usingGrid) rawNative122=-1;
    gate.alpha=alpha;
    settling122=NO;
    if (!following111()) settle122(0);
    else follow111();
}
void CCPGlowProgress(UIViewController *owner,CGFloat value) {
    if (!NSThread.isMainThread || !watching || !owner || owner!=panel ||
        suspended || expanded || windowLost || !isfinite(value) || value<0 || value>1) return;
    if (gate.stage==CCGClosing) {
        if (tail122 && value<=.001) endTail122();
        return;
    }
    if (rawNative122==value && !usingGrid) return;
    rawNative122=value;
    if (value<.999) {
        if (value>.001) {nativeMoved121=YES;nativeZero121=gridZero122=NO;}
        else if (nativeMoved121 || (gate.stage==CCGShown && !entryDriven))
            nativeZero121=YES;
        native111=G111Legacy(value,YES);
    } else if (native111>0) native111=1;
    if (legacyPull111 && owner==limitOwner) ceiling=native111;
    if (value>=.999 && (nativeZero121 || usingGrid || (edge==0 && gate.alpha==0))) return;
    if (value<.999) {usingGrid=NO;rawGrid122=-1;}
    CCGUpdate56(&gate,value);
    settling122=NO;
    if (!following111()) settle122(0);
    else follow111();
}
void CCPGlowDismiss(void) {
    if (!NSThread.isMainThread) return;
    firstLayout=NO;
    closing111=NO;legacyPull111=NO;native111=0;
    if (limitOwner==panel) { limitOwner=nil;ceiling=1;entryDriven=NO; }
    panel=nil;lastWindow=nil;zoomHost=nil;sheet=nil;windowLost=NO;expanded=NO;suspended=NO;usingGrid=NO;
    gate=(CCGGate){0};edge=1;
    watching=NO;CCPGlowObserveWindows(NO);clearGlows();
}
void CCPGlowVisibility(UIView *window,BOOL hidden) {
    if (!NSThread.isMainThread) return;
    if (!panel) {CCPGlowDismiss();return;}
    UIView *live=panel.viewIfLoaded.window;
    if (window) {
        if (window!=(live ?: lastWindow)) return;
        windowLost=hidden;
    } else suspended=hidden;
    if (hidden) {interruptGlows();return;}
    if (live && !live.hidden && !suspended) CCPGlowLayout();
}
static void CCPGlowExpanded(BOOL value) {
    if (!NSThread.isMainThread || !panel) return;
    if (expanded==value) return;
    expanded=value;dirty=NO;
    if (expanded) {
        live121=tail122=settling122=NO;stop111();
        // Preserve the clocks of unchanged hosts. Hidden branches cannot
        // participate in snapshots or intercept input.
        edge=1;usingGrid=NO;
        if (gate.stage==CCGShown) gate=(CCGGate){CCGShown,1,false};
        applyGlows(0);
    } else if (enabled() && gate.stage!=CCGClosing && !windowLost) {
        refreshGlows(YES);
    }
}
// The content can start zooming before the collection delegate runs.
// Park before UIKit snapshots the destination. The matching collection
// close wins, with a host-only fallback when the delegate never ran.
void CCPGlowZoom(UIView *host,BOOL opening) {
    if (!NSThread.isMainThread || !panel || !host) return;
    if (opening) {
        UIView *root=panel.viewIfLoaded;
        if (!watching || !root.window || root.window!=host.window ||
            ![host isDescendantOfView:root]) return;
        zoomHost=host;
        CCPGlowExpanded(YES);
    } else if (host==zoomHost && !CCExpanded(host)) {
        zoomHost=nil;
        if (!sheet) CCPGlowExpanded(NO);
    }
}
void CCPGlowSheet(id owner,BOOL opening) {
    if (!NSThread.isMainThread || !panel) return;
    if (opening) {
        sheet=owner;
        CCPGlowExpanded(YES);
    } else if ((owner && sheet==owner) || (!sheet && (!zoomHost ||
               ([owner isKindOfClass:UIViewController.class] &&
                [zoomHost isDescendantOfView:[owner viewIfLoaded]])))) {
        sheet=nil;zoomHost=nil;
        CCPGlowExpanded(NO);
    }
}
void CCPGlowPreferences(void) {
    if (!NSThread.isMainThread) return;
    BOOL previous=watching;
    syncGlowFeature();
    if (!watching) {
        windowLost=NO;interruptGlows();return;
    }
    // The background observer was detached while disabled. Read the
    // current state once on opt-in, never during gesture updates.
    if (!previous && gate.stage!=CCGHidden)
        suspended=UIApplication.sharedApplication.applicationState==UIApplicationStateBackground;
    if (enabled()) CCPGlowLayout();else clearGlows();
}
