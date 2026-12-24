#import "ModuleGIF.h"
#import "ModuleGIFBudget.h"
#import "ModuleGIFReuse119.h"

@interface CCPModuleRead ()
@property(atomic) BOOL cancelled;
@property(nonatomic) BOOL standby;
@property(atomic,strong) CCPModuleFrames *result;
@property(nonatomic,copy) NSString *token;
@property(nonatomic,copy) void (^done)(CCPModuleFrames *);
@end
@implementation CCPModuleRead
- (void)cancel { self.cancelled=YES;self.result=nil; }
@end

static void releaseBytes(void *ctx,const void *bytes,size_t length) {
    CFRelease((CFTypeRef)ctx);
}
static id moduleImage(NSData *owner,const uint8_t *pixels,unsigned edge,CGColorSpaceRef rgb) {
    size_t bytes=(size_t)4*edge*edge;
    void *context=(__bridge_retained void *)owner;
    CGDataProviderRef provider=CGDataProviderCreateWithData(context,pixels,bytes,releaseBytes);
    if (!provider) { CFRelease((CFTypeRef)context);return nil; }
    CGImageRef image=CGImageCreate(edge,edge,8,32,4*edge,rgb,
        kCGBitmapByteOrder32Little|kCGImageAlphaPremultipliedFirst,provider,NULL,true,kCGRenderingIntentDefault);
    CGDataProviderRelease(provider);
    return CFBridgingRelease(image);
}
@implementation CCPModuleFrames {
    NSArray *_values,*_times;
    id _sheet;
    double _seconds;
    unsigned _shortest;
    NSUInteger _storageBytes;
    NSUInteger _fittedShare119;
    unsigned _posterSide;
    _Atomic(bool) _speculative;
}
@synthesize storageBytes=_storageBytes;
- (instancetype)initWithBytes:(NSData *)data {
    if (!(self=[super init]) || data.length<sizeof(CCPMArtHeader)) return nil;
    CCPMArtHeader h;
    [data getBytes:&h length:sizeof(h)];
    if (!CCGIFValid(h,data.length)) return nil;
    uint32_t delays[CCPMArtSourceLimit];
    [data getBytes:delays range:NSMakeRange(sizeof(h),4*h.count)];
    CCGIFSchedule schedule;
    if (!CCGIFPlan(delays,h.count,&schedule)) return nil;
    const uint8_t *src=(const uint8_t *)data.bytes+sizeof(h)+4*h.count;
    CGColorSpaceRef rgb=CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    if (!rgb) return nil;
    unsigned edge=CCGIFSheetEdge(h);
    NSMutableArray *values=[NSMutableArray arrayWithCapacity:h.count];
    NSMutableArray *keys=[NSMutableArray arrayWithCapacity:h.count+1];
    if (edge) {
        // One shared image per atlas. The compositor selects the cell.
        _sheet=moduleImage(data,src,edge,rgb);
        if (_sheet) {
            unsigned columns=edge/(h.side+2);
            for (unsigned i=0;i<h.count;i++) {
                CCGIFCell c=CCGIFCellAt(columns,h.side,i);
                CGRect rect=CGRectMake((double)c.x/edge,(double)c.y/edge,
                                       (double)h.side/edge,(double)h.side/edge);
                [values addObject:[NSValue valueWithCGRect:rect]];
            }
            _posterSide=h.side;
        }
    } else {
        size_t stride=4*h.side*h.side;
        for (unsigned i=0;i<h.count;i++) {
            id image=moduleImage(data,src+i*stride,h.side,rgb);
            if (!image) break;
            [values addObject:image];
        }
    }
    CGColorSpaceRelease(rgb);
    if (values.count!=h.count) return nil;
    for (unsigned i=0;i<=schedule.n;i++) [keys addObject:@(schedule.time[i])];
    _storageBytes=data.length;
    _values=[values copy];_times=[keys copy];
    _seconds=schedule.seconds;_shortest=schedule.shortest;
    return self;
}
// Only import/export requests a UIImage. Runtime playback uses the
// original CGImage and never allocates a second image for the first cell.
- (UIImage *)poster {
    if (!_sheet) return [UIImage imageWithCGImage:(__bridge CGImageRef)_values.firstObject];
    CGImageRef first=CGImageCreateWithImageInRect((__bridge CGImageRef)_sheet,
                                                 CGRectMake(1,1,_posterSide,_posterSide));
    if (!first) return nil;
    UIImage *image=[UIImage imageWithCGImage:first];
    CGImageRelease(first);
    return image;
}
- (CGImageRef)layerImage {
    // Direct standby swaps skip load:. The first mount promotes them.
    if (_speculative) _speculative=false;
    return (__bridge CGImageRef)(_sheet ?: _values.firstObject);
}
+ (instancetype)readToken:(NSString *)token compact:(BOOL)compact limit:(NSUInteger)limit {
    NSURL *url=[CCGIFURL(token) URLByAppendingPathComponent:compact?@"frames-compact":@"frames"];
    NSNumber *n=nil;
    [url getResourceValue:&n forKey:NSURLFileSizeKey error:nil];
    unsigned long long length=n.unsignedLongLongValue;
    if (!length || length>CCGIFMaxBytes || length>limit) return nil;
    NSData *data=[NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe error:nil];
    if (data.length!=length) return nil;
    return [[self alloc] initWithBytes:data];
}
// The serial loader opens the original only when it fits or a lighter
// file is unavailable. No resized bytes are written to the user's library.
+ (instancetype)visible114:(NSString *)token share:(NSUInteger)limit {
    CCPModuleFrames *recent=[self takeRecent119:token share:limit];
    if (recent) return recent;
    if (limit==CCGIFMaxBytes) return [self readToken:token compact:NO limit:limit];
    CCPModuleFrames *fit=[self readToken:token compact:NO limit:limit];
    if (fit) return fit;
    for (NSString *name in @[@"frames-compact",@"frames"]) @autoreleasepool {
        NSURL *url=[CCGIFURL(token) URLByAppendingPathComponent:name];
        NSNumber *length=nil;
        if (![url getResourceValue:&length forKey:NSURLFileSizeKey error:nil] ||
            !length.unsignedLongLongValue || length.unsignedLongLongValue>CCGIFMaxBytes) continue;
        NSData *data=[NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe error:nil];
        CCPMArtHeader h;
        if (data.length!=length.unsignedLongLongValue || data.length<sizeof(h)) continue;
        memcpy(&h,data.bytes,sizeof(h));
        if (!CCGIFValid(h,data.length)) continue;
        CCPMArtHeader dst=CCGIFFit114(h,limit);
        if (dst.side) {
            NSMutableData *small=[NSMutableData dataWithLength:CCGIFLength(dst)];
            NSMutableData *scratch=[NSMutableData dataWithLength:4u*dst.side*dst.side];
            if (CCGIFScale114(dst,data.bytes,data.length,small.mutableBytes,small.length,
                              scratch.mutableBytes,scratch.length)) data=small;
        }
        CCPModuleFrames *asset=[[self alloc] initWithBytes:data];
        if (asset) {
            asset->_fittedShare119=limit;
            return asset;
        }
    }
    return nil;
}
// The queued block only owns the requests. A cancellation can immediately
// release a large result while the main queue is busy with layout.
static void deliverGIF(NSArray<CCPModuleRead *> *jobs, CCPModuleFrames *asset) {
    BOOL needed=NO;
    for (CCPModuleRead *job in jobs) {
        if (job.cancelled) continue;
        job.result=asset;
        if (job.cancelled) job.result=nil;
        else needed=YES;
    }
    if (!needed) return;
    dispatch_async(dispatch_get_main_queue(),^{
        for (CCPModuleRead *job in jobs) {
            CCPModuleFrames *value=job.result;
            job.result=nil;
            if (!job.cancelled) job.done(value);
        }
    });
}
static _Atomic(bool) gifPressure;
static dispatch_source_t pressureSource;
static dispatch_queue_t gifQueue119;
static NSMapTable *cache;
static NSMutableDictionary<NSString *,CCPModuleFrames *> *recent119;
static NSUInteger recentTicket119;
static CFTimeInterval recentExpiry119;

// The serial loader owns both maps. Park only the small, already selected
// atlases passed by SpringBoard. Teardown still releases all views, pending
// reads and layer animations. The timer never captures an atlas.
+ (void)park119:(NSDictionary<NSString *,CCPModuleFrames *> *)items {
    if (!gifQueue119) return;
    CFTimeInterval expires=CACurrentMediaTime()+CCGIFRecentMS119/1000.;
    dispatch_async(gifQueue119,^{
        NSUInteger ticket=++recentTicket119;
        recent119=nil;
        if (gifPressure || !items.count || CACurrentMediaTime()>=expires) return;
        recentExpiry119=expires;
        recent119=[items mutableCopy];
        for (NSString *key in items) {
            // Weak entries would otherwise count parked bytes as visible
            // and steal resolution from the first open after a slot edit.
            if ([cache objectForKey:key]==items[key]) [cache removeObjectForKey:key];
        }
        int64_t remaining=(int64_t)(fmax(0.,expires-CACurrentMediaTime())*NSEC_PER_SEC);
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,remaining),gifQueue119,^{
            if (ticket==recentTicket119) recent119=nil;
        });
    });
}
+ (instancetype)takeRecent119:(NSString *)key share:(NSUInteger)limit {
    if (!recent119) return nil;
    if (gifPressure || CACurrentMediaTime()>=recentExpiry119) { recent119=nil;return nil; }
    CCPModuleFrames *asset=recent119[key];
    if (!asset) return nil;
    [recent119 removeObjectForKey:key];
    return CCGIFReuse119(asset->_storageBytes,asset->_fittedShare119,limit,gifPressure)?asset:nil;
}

+ (CCPModuleRead *)enqueue:(NSString *)token standby:(BOOL)standby completion:(void(^)(CCPModuleFrames *))completion {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(),^{ [self enqueue:token standby:standby completion:completion]; });
        return nil;
    }
    if (!CCGIFToken(token)) {completion(nil);return nil;}
    static NSMutableArray<CCPModuleRead *> *pending;
    static dispatch_once_t once;
    dispatch_once(&once,^{
        gifQueue119=dispatch_queue_create("com.saoqiang.controllcenter.module-gif",DISPATCH_QUEUE_SERIAL);
        cache=[NSMapTable strongToWeakObjectsMapTable];
        pressureSource=dispatch_source_create(DISPATCH_SOURCE_TYPE_MEMORYPRESSURE,0,
            DISPATCH_MEMORYPRESSURE_NORMAL|DISPATCH_MEMORYPRESSURE_WARN|DISPATCH_MEMORYPRESSURE_CRITICAL,
            dispatch_get_main_queue());
        if (pressureSource) {
            dispatch_source_set_event_handler(pressureSource,^{
                gifPressure=(dispatch_source_get_data(pressureSource) &
                    (DISPATCH_MEMORYPRESSURE_WARN|DISPATCH_MEMORYPRESSURE_CRITICAL))!=0;
                if (gifPressure) [CCPModuleFrames park119:nil];
            });
            dispatch_resume(pressureSource);
        }
    });
    CCPModuleRead *job=[CCPModuleRead new];
    job.token=token;job.done=completion;job.standby=standby;
    if (!pending) pending=[NSMutableArray array];
    [pending addObject:job];
    if (pending.count>1) return job;
    dispatch_async(dispatch_get_main_queue(),^{
        NSArray *batch=pending;pending=nil;
        dispatch_async(gifQueue119,^{
            @autoreleasepool {
                if (recent119.count) {
                    // A different selection must not overlap an entire
                    // previous warm set while acquiring its first atlases.
                    NSMutableSet *unused=[NSMutableSet setWithArray:recent119.allKeys];
                    for (CCPModuleRead *job in batch)
                        if (!job.cancelled && !job.standby) [unused removeObject:job.token];
                    [recent119 removeObjectsForKeys:unused.allObjects];
                }
                NSMutableDictionary<NSString *, NSMutableArray<CCPModuleRead *> *> *groups=[NSMutableDictionary dictionary];
                NSMutableArray<NSString *> *order=[NSMutableArray array];
                for (CCPModuleRead *job in batch) {
                    if (job.cancelled) continue;
                    if (!groups[job.token]) {
                        groups[job.token]=[NSMutableArray array];
                        [order addObject:job.token];
                    }
                    [groups[job.token] addObject:job];
                }
                if (!order.count) return;
                for (NSString *key in order) @autoreleasepool {
                    CCPModuleFrames *hit=[cache objectForKey:key];
                    if (hit) {
                        for (CCPModuleRead *job in groups[key])
                            if (!job.cancelled && !job.standby) { hit->_speculative=false;break; }
                        deliverGIF(groups[key],hit);
                        [groups removeObjectForKey:key];
                    }
                }
                if (!groups.count) return;
                NSUInteger bytesInUse=0,visibleBytes=0;
                @autoreleasepool {
                    for (CCPModuleFrames *live in cache.objectEnumerator) {
                        bytesInUse+=live->_storageBytes;
                        if (!live->_speculative) visibleBytes+=live->_storageBytes;
                    }
                }
                BOOL spacious=NSProcessInfo.processInfo.physicalMemory>=5ULL*1024*1024*1024;
                NSUInteger demand=0;
                for (NSString *key in order) {
                    for (CCPModuleRead *job in groups[key]) {
                        if (!job.cancelled && !job.standby) { demand++;break; }
                    }
                }
                // Process visible requests first, including any token
                // shared by a visible and a speculative request.
                for (int pass=0;pass<2 && groups.count;pass++) for (NSString *key in order) {
                    NSArray<CCPModuleRead *> *jobs=groups[key];
                    BOOL needed=NO,standby=YES;
                    for (CCPModuleRead *job in jobs) {
                        if (job.cancelled) continue;
                        needed=YES;
                        if (!job.standby) {standby=NO;break;}
                    }
                    if (!needed || (pass==0 && standby)) continue;
                    [groups removeObjectForKey:key];
                    @autoreleasepool {
                        CCPModuleFrames *asset=nil;
                        if (standby) {
                            NSUInteger room=CCGIFSpareRoom(bytesInUse,spacious);
                            if (room && !gifPressure)
                                asset=[self readToken:key compact:NO limit:room];
                            if (gifPressure) asset=nil;
                        } else {
                            NSUInteger room=CCGIFShare114(visibleBytes,demand,spacious,gifPressure);
                            if (demand) demand--;
                            asset=[self visible114:key share:room];
                        }
                        needed=NO;
                        for (CCPModuleRead *job in jobs)
                            if (!job.cancelled) {needed=YES;break;}
                        if (!needed) continue;
                        if (asset) {
                            asset->_speculative=standby;
                            bytesInUse+=asset->_storageBytes;
                            if (!standby) visibleBytes+=asset->_storageBytes;
                            [cache setObject:asset forKey:key];
                        }
                        deliverGIF(jobs,asset);
                    }
                }
            }
        });
    });
    return job;
}
+ (CCPModuleRead *)load:(NSString *)token completion:(void(^)(CCPModuleFrames *))completion {
    return [self enqueue:token standby:NO completion:completion];
}
+ (CCPModuleRead *)prefetch:(NSString *)token completion:(void(^)(CCPModuleFrames *))completion {
    return [self enqueue:token standby:YES completion:completion];
}
- (void)display:(CALayer *)layer profile:(CCGIFProfile)profile epoch:(CFTimeInterval)epoch {
    NSString *key=@"com.saoqiang.ccp.moduleGIF";
    id contents=(__bridge id)self.layerImage;
    // Set the crop before exposing the atlas. Match the model to the
    // presentation clock even when the read finishes mid-loop.
    double now=CACurrentMediaTime();
    double start=CCGIFLoopStart(epoch,now,_seconds);
    NSUInteger cell=0;
    if (_sheet && profile==CCGIFNormal) {
        double phase=(now-start)/_seconds;
        NSUInteger end=_values.count;
        while (cell+1<end) {
            NSUInteger mid=cell+(end-cell)/2;
            if ([[_times objectAtIndex:mid] doubleValue]<=phase) cell=mid;
            else end=mid;
        }
    }
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    [layer removeAnimationForKey:@"contents"];
    [layer removeAnimationForKey:@"contentsRect"];
    layer.contentsScale=UIScreen.mainScreen.scale;
    layer.contentsRect=_sheet?[[_values objectAtIndex:cell] CGRectValue]:CGRectMake(0,0,1,1);
    if (layer.contents!=contents) layer.contents=contents;
    if (profile!=CCGIFNormal) {
        [layer removeAnimationForKey:key];
        [CATransaction commit];
        return;
    }
    CAKeyframeAnimation *a=[CAKeyframeAnimation animationWithKeyPath:_sheet?@"contentsRect":@"contents"];
    a.values=_values;a.keyTimes=_times;a.duration=_seconds;a.repeatCount=HUGE_VALF;
    a.calculationMode=kCAAnimationDiscrete;
    a.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
    // The display may be 60 Hz, 120 Hz or variable. This is a preference,
    // independent of the source clock. It does not affect UIKit globally.
    NSInteger limit=UIScreen.mainScreen.maximumFramesPerSecond;
    if (NSProcessInfo.processInfo.lowPowerModeEnabled && limit>60) limit=60;
    if (limit>=10 && limit<=240) {
        unsigned preferred=CCGIFPreferredHz(_shortest,(unsigned)limit);
        a.preferredFrameRateRange=CAFrameRateRangeMake(10,(float)limit,(float)preferred);
    }
    a.fillMode=kCAFillModeBackwards;
    a.beginTime=[layer convertTime:start fromLayer:nil];
    [layer addAnimation:a forKey:key];
    [CATransaction commit];
}
@end
