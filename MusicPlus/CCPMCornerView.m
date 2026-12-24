#import "CCPMCornerView.h"
#import "MusicCorner99.h"
#import "CCPMCornerCache98.h"
#import <QuartzCore/QuartzCore.h>

@implementation CCPMCornerView {
    NSString *_token;
    CCPMButtonArt *_art;
    UIImage *_openingImage97;
    NSUInteger _revision,_closeTicket;
    BOOL _loading,_visible,_running,_failed,_manual;
    unsigned _rate;
    double _side,_x,_y;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self=[super initWithFrame:frame])) return nil;
    self.userInteractionEnabled=NO;
    self.isAccessibilityElement=NO;
    self.accessibilityElementsHidden=YES;
    self.backgroundColor=UIColor.clearColor;
    self.opaque=NO;
    self.layer.zPosition=100;
    self.layer.magnificationFilter=kCAFilterLinear;
    self.layer.minificationFilter=kCAFilterLinear;
    self.hidden=YES;
    self.contentMode=UIViewContentModeScaleAspectFit;
    NSNotificationCenter *nc=NSNotificationCenter.defaultCenter;
    for (NSString *event in @[UIScreenCapturedDidChangeNotification,NSProcessInfoPowerStateDidChangeNotification,
        NSProcessInfoThermalStateDidChangeNotification,UIAccessibilityReduceMotionStatusDidChangeNotification,
        UIApplicationDidBecomeActiveNotification,UIApplicationDidReceiveMemoryWarningNotification])
        [nc addObserver:self selector:@selector(environmentChanged:) name:event object:nil];
    return self;
}
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; }
- (void)discard {
    ++_revision;
    _loading=_failed=_running=NO;
    _art=nil;
    _openingImage97=nil;
    self.hidden=YES;
    [CCPMButtonArt stopOn:self];
    self.image=nil;
}
- (void)configure:(NSDictionary *)p {
    NSString *token=CCPMArtToken(p[CCPMCornerAsset]);
    double points=CCNumber(p[CCPMCornerSize],50,1,300);
    BOOL changed=![_token isEqual:token] || CCPMPreferSmall(points)!=CCPMPreferSmall(_side);
    if (changed) {
        [self discard];
        _token=[token copy];
    }
    _manual=CCNumber(p[CCPMManual98],0,0,1)>0;
    _side=points;
    _x=CCNumber(p[CCPMX95],150,0,150);
    _y=CCNumber(p[CCPMY95],0,0,100);
    if (changed) [self prepareFrames];
}
- (void)pauseAnimation {
    self.hidden=YES;
    if (!_running) return;
    [CCPMButtonArt stopOn:self];
    _running=NO;
}
- (double)requestedSide97 { return _side; }
- (BOOL)usesModuleCorner96 { return !_manual; }
- (void)prepareFrames {
    if (_token && !_art) {
        if (_loading || _failed) return;
        if (!_openingImage97) _openingImage97=[CCPMCornerCache98 poster:_token];
        NSUInteger rev=++_revision;
        _loading=YES;
        __weak typeof(self) weakSelf=self;
        [CCPMCornerCache98 loadCorner:_token compact:CCPMPreferSmall(_side) completion:^(CCPMButtonArt *art) {
            CCPMCornerView *view=weakSelf;
            if (!view || rev!=view->_revision) return;
            view->_loading=NO;
            view->_failed=!art;
            view->_art=art;
            if (art.openingImage97) view->_openingImage97=art.openingImage97;
            if (art && view->_visible) [view refresh:YES];
            // A cancelled pull may have only preloaded the frames.
            if (!view->_visible) [view expireFrames96];
        }];
    }
}
- (void)refresh:(BOOL)force {
    if (!_visible || !self.window || !_token) { [self pauseAnimation];return; }
    if (!_art) {
        // During a cold reopen never wait for I/O before showing the saved first frame.
        [self prepareFrames];
        // A warm cache hit may have started playback synchronously.
        if (!_art && _openingImage97) { self.image=_openingImage97; self.hidden=NO; }
        return;
    }
    if (_running && !force) return;
    NSProcessInfo *p=NSProcessInfo.processInfo;
    unsigned pace=CCPMCornerPace(UIAccessibilityIsReduceMotionEnabled(),self.window.screen.isCaptured,
        p.lowPowerModeEnabled,p.thermalState>=NSProcessInfoThermalStateSerious);
    if (_rate!=pace) [CCPMButtonArt stopOn:self];
    _rate=pace;
    _running=YES;
    self.hidden=NO;
    [_art showCorner:self rate:pace];
}
- (void)environmentChanged:(NSNotification *)note {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(),^{ [self environmentChanged:note]; });
        return;
    }
    if ([note.name isEqual:UIApplicationDidReceiveMemoryWarningNotification] && (!_visible || !self.window))
        [self discard];
    else if (_visible) [self refresh:YES];
}
- (void)checkAnimation {
    if (_visible) [self refresh:YES];
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    [self refresh:YES];
}
- (void)endPresentation {
    // Close the gate before detaching. Neither didMoveToWindow nor a late
    // decode may reveal this GIF after the panel has started to disappear.
    BOOL wasVisible=_visible;
    _visible=NO;
    self.hidden=YES;
    [self pauseAnimation];
    [self removeFromSuperview];
    if (!wasVisible) return;
    // A short interrupted pull may still be loading. Its token is valid
    // until reconfiguration, and its completion cannot unhide a closed panel.
    _failed=NO;
    if (!_art) return;
    [self expireFrames96];
}
- (void)expireFrames96 {
    // A rapid reopen reuses the existing frames. No polling while hidden.
    NSUInteger ticket=++_closeTicket;
    __weak typeof(self) weakSelf=self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,6*NSEC_PER_SEC),dispatch_get_main_queue(),^{
        CCPMCornerView *view=weakSelf;
        if (view && ticket==view->_closeTicket && !view->_visible) {
            view->_art=nil;
            view->_failed=NO;
            view.image=nil;
        }
    });
}
- (void)placeIn:(CGRect)bounds modules:(CGRect)modules presented:(BOOL)presented empty:(BOOL)empty {
    CGSize size=bounds.size;
    // The panel destroys this object if either switch is off. Attachment is
    // checked independently in refresh: so a transient reparent can resume.
    if (!CCPMCornerVisible(_token!=nil,presented,![self usesModuleCorner96] && self.superview.hidden,empty,size.width,size.height)) {
        [self endPresentation];
        return;
    }
    if (!_visible) ++_closeTicket;
    _visible=YES;
    CCPMCornerRect r;
    if ([self usesModuleCorner96]) {
        // Never pass a local GIF through the full-screen size clamp. Even if
        // the image is larger than its parent it stays centred on the same pin.
        r=CCPMCornerDraw99(_side,CGRectGetMaxX(modules)-bounds.origin.x,
                           CGRectGetMinY(modules)-bounds.origin.y,modules.size.width,modules.size.height);
        if (!r.side) { [self endPresentation]; return; }
    } else {
        r=CCPMScreen95(size.width,size.height,_side,_x,_y);
    }
    CGRect next=CGRectMake(bounds.origin.x+r.x,bounds.origin.y+r.y,r.side,r.side);
    if (!CGRectEqualToRect(self.frame,next)) {
        [UIView performWithoutAnimation:^{ self.frame=next; }];
    }
    [self refresh:NO];
}
@end
