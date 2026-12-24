#import "CCPrefs.h"
#import "CCPMOutputs.h"
#import <AVKit/AVKit.h>
#import <AVFoundation/AVFoundation.h>
#import <MediaPlayer/MPVolumeView.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/message.h>

static UIImage *sourceIcon(NSString *identifier) {
    if (!identifier.length) return nil;
    @try {
        SEL sel=NSSelectorFromString(@"_applicationIconImageForBundleIdentifier:format:scale:");
        NSMethodSignature *sig=[UIImage methodSignatureForSelector:sel];
        if (sig.numberOfArguments!=5 || sig.methodReturnType[0]!='@' ||
            [sig getArgumentTypeAtIndex:2][0]!='@' ||
            !strchr("qQiI",[sig getArgumentTypeAtIndex:3][0]) ||
            [sig getArgumentTypeAtIndex:4][0]!='d') return nil;
        typedef UIImage *(*Fetch)(id,SEL,NSString *,NSInteger,CGFloat);
        UIImage *icon=((Fetch)objc_msgSend)(UIImage.class,sel,identifier,0,UIScreen.mainScreen.scale);
        return [icon isKindOfClass:UIImage.class]?icon:nil;
    } @catch (__unused NSException *error) { return nil; }
}
@implementation CCPMSourceBadge {
    NSString *_source;
}
- (void)setSource:(NSString *)identifier {
    identifier=identifier ?: @"";
    if ([_source isEqual:identifier]) return;
    _source=[identifier copy];
    UIImage *icon=sourceIcon(identifier);
    self.clipsToBounds=YES;
    self.tintColor=UIColor.whiteColor;
    self.backgroundColor=icon?UIColor.clearColor:UIColor.systemPinkColor;
    self.contentMode=icon?UIViewContentModeScaleAspectFill:UIViewContentModeCenter;
    self.image=icon ?: [UIImage systemImageNamed:@"music.note" withConfiguration:
        [UIImageSymbolConfiguration configurationWithPointSize:12 weight:UIImageSymbolWeightBold]];
}
@end

static UIView *plate(void) {
    UIView *v=[UIView new];v.userInteractionEnabled=NO;
    v.backgroundColor=[UIColor colorWithWhite:.085 alpha:.60];
    v.layer.borderColor=[UIColor colorWithWhite:1 alpha:.105].CGColor;
    v.layer.borderWidth=.5;v.layer.cornerCurve=kCACornerCurveContinuous;
    return v;
}
static UIImage *rail(CGFloat alpha,BOOL thumb) {
    CGSize size=CGSizeMake(thumb?7:15,7);
    UIGraphicsImageRenderer *renderer=[[UIGraphicsImageRenderer alloc] initWithSize:size];
    UIImage *image=[renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx){
        [[UIColor colorWithWhite:1 alpha:alpha] setFill];
        [[UIBezierPath bezierPathWithRoundedRect:(CGRect){CGPointZero,size} cornerRadius:3.5] fill];
    }];
    return thumb?image:[image resizableImageWithCapInsets:UIEdgeInsetsMake(0,7,0,7)
                                          resizingMode:UIImageResizingModeStretch];
}
static UIImageView *mark(NSString *symbol,CGFloat size) {
    UIImageView *view=[[UIImageView alloc] initWithImage:[UIImage systemImageNamed:symbol
         withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:size weight:UIImageSymbolWeightMedium]]];
    view.contentMode=UIViewContentModeCenter;
    view.tintColor=[UIColor colorWithWhite:1 alpha:.8];view.userInteractionEnabled=NO;
    return view;
}
@interface CCPMOutputs () <AVRoutePickerViewDelegate>
@end
@implementation CCPMOutputs {
    UIView *_body,*_pill,*_disk;
    UIImageView *_low,*_high,*_rooms;
    UILabel *_device,*_name;
    AVRoutePickerView *_audio,*_video;
    MPVolumeView *_volume;
    BOOL _selecting;
    NSUInteger _routeRevision;
    BOOL _readingRoute;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self=[super initWithFrame:frame])) return nil;
    _body=plate();_pill=plate();_disk=plate();
    _disk.backgroundColor=[UIColor colorWithWhite:1 alpha:.13];_disk.layer.borderWidth=0;
    [self addSubview:_body];[self addSubview:_pill];[self addSubview:_disk];
    _device=[UILabel new];
    _device.textColor=[UIColor colorWithWhite:1 alpha:.81];
    _device.lineBreakMode=NSLineBreakByTruncatingTail;
    [self addSubview:_device];
    _audio=[[AVRoutePickerView alloc] initWithFrame:CGRectMake(0,0,44,44)];
    _audio.prioritizesVideoDevices=NO;
    _audio.tintColor=UIColor.whiteColor;_audio.activeTintColor=UIColor.systemBlueColor;
    _audio.accessibilityLabel=(CCChinese84()?@"选择音频输出":@"Chọn đầu ra âm thanh");
    [self addSubview:_audio];
    // The real picker spans the pill. The icon and caption are decoration,
    // so taps throughout the row are passed to AVKit itself.
    _video=[[AVRoutePickerView alloc] initWithFrame:CGRectMake(0,0,266,48)];
    _video.prioritizesVideoDevices=YES;
    _audio.delegate=self;_video.delegate=self;
    _video.tintColor=_video.activeTintColor=UIColor.clearColor;
    _video.accessibilityLabel=(CCChinese84()?@"控制其他扬声器和电视":@"Điều khiển loa và TV khác");
    [self addSubview:_video];
    _rooms=mark(@"hifispeaker.2.fill",17);_rooms.tintColor=UIColor.whiteColor;
    [self addSubview:_rooms];
    _name=[UILabel new];_name.text=(CCChinese84()?@"控制其他扬声器和电视":@"Điều khiển loa & TV khác");
    _name.textColor=UIColor.whiteColor;
    _name.font=[UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    _name.adjustsFontSizeToFitWidth=YES;_name.minimumScaleFactor=.76;
    _name.isAccessibilityElement=NO;_name.userInteractionEnabled=NO;
    [self addSubview:_name];
    _low=mark(@"speaker.fill",13);_high=mark(@"speaker.wave.3.fill",13);
    [self addSubview:_low];[self addSubview:_high];
    _volume=[[MPVolumeView alloc] initWithFrame:CGRectMake(0,0,245,36)];
    _volume.showsVolumeSlider=YES;_volume.showsRouteButton=NO;
    [_volume setMinimumVolumeSliderImage:rail(1,NO) forState:UIControlStateNormal];
    [_volume setMaximumVolumeSliderImage:rail(.30,NO) forState:UIControlStateNormal];
    [_volume setVolumeThumbImage:rail(1,YES) forState:UIControlStateNormal];
    [self addSubview:_volume];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(routeChanged:)
                                         name:AVAudioSessionRouteChangeNotification object:nil];
    [self updateDevice];
    return self;
}
- (void)updateDevice {
    // Query the route away from the expansion transaction. Never change
    // the session category, activation state or the user's playback.
    NSUInteger ticket=++_routeRevision;
    if (_readingRoute) return;
    _readingRoute=YES;
    __weak typeof(self) weakSelf=self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
        AVAudioSessionPortDescription *port=AVAudioSession.sharedInstance.currentRoute.outputs.firstObject;
        BOOL local=!port.portName.length || [port.portType isEqual:AVAudioSessionPortBuiltInSpeaker] ||
            [port.portType isEqual:AVAudioSessionPortBuiltInReceiver];
        NSString *name=local?nil:[port.portName copy];
        dispatch_async(dispatch_get_main_queue(),^{
            CCPMOutputs *view=weakSelf;
            if (!view) return;
            view->_readingRoute=NO;
            if (view->_routeRevision!=ticket) {
                [view updateDevice];return;
            }
            view->_device.text=name ?: (UIDevice.currentDevice.userInterfaceIdiom==UIUserInterfaceIdiomPad?@"iPad":@"iPhone");
        });
    });
}
- (void)routeChanged:(NSNotification *)note {
    __weak typeof(self) weakSelf=self;
    dispatch_async(dispatch_get_main_queue(),^{[weakSelf updateDevice];});
}
- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
    _audio.delegate=nil;_video.delegate=nil;
}
- (void)routePickerViewWillBeginPresentingRoutes:(AVRoutePickerView *)picker { _selecting=YES; }
- (void)routePickerViewDidEndPresentingRoutes:(AVRoutePickerView *)picker {
    _selecting=NO;[self updateDevice];
    if (_onSelectionEnd) _onSelectionEnd();
}
- (BOOL)selecting { return _selecting; }
- (void)showBackground:(BOOL)visible {
    // Keep the system volume control and both route targets above the image.
    _body.backgroundColor=[UIColor colorWithWhite:.085 alpha:visible?.08:.60];
}
- (void)arrange:(CCPMExpanded)e {
    NSString *caption=CCChinese84()?@"控制其他扬声器和电视":@"Điều khiển loa & TV khác";
    if (![_name.text isEqual:caption]) {
        _name.text=caption;
        _video.accessibilityLabel=caption;
        _audio.accessibilityLabel=CCChinese84()?@"选择音频输出":@"Chọn đầu ra âm thanh";
    }
    CGFloat w=self.bounds.size.width;
    CCPMusicFrames a=e.music;
    _body.frame=CGRectMake(0,0,w,e.height);_body.layer.cornerRadius=fmin(33,e.height*.13);
    _device.font=[UIFont systemFontOfSize:fmax(10,a.font*.71) weight:UIFontWeightSemibold];
    _device.frame=CGRectMake(a.labelX,e.deviceY-e.deviceH*.5,a.labelWidth,e.deviceH);
    _disk.frame=CGRectMake(e.routeX-19,e.routeY-19,38,38);_disk.layer.cornerRadius=19;
    _audio.frame=CGRectMake(e.routeX-22,e.routeY-22,44,44);
    CGRect row=CGRectMake((w-e.footerW)/2,e.footerY-e.footerH/2,e.footerW,e.footerH);
    _pill.frame=row;_pill.layer.cornerRadius=e.footerH*.5;_video.frame=row;
    CGFloat length=fmin(ceil(_name.intrinsicContentSize.width)+1,e.footerW-55);
    CGFloat start=(w-length-33)/2;
    _rooms.frame=CGRectMake(start,e.footerY-14,24,28);
    _name.frame=CGRectMake(start+33,e.footerY-13,length,26);
    CGFloat pad=e.volumeInset;
    _low.frame=CGRectMake(pad-33,e.volumeY-12,21,24);
    _high.frame=CGRectMake(w-pad+9,e.volumeY-12,26,24);
    _volume.frame=CGRectMake(pad,e.volumeY-18,w-2*pad,36);
}
@end
