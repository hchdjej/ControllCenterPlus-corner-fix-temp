#import "Language84.h"
#import "CornerIcon.h"
#import "MusicArt.h"
#import <QuartzCore/QuartzCore.h>

// Keep a small preview per UUID while Settings rebuilds its cells.
// The full-size Control Center animation is never retained here.
static NSCache<NSString *,UIImage *> *CCPMPosters95(void) {
    static NSCache *cache;
    static dispatch_once_t once;
    dispatch_once(&once,^{cache=[NSCache new];cache.countLimit=6;});
    return cache;
}

@interface CCPMCornerIcon : UIImageView
@property(nonatomic,copy) NSString *token;
@end

@implementation CCPMCornerIcon {
    CCPMButtonArt *_frames;
    NSUInteger _generation;
    unsigned _pace;
    BOOL _pending;
}
- (void)pauseIcon95 {
    // Freeze the displayed frame on temporary deactivation instead of
    // resetting contents to the first (possibly transparent) GIF frame.
    if (!_frames || !self.image) { if (_frames.poster) self.image=_frames.poster; return; }
    if (self.layer.speed==0) return;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    CFTimeInterval paused=[self.layer convertTime:CACurrentMediaTime() fromLayer:nil];
    self.layer.speed=0;
    self.layer.timeOffset=paused;
    [CATransaction commit];
}
- (void)resumeIcon95 {
    if (self.layer.speed!=0) return;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    CFTimeInterval paused=self.layer.timeOffset;
    self.layer.speed=1;
    self.layer.timeOffset=0;
    self.layer.beginTime=0;
    self.layer.beginTime=[self.layer convertTime:CACurrentMediaTime() fromLayer:nil]-paused;
    [CATransaction commit];
}
- (void)syncIcon {
    if (!self.window) {
        ++_generation;
        _pending=NO;
        [CCPMButtonArt stopOn:self];
        [self resumeIcon95];
        _frames=nil;
        return;
    }
    if (UIApplication.sharedApplication.applicationState!=UIApplicationStateActive) {
        [self pauseIcon95];
        return;
    }
    [self resumeIcon95];
    if (_frames) {
        NSProcessInfo *p=NSProcessInfo.processInfo;
        unsigned rate=CCPMCornerPace(UIAccessibilityIsReduceMotionEnabled(),self.window.screen.isCaptured,
            p.lowPowerModeEnabled,p.thermalState>=NSProcessInfoThermalStateSerious);
        rate=MIN(15,rate);
        if (_pace!=rate) [CCPMButtonArt stopOn:self];
        _pace=rate;
        [_frames showCorner:self rate:rate];
        return;
    }
    if (_pending) return;
    _pending=YES;
    NSUInteger generation=++_generation;
    __weak typeof(self) weakSelf=self;
    [CCPMButtonArt loadCornerIcon:self.token completion:^(CCPMButtonArt *art){
        CCPMCornerIcon *icon=weakSelf;
        if (!icon || icon->_generation!=generation) return;
        icon->_pending=NO;
        icon->_frames=art;
        if (art) {
            icon.image=art.poster;
            [CCPMPosters95() setObject:art.poster forKey:icon.token];
            [icon syncIcon];
        }
        else icon.image=[UIImage systemImageNamed:@"exclamationmark.triangle"];
    }];
}
- (void)changed:(NSNotification *)note {
    if (!NSThread.isMainThread) {dispatch_async(dispatch_get_main_queue(),^{[self changed:note];});return;}
    if ([note.name isEqual:UIApplicationWillResignActiveNotification]) {
        // A pull of Control Center deactivates Settings temporarily.
        // Keep both the model image and the pending decode alive.
        [self pauseIcon95];
    } else [self syncIcon];
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    NSNotificationCenter *nc=NSNotificationCenter.defaultCenter;
    [nc removeObserver:self];
    if (self.window) for (NSString *name in @[UIApplicationDidBecomeActiveNotification,
          UIApplicationWillResignActiveNotification,UIAccessibilityReduceMotionStatusDidChangeNotification,
          UIScreenCapturedDidChangeNotification,NSProcessInfoPowerStateDidChangeNotification,
          NSProcessInfoThermalStateDidChangeNotification])
        [nc addObserver:self selector:@selector(changed:) name:name object:nil];
    [self syncIcon];
}
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; }
@end

void CCPMAddCornerIcon(UITableViewCell *cell, NSString *token) {
    CCPMCornerIcon *icon=[CCPMCornerIcon new];
    icon.token=token;
    icon.image=[CCPMPosters95() objectForKey:token] ?: [UIImage systemImageNamed:@"photo"];
    icon.contentMode=UIViewContentModeScaleAspectFit;
    icon.isAccessibilityElement=NO;
    UILabel *label=[UILabel new];
    label.text=CCText84(@"Đổi GIF");
    label.textColor=UIColor.systemBlueColor;
    label.font=[UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    label.adjustsFontForContentSizeCategory=YES;
    label.numberOfLines=0;
    UIView *box=cell.contentView;
    icon.translatesAutoresizingMaskIntoConstraints=label.translatesAutoresizingMaskIntoConstraints=NO;
    [box addSubview:icon];[box addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [icon.widthAnchor constraintEqualToConstant:32],[icon.heightAnchor constraintEqualToConstant:32],
        [icon.centerYAnchor constraintEqualToAnchor:box.centerYAnchor],
        [icon.topAnchor constraintGreaterThanOrEqualToAnchor:box.topAnchor constant:6],
        [icon.leadingAnchor constraintEqualToAnchor:box.layoutMarginsGuide.leadingAnchor],
        [label.leadingAnchor constraintEqualToAnchor:icon.trailingAnchor constant:12],
        [label.trailingAnchor constraintEqualToAnchor:box.layoutMarginsGuide.trailingAnchor],
        [label.centerYAnchor constraintEqualToAnchor:box.centerYAnchor],
        [label.topAnchor constraintGreaterThanOrEqualToAnchor:box.topAnchor constant:6]
    ]];
}
