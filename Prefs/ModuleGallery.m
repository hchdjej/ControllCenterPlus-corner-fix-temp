#import "Language84.h"
#import "ModuleGallery.h"
#import "ModuleGIFTargets.h"
#import "ModuleGIFLeft.h"
#import "StackOptions.h"
#import "ModuleGIFBudget.h"
#import "MusicArtImport.h"
#import "ConnectionTile.h"
#import "SliderReadout.h"
#import <PhotosUI/PhotosUI.h>
#import <ImageIO/ImageIO.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <objc/runtime.h>

static void message(UIViewController *owner,NSString *title,NSString *body) {
    if (!owner.viewIfLoaded.window || owner.presentedViewController) return;
    UIAlertController *a=[UIAlertController alertControllerWithTitle:title message:body preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:CCText84(@"Đóng") style:UIAlertActionStyleDefault handler:nil]];
    [owner presentViewController:a animated:YES completion:nil];
}
static NSString *clean(NSString *s) {
    NSString *name=[[s componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet] componentsJoinedByString:@" "];
    name=[name stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    return name.length>60?[name substringToIndex:NSMaxRange([name rangeOfComposedCharacterSequenceAtIndex:59])]:name;
}
NSString *CCGIFName(NSString *token) {
    NSURL *url=[CCGIFURL(token) URLByAppendingPathComponent:@"name.txt"];
    if (!url) return nil;
    NSNumber *length=nil;
    if (![url getResourceValue:&length forKey:NSURLFileSizeKey error:nil] || length.unsignedLongLongValue>4096) return nil;
    NSString *s=[NSString stringWithContentsOfURL:url encoding:NSUTF8StringEncoding error:nil];
    return clean(s);
}
static void prepareCompactGIF(NSData *data,NSURL *folder) {
    CCPMArtHeader h;
    if (data.length<sizeof(h)) return;
    [data getBytes:&h length:sizeof(h)];
    CCPMArtHeader target=CCGIFCompactPlan(h);
    if (!target.side) return;
    NSMutableData *out=[NSMutableData dataWithLength:CCGIFLength(target)];
    NSMutableData *scratch=[NSMutableData dataWithLength:4*target.side*target.side];
    if (CCGIFCompactCopy(data.bytes,data.length,out.mutableBytes,out.length,scratch.mutableBytes,scratch.length))
        [out writeToURL:[folder URLByAppendingPathComponent:@"frames-compact"] atomically:YES];
}
static NSString *insertGIF(NSData *data,NSString *name) {
    CCPModuleFrames *frames=[[CCPModuleFrames alloc] initWithBytes:data];
    UIImage *poster=frames.poster;
    if (!poster) return nil;
    NSString *token=NSUUID.UUID.UUIDString;
    NSURL *dest=CCGIFURL(token);
    NSURL *temp=[CCGIFRoot() URLByAppendingPathComponent:[@"." stringByAppendingString:token] isDirectory:YES];
    NSFileManager *fm=NSFileManager.defaultManager;
    if (![fm createDirectoryAtURL:temp withIntermediateDirectories:YES attributes:@{NSFilePosixPermissions:@0700} error:nil]) return nil;
    if ([data writeToURL:[temp URLByAppendingPathComponent:@"frames"] atomically:YES] &&
        [UIImagePNGRepresentation(poster) writeToURL:[temp URLByAppendingPathComponent:@"thumb.png"] atomically:YES] &&
        [name writeToURL:[temp URLByAppendingPathComponent:@"name.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil]) {
        prepareCompactGIF(data,temp);
        if ([fm moveItemAtURL:temp toURL:dest error:nil]) return token;
    }
    [fm removeItemAtURL:temp error:nil];return nil;
}
@interface CCPModuleImporter : NSObject <PHPickerViewControllerDelegate>
@property(nonatomic,weak) UIViewController *owner;
@property(nonatomic,copy) void (^finished)(NSArray *);
@property(nonatomic,strong) NSProgress *progress;
@property(nonatomic,copy) NSArray<PHPickerResult *> *batch;
@property(nonatomic,strong) NSMutableArray *imported;
@property(nonatomic,copy) NSString *failure;
@property(nonatomic) NSUInteger index;
@end
@implementation CCPModuleImporter
- (void)dealloc { [_progress cancel]; }
- (void)open {
    if (_owner.presentedViewController || _batch) return;
    PHPickerConfiguration *c=[PHPickerConfiguration new];
    c.filter=PHPickerFilter.imagesFilter;
    c.selectionLimit=12;
    c.selection=PHPickerConfigurationSelectionOrdered;
    c.preferredAssetRepresentationMode=PHPickerConfigurationAssetRepresentationModeCurrent;
    PHPickerViewController *picker=[[PHPickerViewController alloc] initWithConfiguration:c];
    picker.delegate=self;
    [_owner presentViewController:picker animated:YES completion:nil];
}
- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    [picker dismissViewControllerAnimated:YES completion:^{
        if (!results.count || !self.owner.viewIfLoaded.window) return;
        self.batch=results;self.index=0;self.failure=nil;self.imported=[NSMutableArray new];
        [self advance];
    }];
}
- (void)advance {
    UIBarButtonItem *item=_owner.navigationItem.rightBarButtonItem;
    _progress=nil;
    if (_index>=_batch.count) {
        NSUInteger skipped=_batch.count-_imported.count;
        item.title=CCText84(@"Nhập");item.enabled=YES;_batch=nil;
        if (_imported.count) self.finished([_imported copy]);
        if (skipped) message(_owner,[NSString stringWithFormat:CCText84(@"Bỏ qua %lu ảnh"),(unsigned long)skipped],_failure);
        else if (![_owner isKindOfClass:NSClassFromString(@"CCPModuleEditor")])
            message(_owner,[NSString stringWithFormat:CCText84(@"Đã nhập %lu GIF"),(unsigned long)_imported.count],
                CCText84(@"Bật công tắc và chạm vào tên ô để chọn GIF."));
        return;
    }
    NSItemProvider *p=_batch[_index++].itemProvider;
    item.enabled=NO;item.title=[NSString stringWithFormat:@"%lu/%lu",(unsigned long)_index,(unsigned long)_batch.count];
    NSString *name=clean(p.suggestedName.lastPathComponent.stringByDeletingPathExtension);
    if (!name.length) name=[NSString stringWithFormat:@"GIF %@",[NSUUID.UUID.UUIDString substringToIndex:5]];
    __weak typeof(self) weak=self;
    // Read the original animated file and preserve all stored frame delays.
    _progress=CCGIFImportModule(p,^(NSData *bytes,NSString *error){
        if (!weak) return;
        if (!bytes) {weak.failure=error;[weak advance];return;}
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
            @autoreleasepool {
                CCPMArtHeader h={0};
                if (bytes.length>=sizeof(h)) [bytes getBytes:&h length:sizeof(h)];
                NSString *token=CCGIFValid(h,bytes.length)?insertGIF(bytes,name):nil;
                dispatch_async(dispatch_get_main_queue(),^{
                    CCPModuleImporter *v=weak;
                    if (token) [v.imported addObject:token];
                    else v.failure=h.count<2?CCText84(@"Hãy chọn GIF động trong album Ảnh. Ảnh tĩnh không được nhập."):CCText84(@"Không lưu được GIF. Hãy kiểm tra dung lượng trống.");
                    [v advance];
                });
            }
        });
    });
}
@end
void CCGIFAddImport(UIViewController *owner,void (^finished)(NSArray<NSString *> *)) {
    static char key;
    CCPModuleImporter *importer=[CCPModuleImporter new];importer.owner=owner;importer.finished=finished;
    objc_setAssociatedObject(owner,&key,importer,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    owner.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithTitle:CCText84(@"Nhập") style:UIBarButtonItemStyleDone
        target:importer action:@selector(open)];
}

static UILabel *label(NSString *text,CGFloat size,BOOL bold) {
    UILabel *l=[UILabel new];l.text=text;
    l.font=[UIFont systemFontOfSize:size weight:bold?UIFontWeightSemibold:UIFontWeightRegular];
    l.adjustsFontSizeToFitWidth=YES;l.minimumScaleFactor=.72;
    return l;
}
static UIStackView *stack(NSArray *views,BOOL vertical,CGFloat gap) {
    UIStackView *s=[[UIStackView alloc] initWithArrangedSubviews:views];
    s.axis=vertical?UILayoutConstraintAxisVertical:UILayoutConstraintAxisHorizontal;
    s.spacing=gap;if (!vertical) s.alignment=UIStackViewAlignmentCenter;
    return s;
}
// Preview the same left lane as a decorated 2×1 module, including a
// compact row in a 2×3 group. Actual theme artwork stays in SpringBoard.
static NSString *wideSampleTitle(int slot,int mode,NSDictionary *p) {
    if (!CCGIFWideButton(slot,164,76)) return nil;
    BOOL row=mode>=CCGIFRightDefault;
    if (CCPStackIsOn(p)) for (NSString *key in CCPStackRead(p)) {
        if (CCGIFTarget(key.UTF8String)==slot) {row=YES;break;}
    }
    for (int i=0;i<CCPStackCount;i++) {
        const char *bundle=CCPStackItems[i].bundle;
        int target=CCGIFLayoutTarget(bundle);
        if (target!=slot && !(slot==CCGIFQuickNote && target==26)) continue;
        CCModuleMatch match=CCMatchModule(bundle);
        BOOL wide=match.key && [p[@(match.key)] boolValue];
        if (slot==34) wide=[p[@"ccb2x1_AudioModule"] boolValue];
        if (row || wide) {
            if (slot==36) return CCText84(@"Truy cập được hướng dẫn");
            if (slot==CCGIFQuickNote) return CCText84(@"Ghi chú nhanh");
            return CCText84(@(CCPStackItems[i].title));
        }
    }
    return row?CCText84(@"GIF mặc định"):nil;
}
@interface CCPGIFSample : UIView
@property(nonatomic,strong) CCPModuleFrames *frames;
@property(nonatomic) int slot,mode;
@property(nonatomic,copy) NSDictionary *settings;
@property(nonatomic) CGFloat zoom,dx,dy;
@property(nonatomic) BOOL enlarged;
@property(nonatomic) BOOL offscreen;
@end
@implementation CCPGIFSample {
    UIView *_module;
    UIImageView *_fallback;
    CALayer *_gif,*_companion;
    CCPModuleRead *_companionRead;
    CCPModuleFrames *_companionFrames;
    int _companionMode;
    NSUInteger _companionRevision;
    UIImageView *_smallMark;
    UILabel *_value,*_name;
    NSString *_leftTitle;
    CALayer *_fill;
    CFTimeInterval _epoch;
    CCGIFProfile _playing;
    BOOL _paused,_lowPower;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.backgroundColor=UIColor.secondarySystemGroupedBackgroundColor;
        self.layer.cornerRadius=17;self.clipsToBounds=YES;
        _module=[UIView new];_module.clipsToBounds=YES;_module.layer.cornerCurve=kCACornerCurveContinuous;
        [self addSubview:_module];
        _fill=[CALayer layer];_fill.backgroundColor=[UIColor colorWithWhite:1 alpha:.28].CGColor;
        [_module.layer addSublayer:_fill];
        _fallback=[UIImageView new];_fallback.tintColor=UIColor.whiteColor;_fallback.contentMode=UIViewContentModeScaleAspectFit;
        [_module addSubview:_fallback];
        _gif=[CALayer layer];[_module.layer addSublayer:_gif];
        _value=label(nil,13,YES);_value.textColor=UIColor.whiteColor;_value.textAlignment=NSTextAlignmentCenter;
        _name=label(CCText84(@"Đã bật"),11,NO);_name.textColor=UIColor.lightGrayColor;
        [_module addSubview:_value];[_module addSubview:_name];
        for (NSString *name in @[NSProcessInfoPowerStateDidChangeNotification,UIAccessibilityReduceMotionStatusDidChangeNotification,NSProcessInfoThermalStateDidChangeNotification,
                                 UIApplicationDidBecomeActiveNotification,UIApplicationWillResignActiveNotification]) {
            [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(motion:) name:name object:nil];
        }
    }
    return self;
}
- (void)setSettings:(NSDictionary *)settings {
    _settings=[settings copy];
    if (!_epoch) _epoch=CACurrentMediaTime();
    _leftTitle=wideSampleTitle(_slot,_mode,_settings);
    [_companionRead cancel];_companionFrames=nil;
    NSUInteger revision=++_companionRevision;
    if (_leftTitle && CCGIFHasRight(_slot)) {
        if (!_companion) {
            _companion=[CALayer layer];[_module.layer addSublayer:_companion];
            _smallMark=[[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"sparkles"]];
            _smallMark.tintColor=UIColor.lightGrayColor;
            _smallMark.contentMode=UIViewContentModeScaleAspectFit;
            [_module addSubview:_smallMark];
        }
        BOOL right=_mode>=CCGIFRightDefault;
        int base=right?0:CCGIFRightDefault;
        NSString *gate=right?CCGIFGate(_slot):CCGIFKey(_slot,@"RightEnabled");
        _companionMode=base+_mode%3;
        NSString *asset=CCGIFToken(_settings[CCGIFVariant(_slot,_companionMode,@"Asset")]);
        if (!asset) {
            _companionMode=base;
            asset=CCGIFToken(_settings[CCGIFVariant(_slot,base,@"Asset")]);
        }
        if (asset && [_settings[gate] boolValue]) {
            __weak typeof(self) weak=self;
            _companionRead=[CCPModuleFrames load:asset completion:^(CCPModuleFrames *value){
                CCPGIFSample *sample=weak;
                if (!sample || revision!=sample->_companionRevision) return;
                sample->_companionFrames=value;
                [sample refreshPlayback];[sample setNeedsLayout];
            }];
        }
    }
    [self refreshPlayback];
    [self setNeedsLayout];
}
- (void)motion:(NSNotification *)notification {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(),^{ [self motion:notification]; });return;
    }
    if ([notification.name isEqual:UIApplicationWillResignActiveNotification]) _paused=YES;
    if ([notification.name isEqual:UIApplicationDidBecomeActiveNotification]) _paused=NO;
    [self refreshPlayback];
}
- (void)refreshPlayback {
    CCGIFProfile mode=CCGIFCurrentProfile(self.window && !_paused && !_offscreen && (_frames || _companionFrames));
    BOOL low=NSProcessInfo.processInfo.lowPowerModeEnabled;
    if (_playing==mode && low==_lowPower &&
        _gif.contents==(__bridge id)_frames.layerImage &&
        _companion.contents==(__bridge id)_companionFrames.layerImage) { _playing=mode;return; }
    _playing=mode;_lowPower=low;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    if (_companionFrames) [_companionFrames display:_companion profile:mode epoch:_epoch];
    else { [_companion removeAllAnimations];_companion.contents=nil; }
    if (_frames) [_frames display:_gif profile:mode epoch:_epoch];
    else { [_gif removeAllAnimations];_gif.contents=nil; }
    [CATransaction commit];
}
- (void)setOffscreen:(BOOL)offscreen {
    if (_offscreen==offscreen) return;
    _offscreen=offscreen;[self refreshPlayback];
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    [self refreshPlayback];[self setNeedsLayout];
}
- (void)setFrames:(CCPModuleFrames *)frames {
    _frames=frames;_epoch=CACurrentMediaTime();
    [self refreshPlayback];[self setNeedsLayout];
}
- (void)layoutSubviews {
    [super layoutSubviews];
    BOOL connection=_slot<6,slider=_slot==6 || _slot==7;
    BOOL split=connection && [_settings[CCPSplitEnabled] boolValue];
    BOOL round=connection && !split;
    BOOL square=slider && [_settings[CCPSquareEnabled] boolValue];
    BOOL wide=split ? CCPGridForOptions(_settings).cell[_slot].w==2 :
        (slider ? !square && [_settings[@"ccbSliderLandscapeEnabled"] boolValue] :
        _slot==CCGIFFlashlight && [_settings[@"ccb2x1_FlashlightModule"] boolValue]);
    if (_leftTitle) wide=YES;
    CGFloat w=round?54:wide?164:76,h=round?54:slider && !square && !wide?164:76;
    CGFloat factor=MIN((self.bounds.size.width-24)/w,(self.bounds.size.height-20)/h);
    if (!_enlarged) factor=MIN(factor,2.25);
    if (factor<=0) return;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    _module.bounds=CGRectMake(0,0,w,h);
    _module.center=CGPointMake(CGRectGetMidX(self.bounds),CGRectGetMidY(self.bounds));
    _module.transform=CGAffineTransformMakeScale(factor,factor);
    _module.layer.cornerRadius=round?w*.5:CCNumber([_settings[@"ccbRadiusEnabled"] boolValue]?_settings[@"ccbRadiusValue"]:nil,19,0,38);
    _module.backgroundColor=round?(_slot==0?UIColor.systemOrangeColor:(_slot==1 || _slot==5)?UIColor.systemGreenColor:UIColor.systemBlueColor):
        [UIColor colorWithWhite:.065 alpha:1];
    if (round && _mode==2) _module.backgroundColor=[UIColor colorWithWhite:1 alpha:.14];
    CGRect a=CGRectMake(w/2-16,h/2-16,32,32);
    _fill.hidden=!slider;
    _value.hidden=_name.hidden=YES;
    if (slider) {
        _fill.frame=wide?CGRectMake(0,0,w*.68,h):CGRectMake(0,h*.32,w,h*.68);
        CCSliderLayout l=square?CCPSquareForSize(_module.bounds.size,_settings):CCSliderContents(w,h,wide,YES,NO,13,0);
        a=CCSliderRect(l.glyph);
        if ([_settings[@"ccbSliderPercentEnabled"] boolValue]) {
            _value.hidden=NO;_value.text=@"68%";_value.textAlignment=NSTextAlignmentCenter;
            _value.frame=square?CCSliderRect(l.number):wide?CGRectMake(76,25,75,26):CGRectMake(0,39,w,28);
        }
    } else if (split) {
        a=CCSliderRect(CCPIconBox(w,h,wide,UIScreen.mainScreen.scale));
        a=CGRectInset(a,a.size.width*.15,a.size.height*.15);
        if (wide) {
            _name.hidden=_value.hidden=NO;_value.textAlignment=NSTextAlignmentLeft;
            _value.text=CCPFullName(_slot);_value.frame=CGRectMake(61,20,96,19);_name.frame=CGRectMake(61,39,94,17);
        }
    } else if (_leftTitle) {
        CCGIFBox origin=CCGIFLeftAnchor(w,h);
        a=CGRectMake(origin.x,origin.y,origin.side,origin.side);
        _name.hidden=_value.hidden=NO;
        _value.textAlignment=NSTextAlignmentLeft;
        _value.text=_leftTitle;
        _name.text=(_mode%3)==1?CCText84(@"Đã bật"):(_mode%3)==2?CCText84(@"Đã tắt"):CCText84(@"GIF mặc định");
        _value.frame=CGRectMake(71,18,85,22);
        _name.frame=CGRectMake(71,40,31,18);
        _name.minimumScaleFactor=.48;
        if (!(_mode%3)) _name.text=@"GIF";
    } else if (round) a=CGRectInset(_module.bounds,w*.19,h*.19);
    if (CCGIFCorner(_slot)) a=CGRectMake(6,6,25,25);
    if (!_fallback.image) {
        static NSString *const symbols[]={
            @"",
            @"",
            @"",
            @"",
            @"",
            @"",
            @"speaker.wave.3.fill",
            @"sun.max.fill",
            @"flashlight.on.fill",
            @"qrcode.viewfinder",
            @"lock.rotation",
            @"rectangle.on.rectangle",
            @"moon.fill",
            @"circle.lefthalf.filled",
            @"bell.slash.fill",
            @"battery.25",
            @"record.circle",
            @"shazam.logo",
            @"music.note",
            @"music.note.list",
            @"timer",
            @"alarm.fill",
            @"stopwatch.fill",
            @"plus.forwardslash.minus",
            @"camera.fill",
            @"waveform",
            @"note.text",
            @"square.and.pencil",
            @"wallet.pass.fill",
            @"house.fill",
            @"appletvremote.gen4.fill",
            @"bell.badge.fill",
            @"textformat.size",
            @"accessibility",
            @"ear",
            @"magnifyingglass",
            @"lock.rectangle",
            @"waveform.circle",
            @"ear.and.waveform",
            @"mic.fill",
            @"wave.3.right.circle",
            @"moon.stars.fill",
            @"car.fill",
            @"keyboard",
            @"rectangle.3.group",
            @"mic.circle.fill",
            @"video.fill",
            @"applewatch",
            @"captions.bubble",
            @"character.book.closed",
            @"safari.fill",
        };
        NSString *symbol=(unsigned)_slot<CCGIFKnown?symbols[_slot]:@"square.grid.2x2";
        _fallback.image=connection?CCPConnectionGlyph(_slot):([UIImage systemImageNamed:symbol] ?: [UIImage systemImageNamed:@"square.grid.2x2"]);
    }
    BOOL right=_mode>=CCGIFRightDefault;
    _fallback.frame=a;_fallback.hidden=(right?_companionFrames:_frames)!=nil;
    _smallMark.hidden=!_leftTitle || (right?_frames:_companionFrames)!=nil;
    CCGIFBox mark=CCGIFRightAnchor(w,h);
    if (_leftTitle) {
        CGSize size=_module.bounds.size;
        _smallMark.frame=CCGIFRightFrame(size,mark,100,0,0);
        double z=CCNumber(_settings[CCGIFVariant(_slot,_companionMode,@"Scale")],100,25,400);
        double x=CCNumber(_settings[CCGIFVariant(_slot,_companionMode,@"X")],0,-64,64);
        double y=CCNumber(_settings[CCGIFVariant(_slot,_companionMode,@"Y")],0,-64,64);
        _gif.frame=right?CCGIFRightFrame(size,mark,_zoom,_dx,_dy):CCGIFLeftFrame(size,a,_zoom,_dx,_dy);
        _companion.frame=right?CCGIFLeftFrame(size,a,z,x,y):CCGIFRightFrame(size,mark,z,x,y);
    } else _gif.frame=CCGIFRect(_module.bounds.size,a,_zoom,_dx,_dy);
    [CATransaction commit];
}
@end

// A row owns its outstanding read. Reuse cancels queued work and invalidates
// even a completion already dispatched to the main queue.
@interface CCPGIFGalleryCell : UITableViewCell
@property(nonatomic,strong) NSOperation *thumbnailRead;
@property(nonatomic,copy) NSString *token;
@end
@implementation CCPGIFGalleryCell
- (void)prepareForReuse {
    [super prepareForReuse];
    [_thumbnailRead cancel];_thumbnailRead=nil;_token=nil;
}
- (void)dealloc { [_thumbnailRead cancel]; }
@end

// New imports can have 384 px RGBA posters. A poorly compressible one
// exceeds 256 KiB. Bound both encoded bytes and pixel dimensions.
static BOOL validGIFThumbnailLength(unsigned long long bytes) {
    return bytes>0 && bytes<=1024u*1024u;
}
static BOOL validGIFThumbnailSize(unsigned long long width,unsigned long long height) {
    return width>0 && height>0 && width<=CCGIFSharpCell && height<=CCGIFSharpCell;
}
static UIImage *galleryThumbnail(NSString *token) {
    NSURL *url=[CCGIFURL(token) URLByAppendingPathComponent:@"thumb.png"];
    NSNumber *size=nil;
    if (![url getResourceValue:&size forKey:NSURLFileSizeKey error:nil] ||
        !validGIFThumbnailLength(size.unsignedLongLongValue)) return nil;
    CGImageSourceRef source=CGImageSourceCreateWithURL((__bridge CFURLRef)url,NULL);
    if (!source) return nil;
    CGImageRef thumb=NULL;
    if (CGImageSourceGetCount(source)==1) {
        NSDictionary *meta=CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(source,0,NULL));
        NSNumber *width=meta[(__bridge NSString *)kCGImagePropertyPixelWidth];
        NSNumber *height=meta[(__bridge NSString *)kCGImagePropertyPixelHeight];
        if (validGIFThumbnailSize(width.unsignedLongLongValue,height.unsignedLongLongValue)) {
            NSDictionary *options=@{(__bridge NSString *)kCGImageSourceThumbnailMaxPixelSize:@(CCGIFHDCell),
                (__bridge NSString *)kCGImageSourceCreateThumbnailFromImageAlways:@YES,
                (__bridge NSString *)kCGImageSourceShouldCacheImmediately:@YES};
            thumb=CGImageSourceCreateThumbnailAtIndex(source,0,(__bridge CFDictionaryRef)options);
        }
    }
    CFRelease(source);
    if (!thumb) return nil;
    UIImage *image=[UIImage imageWithCGImage:thumb];
    CGImageRelease(thumb);
    return image;
}
static BOOL currentGalleryRead(NSUInteger scan,NSUInteger revision,NSUInteger row,NSUInteger count,
                               NSOperation *job,NSOperation *owner) {
    return scan==revision && row<count && job && job==owner;
}
@interface CCPModuleEditor : UIViewController <UITableViewDelegate,UITableViewDataSource>
@property(nonatomic) int slot,mode;
@end
@implementation CCPModuleEditor {
    UITableView *_list;
    CCPGIFSample *_sample;
    UIButton *_reset;
    UISlider *_sliders[3];
    UILabel *_numbers[3];
    NSArray<NSString *> *_tokens;
    NSString *_current;
    NSArray<UIBarButtonItem *> *_actions;
    NSDictionary *_settings;
    BOOL _dirty;
    NSUInteger _revision;
    CCPModuleRead *_read;
    NSCache<NSString *,UIImage *> *_thumbs;
    NSOperationQueue *_thumbnailQueue;
    NSMutableDictionary<NSString *,NSString *> *_names;
    NSUInteger _listRevision;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor=UIColor.systemGroupedBackgroundColor;
    self.navigationItem.largeTitleDisplayMode=UINavigationItemLargeTitleDisplayModeNever;
    __weak typeof(self) weak=self;
    CCGIFAddImport(self,^(NSArray *tokens){
        [weak loadList];
        [weak select:tokens.firstObject];
    });
    UIToolbar *bar=[UIToolbar new];bar.translatesAutoresizingMaskIntoConstraints=NO;
    UIBarButtonItem *preview=[[UIBarButtonItem alloc] initWithTitle:CCText84(@"Xem trước") style:UIBarButtonItemStylePlain target:self action:@selector(enlarge)];
    UIBarButtonItem *rename=[[UIBarButtonItem alloc] initWithTitle:CCText84(@"Đổi tên") style:UIBarButtonItemStylePlain target:self action:@selector(renameGIF)];
    UIBarButtonItem *remove=[[UIBarButtonItem alloc] initWithTitle:CCText84(@"Xoá") style:UIBarButtonItemStylePlain target:self action:@selector(deleteGIF)];
    remove.tintColor=UIColor.systemRedColor;
    _actions=@[preview,rename,remove];
    bar.items=@[preview,[UIBarButtonItem flexibleSpaceItem],rename,[UIBarButtonItem flexibleSpaceItem],remove];
    [self.view addSubview:bar];
    _thumbs=[NSCache new];_thumbs.countLimit=36;_thumbs.totalCostLimit=2*1024*1024;
    _names=[NSMutableDictionary new];
    _thumbnailQueue=[NSOperationQueue new];
    _thumbnailQueue.name=@"com.saoqiang.controllcenter.module-gif.thumbnails";
    _thumbnailQueue.maxConcurrentOperationCount=1;
    _thumbnailQueue.qualityOfService=NSQualityOfServiceUserInitiated;
    _list=[[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped];
    [_list registerClass:CCPGIFGalleryCell.class forCellReuseIdentifier:@"GIF"];
    _list.translatesAutoresizingMaskIntoConstraints=NO;_list.dataSource=self;_list.delegate=self;
    _list.sectionHeaderTopPadding=0;_list.rowHeight=58;_list.delaysContentTouches=NO;
    [self.view addSubview:_list];
    UILayoutGuide *safe=self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [bar.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor],[bar.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor],
        [bar.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor],[bar.heightAnchor constraintEqualToConstant:48],
        [_list.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor],[_list.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor],
        [_list.topAnchor constraintEqualToAnchor:safe.topAnchor],[_list.bottomAnchor constraintEqualToAnchor:bar.topAnchor]]];
    _list.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentNever;
    _settings=CCRead();
    _current=CCGIFToken(_settings[CCGIFVariant(_slot,_mode,@"Asset")]);
    UIView *header=[[UIView alloc] initWithFrame:CGRectMake(0,0,self.view.bounds.size.width,450)];
    _sample=[CCPGIFSample new];_sample.slot=_slot;_sample.mode=_mode;_sample.settings=_settings;
    [_sample.heightAnchor constraintEqualToConstant:154].active=YES;
    UIButton *reset=[UIButton buttonWithType:UIButtonTypeSystem];_reset=reset;
    reset.configuration=UIButtonConfiguration.tintedButtonConfiguration;
    [reset setTitle:CCText84(@"Đặt lại") forState:UIControlStateNormal];
    [reset addTarget:self action:@selector(resetValues) forControlEvents:UIControlEventTouchUpInside];
    [reset setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    UIStackView *title=stack(@[label(CCText84(@"Vị trí và kích thước"),17,YES),reset],NO,8);
    UIStackView *card=stack(@[],YES,6);
    card.backgroundColor=UIColor.secondarySystemGroupedBackgroundColor;card.layer.cornerRadius=17;
    card.layoutMarginsRelativeArrangement=YES;card.layoutMargins=UIEdgeInsetsMake(11,14,11,14);
    for (int i=0;i<3;i++) {
        NSString *caption=@[CCText84(@"Kích thước GIF"),CCText84(@"Trái / Phải"),CCText84(@"Lên / Xuống")][i];
        _numbers[i]=label(nil,15,NO);_numbers[i].textAlignment=NSTextAlignmentRight;
        _numbers[i].font=[UIFont monospacedDigitSystemFontOfSize:15 weight:UIFontWeightRegular];
        [_numbers[i].widthAnchor constraintEqualToConstant:70].active=YES;
        [card addArrangedSubview:stack(@[label(caption,15,NO),_numbers[i]],NO,6)];
        UISlider *s=[UISlider new];_sliders[i]=s;s.accessibilityLabel=caption;
        s.minimumValue=i?-64:25;s.maximumValue=i?64:400;
        [s addTarget:self action:@selector(changed:) forControlEvents:UIControlEventValueChanged];
        [s addTarget:self action:@selector(commit) forControlEvents:UIControlEventTouchUpInside|UIControlEventTouchUpOutside|UIControlEventTouchCancel];
        [card addArrangedSubview:s];
    }
    NSString *caption=_mode>=CCGIFRightDefault?CCText84(@"Xem trước · GIF bên phải"):wideSampleTitle(_slot,_mode,_settings)?CCText84(@"Xem trước · Biểu tượng bên trái"):CCText84(@"Xem trực tiếp");
    UIStackView *body=stack(@[label(caption,17,YES),_sample,title,card],YES,10);
    body.translatesAutoresizingMaskIntoConstraints=NO;[header addSubview:body];
    [NSLayoutConstraint activateConstraints:@[
        [body.leadingAnchor constraintEqualToAnchor:header.leadingAnchor constant:18],
        [body.trailingAnchor constraintEqualToAnchor:header.trailingAnchor constant:-18],
        [body.topAnchor constraintEqualToAnchor:header.topAnchor constant:12],
        [body.bottomAnchor constraintEqualToAnchor:header.bottomAnchor constant:-8]]];
    _list.tableHeaderView=header;
    [self loadList];[self showCurrent];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(commitBeforeBackground:)
        name:UIApplicationWillResignActiveNotification object:nil];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    UIView *h=_list.tableHeaderView;
    if (!h || _list.bounds.size.width<=0) return;
    CGSize target=CGSizeMake(_list.bounds.size.width,UILayoutFittingCompressedSize.height);
    CGFloat height=ceil([h systemLayoutSizeFittingSize:target withHorizontalFittingPriority:UILayoutPriorityRequired
        verticalFittingPriority:UILayoutPriorityFittingSizeLevel].height);
    if (height>0 && (fabs(height-h.frame.size.height)>.5 || h.frame.size.width!=target.width)) {
        h.frame=CGRectMake(0,0,target.width,height);_list.tableHeaderView=h;
    }
}
- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    if (scrollView!=_list || !_sample.window) return;
    CGRect box=[_sample convertRect:_sample.bounds toView:scrollView];
    _sample.offscreen=!CGRectIntersectsRect(box,scrollView.bounds);
}
- (void)dealloc { [_read cancel];[_thumbnailQueue cancelAllOperations]; }
- (void)commitBeforeBackground:(NSNotification *)note { [self commit]; }
- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];[self commit];
}
- (void)loadList {
    NSUInteger scan=++_listRevision;
    [_thumbnailQueue cancelAllOperations];
    __weak typeof(self) weak=self;
    NSBlockOperation *scanWork=[NSBlockOperation new];
    __weak NSOperation *scanTicket=scanWork;
    [scanWork addExecutionBlock:^{
        @autoreleasepool {
            if (scanTicket.cancelled) return;
            NSArray *entries=[NSFileManager.defaultManager contentsOfDirectoryAtURL:CCGIFRoot()
                includingPropertiesForKeys:@[NSURLCreationDateKey] options:NSDirectoryEnumerationSkipsHiddenFiles error:nil];
            NSMutableDictionary *dates=[NSMutableDictionary new];
            for (NSURL *u in entries) {
                if (scanTicket.cancelled) return;
                NSString *key=CCGIFToken(u.lastPathComponent);
                if (!key) continue;
                NSDate *date=nil;[u getResourceValue:&date forKey:NSURLCreationDateKey error:nil];
                dates[key]=date?:NSDate.distantPast;
            }
            NSArray *tokens=[dates keysSortedByValueUsingComparator:^NSComparisonResult(NSDate *a,NSDate *b){return [b compare:a];}];
            dispatch_async(dispatch_get_main_queue(),^{
                CCPModuleEditor *editor=weak;
                if (!editor || scan!=editor->_listRevision) return;
                editor->_tokens=tokens;
                [editor->_list reloadData];
            });
        }
    }];
    [_thumbnailQueue addOperation:scanWork];
}
- (void)showCurrent {
    [_read cancel];_read=nil;
    NSUInteger ticket=++_revision;
    _sample.frames=nil;
    for (UIBarButtonItem *action in _actions) action.enabled=_current!=nil;
    _actions.firstObject.enabled=NO;
    for(int i=0;i<3;i++) _sliders[i].enabled=_current!=nil;
    _reset.enabled=_current!=nil;
    // Reflect the same fallback as the live control, without modifying
    // the shared default when the user is editing an empty override.
    [self restoreValues];
    NSString *preview=_current ?: (_mode%3?CCGIFToken(_settings[CCGIFVariant(_slot,_mode-_mode%3,@"Asset")]):nil);
    if (!preview) return;
    __weak typeof(self) weak=self;
    _read=[CCPModuleFrames load:preview completion:^(CCPModuleFrames *frames){
        CCPModuleEditor *v=weak;
        if (!v || ticket!=v->_revision) return;
        v->_sample.frames=frames;v->_actions.firstObject.enabled=frames!=nil;
        if (!frames) message(v,CCText84(@"Không đọc được GIF"),CCText84(@"Hãy chọn ảnh khác hoặc nhập lại từ Ảnh."));
    }];
}
- (void)select:(NSString *)key {
    [self commit];
    NSString *name=CCGIFVariant(_slot,_mode,@"Asset");
    BOOL ok=CCMutate(^(NSMutableDictionary *p){if (key) p[name]=key;else [p removeObjectForKey:name];});
    _settings=CCRead();
    id stored=_settings[name];
    if (!ok || (key?![key isEqual:stored]:stored!=nil)) {
        message(self,CCText84(@"Không thể lưu"),CCText84(@"Hãy thử chọn lại GIF."));return;
    }
    _current=key;
    [self showCurrent];
    for (CCPGIFGalleryCell *visible in _list.visibleCells) [self markSelection:visible];
}
- (void)restoreValues {
    for(int i=0;i<3;i++){
        UISlider *s=_sliders[i];
        s.value=CCNumber(_settings[CCGIFVariant(_slot,_current?_mode:(_mode-_mode%3),(@[@"Scale",@"X",@"Y"])[i])],i?0:100,s.minimumValue,s.maximumValue);
    }
    [self draw];_dirty=NO;
}
- (void)draw {
    for(int i=0;i<3;i++) {
        NSString *s=[NSString stringWithFormat:i?@"%ld pt":@"%ld%%",lround(_sliders[i].value)];
        _numbers[i].text=s;_sliders[i].accessibilityValue=s;
    }
    _sample.zoom=_sliders[0].value;_sample.dx=_sliders[1].value;_sample.dy=_sliders[2].value;
    [_sample setNeedsLayout];
}
- (void)changed:(UISlider *)slider {
    slider.value=round(slider.value);_dirty=YES;[self draw];
    if (!slider.tracking) [self commit];
}
- (void)commit {
    if (!_dirty) return;
    _dirty=NO;
    if (!CCMutate(^(NSMutableDictionary *p){
        p[CCGIFVariant(self->_slot,self->_mode,@"Scale")]=@(self->_sample.zoom);
        p[CCGIFVariant(self->_slot,self->_mode,@"X")]=@(self->_sample.dx);
        p[CCGIFVariant(self->_slot,self->_mode,@"Y")]=@(self->_sample.dy);
    })) {
        [self restoreValues];message(self,CCText84(@"Không lưu được vị trí"),CCText84(@"Vui lòng thử lại."));
    } else _settings=CCRead();
}
- (void)resetValues {
    _sliders[0].value=100;_sliders[1].value=0;_sliders[2].value=0;
    _dirty=YES;[self draw];[self commit];
}
- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    return _tokens?_tokens.count+1:0;
}
- (NSString *)tableView:(UITableView *)table titleForFooterInSection:(NSInteger)section {
    if (!_tokens) return nil;
    NSString *tip=!_tokens.count?CCText84(@"Chạm Nhập ở góc trên bên phải để chọn GIF động từ Ảnh."):CCText84(@"Chọn GIF để áp dụng ngay. Các ô dùng chung thư viện GIF.");
    if (_mode>=CCGIFRightDefault) return [tip stringByAppendingFormat:@"\n%@",CCText84(@"GIF thay hình nhỏ bên phải của ô 2×1. Tắt công tắc này để hiện lại hình của chủ đề.")];
    if (!wideSampleTitle(_slot,_mode,_settings)) return tip;
    return [tip stringByAppendingFormat:@"\n%@",CCText84(@"GIF chỉ thay biểu tượng bên trái. Kích thước và vị trí được giới hạn để giữ phần chữ bên phải.")];
}
- (void)markSelection:(CCPGIFGalleryCell *)cell {
    cell.accessoryType=(_current==cell.token || [_current isEqual:cell.token])?
        UITableViewCellAccessoryCheckmark:UITableViewCellAccessoryNone;
}
- (void)tableView:(UITableView *)t willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)path {
    [self markSelection:(CCPGIFGalleryCell *)cell];
}
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)path {
    CCPGIFGalleryCell *cell=[t dequeueReusableCellWithIdentifier:@"GIF" forIndexPath:path];
    NSString *token=(NSUInteger)path.row<_tokens.count?_tokens[path.row]:nil;
    UIListContentConfiguration *config=UIListContentConfiguration.cellConfiguration;
    BOOL fallback=(_mode%3) && CCGIFToken(_settings[CCGIFVariant(_slot,_mode-_mode%3,@"Asset")]);
    NSString *name=token?_names[token]:nil;
    config.text=token?(name?:@"GIF"):(fallback?CCText84(@"Dùng GIF mặc định"):_mode>=CCGIFRightDefault?CCText84(@"Dùng hình gốc bên phải"):CCText84(@"Dùng biểu tượng gốc"));
    config.textProperties.numberOfLines=1;
    config.imageProperties.reservedLayoutSize=CGSizeMake(74,46);
    config.imageProperties.maximumSize=CGSizeMake(74,46);
    if (token) {
        UIImage *cached=[_thumbs objectForKey:token];
        config.image=cached;
        if (!cached || !name) {
            NSUInteger scan=_listRevision;
            __weak CCPGIFGalleryCell *target=cell;
            __weak typeof(self) weak=self;
            NSBlockOperation *job=[NSBlockOperation new];
            __weak NSOperation *ticket=job;
            cell.thumbnailRead=job;
            [job addExecutionBlock:^{
                @autoreleasepool {
                    if (ticket.cancelled) return;
                    NSString *title=name?:CCGIFName(token)?:@"GIF";
                    if (ticket.cancelled) return;
                    UIImage *image=cached?:galleryThumbnail(token);
                    if (ticket.cancelled) return;
                    dispatch_async(dispatch_get_main_queue(),^{
                        CCPModuleEditor *editor=weak;
                        CCPGIFGalleryCell *visible=target;
                        NSOperation *read=ticket;
                        if (!editor || read.cancelled ||
                            !currentGalleryRead(scan,editor->_listRevision,path.row,editor->_tokens.count,read,visible.thumbnailRead) ||
                            ![editor->_tokens[path.row] isEqual:token]) return;
                        visible.thumbnailRead=nil;
                        if (image && !cached)
                            [editor->_thumbs setObject:image forKey:token cost:CGImageGetBytesPerRow(image.CGImage)*CGImageGetHeight(image.CGImage)];
                        if (!editor->_names[token]) editor->_names[token]=title;
                        UIListContentConfiguration *updated=[config copy];
                        updated.text=editor->_names[token];updated.image=image;
                        visible.contentConfiguration=updated;
                    });
                }
            }];
            [_thumbnailQueue addOperation:job];
        }
    } else config.image=[UIImage systemImageNamed:@"arrow.uturn.backward.circle"];
    cell.contentConfiguration=config;
    cell.token=token;
    [self markSelection:cell];
    return cell;
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)path {
    [t deselectRowAtIndexPath:path animated:YES];
    if (!_tokens || (NSUInteger)path.row>_tokens.count) return;
    CCPGIFGalleryCell *visible=(CCPGIFGalleryCell *)[t cellForRowAtIndexPath:path];
    NSString *key=(NSUInteger)path.row<_tokens.count?_tokens[path.row]:nil;
    if (visible && (visible.token==key || [visible.token isEqual:key])) [self select:key];
}
- (void)enlarge {
    if (!_sample.frames) return;
    UIViewController *vc=[UIViewController new];
    vc.title=self.title;
    CCPGIFSample *v=[CCPGIFSample new];v.enlarged=YES;v.slot=_slot;v.mode=_mode;v.settings=_settings;
    v.frames=_sample.frames;v.zoom=_sample.zoom;v.dx=_sample.dx;v.dy=_sample.dy;
    vc.view=v;[self.navigationController pushViewController:vc animated:YES];
}
- (void)renameGIF {
    NSString *key=_current;
    if (!key) return;
    if (_names[key]) { [self renameToken:key title:_names[key]];return; }
    __weak typeof(self) weak=self;
    NSUInteger scan=_listRevision;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
        NSString *title=CCGIFName(key);
        dispatch_async(dispatch_get_main_queue(),^{
            CCPModuleEditor *editor=weak;
            if (editor && editor->_listRevision==scan && [editor->_current isEqual:key] &&
                editor.viewIfLoaded.window && !editor.presentedViewController)
                [editor renameToken:key title:editor->_names[key]?:title];
        });
    });
}
- (void)renameToken:(NSString *)key title:(NSString *)title {
    UIAlertController *a=[UIAlertController alertControllerWithTitle:CCText84(@"Đổi tên GIF") message:nil preferredStyle:UIAlertControllerStyleAlert];
    [a addTextFieldWithConfigurationHandler:^(UITextField *f){f.text=title;f.clearButtonMode=UITextFieldViewModeWhileEditing;}];
    [a addAction:[UIAlertAction actionWithTitle:CCText84(@"Huỷ") style:UIAlertActionStyleCancel handler:nil]];
    UITextField *field=a.textFields.firstObject;
    [a addAction:[UIAlertAction actionWithTitle:CCText84(@"Lưu") style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){
        NSString *name=clean(field.text);
        if (name.length && [name writeToURL:[CCGIFURL(key) URLByAppendingPathComponent:@"name.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil]) {
            self->_names[key]=name;
            [self->_list reloadData];
        } else message(self,CCText84(@"Không thể đổi tên"),CCText84(@"Hãy nhập tên khác."));
    }]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)deleteGIF {
    NSString *key=_current;
    if (!key) return;
    NSDictionary *p=CCRead();
    int count=0;
    for(int i=0;i<CCGIFCount;i++) for (int mode=0;mode<=CCGIFRightOff;mode++) if (CCGIFValidMode(i,mode))
        if ([p[CCGIFVariant(i,mode,@"Asset")] isEqual:key]) {count++;break;}
    NSString *body=[NSString stringWithFormat:CCText84(@"Gỡ GIF khỏi %d ô đang dùng và xoá khỏi thư viện của tweak. Ảnh gốc trong album được giữ nguyên."),count];
    UIAlertController *a=[UIAlertController alertControllerWithTitle:CCText84(@"Xoá GIF?") message:body preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:CCText84(@"Huỷ") style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:CCText84(@"Xoá") style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action){
        BOOL saved=CCMutate(^(NSMutableDictionary *values){
            for(int i=0;i<CCGIFCount;i++) for (int mode=0;mode<=CCGIFRightOff;mode++) if (CCGIFValidMode(i,mode)) {
                NSString *k=CCGIFVariant(i,mode,@"Asset");
                if ([values[k] isEqual:key]) [values removeObjectForKey:k];
            }
        });
        NSDictionary *after=CCRead();
        for(int i=0;i<CCGIFCount;i++) for (int mode=0;mode<=CCGIFRightOff;mode++) if (CCGIFValidMode(i,mode))
            if ([after[CCGIFVariant(i,mode,@"Asset")] isEqual:key]) saved=NO;
        if (!saved) { message(self,CCText84(@"Không thể gỡ GIF"),CCText84(@"Hãy thử lại."));return; }
        [self->_thumbs removeObjectForKey:key];
        self->_current=nil;self->_settings=after;self->_sample.settings=after;
        if (![NSFileManager.defaultManager removeItemAtURL:CCGIFURL(key) error:nil])
            message(self,CCText84(@"Đã gỡ GIF"),CCText84(@"Chưa thể xoá tệp khỏi thư viện."));
        [self->_names removeObjectForKey:key];
        NSMutableArray *remaining=[self->_tokens mutableCopy];
        [remaining removeObject:key];
        self->_tokens=remaining;
        [self loadList];[self->_list reloadData];[self showCurrent];
    }]];
    [self presentViewController:a animated:YES completion:nil];
}
@end
UIViewController *CCGIFGallery(int slot,int mode,NSString *title) {
    if (!CCGIFValidMode(slot,mode)) return nil;
    CCPModuleEditor *editor=[CCPModuleEditor new];editor.slot=slot;editor.mode=mode;editor.title=title;
    return editor;
}
