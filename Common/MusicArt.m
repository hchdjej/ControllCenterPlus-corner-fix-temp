#import "MusicArt.h"
#import "ModuleGIFPlayback.h"
#import "Cadence84.h"
#import <QuartzCore/QuartzCore.h>

NSString *CCPMArtKey(CCPMArtSlot slot) {
    switch (slot) {
        case CCPMPrevious: return @"ccbMusicPreviousAsset";
        case CCPMPlay: return @"ccbMusicPlayAsset";
        case CCPMPause: return @"ccbMusicPauseAsset";
        case CCPMNext: return @"ccbMusicNextAsset";
        default: return nil;
    }
}
NSString *CCPMArtToken(id value) {
    if (![value isKindOfClass:NSString.class] || [value length]!=36) return nil;
    NSUUID *identifier=[[NSUUID alloc] initWithUUIDString:value];
    return [identifier.UUIDString isEqual:value] ? value : nil;
}
NSURL *CCPMArtFolder(void) {
    return [NSURL fileURLWithPath:@"/var/mobile/Library/Application Support/ControllCenter Plus/MusicPlus/Buttons" isDirectory:YES];
}
NSURL *CCPMArtURL(NSString *token) {
    if (!CCPMArtToken(token)) return nil;
    return [CCPMArtFolder() URLByAppendingPathComponent:[token stringByAppendingPathExtension:@"mpart"]];
}

NSURL *CCPMCornerURL(NSString *token) {
    if (!CCPMArtToken(token)) return nil;
    NSURL *folder=[CCPMArtFolder().URLByDeletingLastPathComponent URLByAppendingPathComponent:@"GIF" isDirectory:YES];
    return [folder URLByAppendingPathComponent:[token stringByAppendingPathExtension:@"mpgif"]];
}
static NSString *const animationKey=@"com.saoqiang.musicplus.gif";
@implementation CCPMButtonArt {
    NSArray *_frames;
    NSArray<NSNumber *> *_times;
    NSTimeInterval _duration;
    double _captureKeys96[CCPMArtFrameLimit];
    unsigned _shortest114;
}
- (BOOL)animated { return _frames.count>1; }
+ (void)stopOn:(UIImageView *)view {
    [view.layer removeAnimationForKey:animationKey];
}
- (void)applyTo:(UIImageView *)view animate:(BOOL)animate {
    BOOL changed=view.image!=self.poster;
    if (changed || !animate || !self.animated) [CCPMButtonArt stopOn:view];
    if (changed) view.image=self.poster;
    if (!animate || !self.animated || [view.layer animationForKey:animationKey]) return;
    CAKeyframeAnimation *loop=[CAKeyframeAnimation animationWithKeyPath:@"contents"];
    // A short-delay button can use ProMotion without changing its period.
    // The decorative corner and manual capture clocks keep their own budgets.
    UIScreen *screen=view.window.screen ?: UIScreen.mainScreen;
    NSProcessInfo *power=NSProcessInfo.processInfo;
    unsigned maximum=CCPDisplay84((int)screen.maximumFramesPerSecond,
        power.lowPowerModeEnabled,power.thermalState>=NSProcessInfoThermalStateSerious);
    if (maximum>=10)
        loop.preferredFrameRateRange=CAFrameRateRangeMake(10,maximum,CCGIFPreferredHz(_shortest114,maximum));
    loop.values=_frames;
    loop.keyTimes=_times;
    loop.calculationMode=kCAAnimationDiscrete;
    loop.duration=_duration;
    loop.repeatCount=HUGE_VALF;
    [view.layer addAnimation:loop forKey:animationKey];
}

- (void)showCaptureFrame96:(UIImageView *)view elapsed:(double)elapsed rate:(unsigned)rate {
    if (!self.animated) return;
    unsigned i=CCPMCaptureFrame96(_captureKeys96,(unsigned)_frames.count,_duration,rate,elapsed);
    CGImageRef frame=(__bridge CGImageRef)_frames[i];
    if (view.image.CGImage!=frame) view.image=[UIImage imageWithCGImage:frame];
}
// No timer, image decode or file access on the display link. Select a
// smaller set of existing CGImages under load and retain original key times.
- (void)showCorner:(UIImageView *)view rate:(unsigned)rate {
    if (!rate) { [self applyTo:view animate:NO];return; }
    if (view.image==self.poster && [view.layer animationForKey:animationKey]) return;
    view.image=self.poster;
    if (![self animated]) return;
    NSMutableArray *images=[NSMutableArray array],*keys=[NSMutableArray array];
    double timing[CCPMArtFrameLimit];
    unsigned indices[CCPMArtFrameLimit];
    unsigned count=(unsigned)_frames.count;
    if (count>CCPMArtFrameLimit) return;
    for (unsigned i=0;i<count;i++) timing[i]=_times[i].doubleValue;
    unsigned n=CCPMCornerKeys(timing,count,_duration,rate,indices);
    if (n<2) return;
    for (unsigned j=0;j<n;j++) {
        [images addObject:_frames[indices[j]]];
        [keys addObject:_times[indices[j]]];
    }
    CAKeyframeAnimation *loop=[CAKeyframeAnimation animationWithKeyPath:@"contents"];
    [keys addObject:@1.0];
    loop.values=images; loop.keyTimes=keys;
    loop.duration=_duration;
    loop.calculationMode=kCAAnimationDiscrete;loop.repeatCount=HUGE_VALF;
    [view.layer addAnimation:loop forKey:animationKey];
}
static void releaseFrame(void *context,const void *data,size_t size) {
    CFRelease((CFTypeRef)context);
}
- (instancetype)initWithData:(NSData *)data corner:(BOOL)corner icon:(NSInteger)icon {
    if (!(self=[super init]) || data.length<sizeof(CCPMArtHeader)) return nil;
    CCPMArtHeader header;
    [data getBytes:&header length:sizeof(header)];
    if ((corner?CCPMCornerLength(header):CCPMArtLength(header))!=data.length) return nil;
    uint32_t delays[CCPMArtFrameLimit];
    double keys[CCPMArtFrameLimit];
    size_t timeBytes=header.count*sizeof(uint32_t);
    [data getBytes:delays range:NSMakeRange(sizeof(header),timeBytes)];
    if (!CCPMArtTimes(delays,header.count,keys,&_duration)) return nil;
    _shortest114=delays[0];
    for (unsigned i=1;i<header.count;i++) if (delays[i]<_shortest114) _shortest114=delays[i];
    const uint8_t *pixels=(const uint8_t *)data.bytes+sizeof(header)+timeBytes;
    if (icon==2) header.count=1; // Timing table and pixel offset already validated.
    size_t row=4*header.side, frameBytes=row*header.side;
    NSMutableArray *frames=[NSMutableArray arrayWithCapacity:header.count];
    NSMutableArray *times=[NSMutableArray arrayWithCapacity:header.count];
    CGColorSpaceRef rgb=CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    if (!rgb) return nil;
    for (NSUInteger i=0;i<header.count;i++) {
        // Each CGImage can outlive its owner while Core Animation is drawing.
        void *retained=(__bridge_retained void *)data;
        CGDataProviderRef provider=CGDataProviderCreateWithData(retained,pixels+i*frameBytes,frameBytes,releaseFrame);
        if (!provider) { CFRelease((CFTypeRef)retained); break; }
        CGImageRef image=CGImageCreate(header.side,header.side,8,32,row,rgb,
            kCGBitmapByteOrder32Little|kCGImageAlphaPremultipliedFirst,provider,NULL,true,kCGRenderingIntentDefault);
        CGDataProviderRelease(provider);
        if (!image) break;
        // Only the settings row needs a reduced copy. Do this off the main
        // thread. The large mapped input is released after making the icon.
        if (icon && header.side>96) {
            CGContextRef ctx=CGBitmapContextCreate(NULL,96,96,8,96*4,rgb,
                kCGBitmapByteOrder32Little|kCGImageAlphaPremultipliedFirst);
            if (!ctx) { CGImageRelease(image); break; }
            CGContextSetInterpolationQuality(ctx,kCGInterpolationHigh);
            CGContextClearRect(ctx,CGRectMake(0,0,96,96));
            CGContextDrawImage(ctx,CGRectMake(0,0,96,96),image);
            CGImageRelease(image);
            image=CGBitmapContextCreateImage(ctx);
            CGContextRelease(ctx);
            if (!image) break;
        }
        [frames addObject:CFBridgingRelease(image)];
        _captureKeys96[i]=keys[i];
        [times addObject:@(keys[i])];
    }
    CGColorSpaceRelease(rgb);
    if (frames.count!=header.count) return nil;
    _frames=[frames copy];
    // Discrete playback uses N+1 interval boundaries. The manual capture
    // sampler still uses the N start times in _captureKeys96.
    [times addObject:@1.0];
    _times=[times copy];
    _poster=[[UIImage imageWithCGImage:(__bridge CGImageRef)_frames.firstObject]
             imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
    return _poster ? self : nil;
}
// A CGImage backed by a single frame still owns the complete mapped GIF.
// Draw once on the loader queue so the retained thumbnail is independent.
- (void)makeOpeningImage97 {
    CGImageRef source=self.poster.CGImage;
    if (!source) return;
    size_t side=MIN(CGImageGetWidth(source),192);
    CGContextRef ctx=CGBitmapContextCreate(NULL,side,side,8,side*4,CGImageGetColorSpace(source),
        kCGBitmapByteOrder32Little|kCGImageAlphaPremultipliedFirst);
    if (!ctx) return;
    CGContextSetBlendMode(ctx,kCGBlendModeCopy);
    CGContextDrawImage(ctx,CGRectMake(0,0,side,side),source);
    CGImageRef copy=CGBitmapContextCreateImage(ctx);
    if (copy) {
        _openingImage97=[UIImage imageWithCGImage:copy];
        CGImageRelease(copy);
    }
    CGContextRelease(ctx);
}
+ (void)loadToken:(NSString *)token completion:(void (^)(CCPMButtonArt *art))completion {
    [self loadFile:CCPMArtURL(token) corner:NO compact:NO icon:NO completion:completion];
}
+ (void)loadCorner:(NSString *)token compact:(BOOL)compact completion:(void (^)(CCPMButtonArt *))completion {
    [self loadFile:CCPMCornerURL(token) corner:YES compact:compact icon:NO completion:completion];
}
+ (void)loadCover94:(NSString *)token completion:(void (^)(CCPMButtonArt *))completion {
    [self loadFile:CCPMCoverURL94(token) corner:YES compact:NO icon:NO completion:completion];
}
+ (void)loadPoster94:(NSString *)token completion:(void (^)(CCPMButtonArt *))completion {
    [self loadFile:CCPMCornerURL(token) corner:YES compact:YES icon:2 completion:completion];
}
+ (void)loadCornerIcon:(NSString *)token completion:(void (^)(CCPMButtonArt *))completion {
    [self loadFile:CCPMCornerURL(token) corner:YES compact:YES icon:YES completion:completion];
}
+ (void)loadFile:(NSURL *)url corner:(BOOL)corner compact:(BOOL)compact icon:(NSInteger)icon completion:(void (^)(CCPMButtonArt *))completion {
    if (!url) { completion(nil); return; }
    BOOL cornerPlayback=corner && !icon && [url.pathExtension isEqualToString:@"mpgif"];
    static dispatch_queue_t queue,cornerQueue;
    static dispatch_once_t once;
    dispatch_once(&once,^{
        queue=dispatch_queue_create("com.saoqiang.musicplus.thumbnails",DISPATCH_QUEUE_SERIAL);
        cornerQueue=dispatch_queue_create("com.saoqiang.musicplus.corner97",
            dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL,QOS_CLASS_USER_INITIATED,0));
    });
    dispatch_async(cornerPlayback?cornerQueue:queue,^{
        @autoreleasepool {
            CCPMButtonArt *art=nil;
            // A v71 file or a device low on disk space may have no small copy.
            for (int small=compact?1:0;small>=0 && !art;small--) {
                NSURL *file=small?[url URLByAppendingPathExtension:@"compact"]:url;
                NSNumber *size=nil;
                [file getResourceValue:&size forKey:NSURLFileSizeKey error:nil];
                NSData *bytes=nil;
                if (size.unsignedLongLongValue>0 && size.unsignedLongLongValue<=(corner?CCPMCornerBytes:CCPMArtMaxBytes))
                    bytes=[NSData dataWithContentsOfURL:file options:(corner?NSDataReadingMappedIfSafe:0) error:nil];
                art=[[CCPMButtonArt alloc] initWithData:bytes corner:corner icon:icon];
            }
            if (cornerPlayback) [art makeOpeningImage97];
            dispatch_async(dispatch_get_main_queue(),^{completion(art);});
        }
    });
}
@end
