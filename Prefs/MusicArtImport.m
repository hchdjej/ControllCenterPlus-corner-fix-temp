#import "Language84.h"
#import "MusicArtImport.h"
#import "ModuleGIFDetail.h"
#import <ImageIO/ImageIO.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

static uint32_t gifDelay(CGImageSourceRef source,size_t index) {
    NSDictionary *properties=CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(source,index,NULL));
    NSDictionary *gif=properties[(__bridge NSString *)kCGImagePropertyGIFDictionary];
    NSNumber *value=gif[(__bridge NSString *)kCGImagePropertyGIFUnclampedDelayTime];
    if (!(value.doubleValue>0)) value=gif[(__bridge NSString *)kCGImagePropertyGIFDelayTime];
    return CCPMDelayMilliseconds(value.doubleValue);
}
static BOOL drawFrame(CGImageSourceRef source,size_t index,uint32_t side,void *pixels,CGColorSpaceRef rgb,uint8_t *detail) {
    NSDictionary *options=@{
        (__bridge NSString *)kCGImageSourceCreateThumbnailFromImageAlways:@YES,
        (__bridge NSString *)kCGImageSourceCreateThumbnailWithTransform:@YES,
        (__bridge NSString *)kCGImageSourceThumbnailMaxPixelSize:@(detail?MIN(1152u,side*3):side),
        (__bridge NSString *)kCGImageSourceShouldCacheImmediately:@YES
    };
    CGImageRef image=CGImageSourceCreateThumbnailAtIndex(source,index,(__bridge CFDictionaryRef)options);
    if (!image) return NO;
    CGContextRef ctx=CGBitmapContextCreate(pixels,side,side,8,side*4,rgb,
        kCGBitmapByteOrder32Little|kCGImageAlphaPremultipliedFirst);
    CGFloat w=CGImageGetWidth(image),h=CGImageGetHeight(image);
    BOOL ok=ctx && w>0 && h>0;
    if (ok) {
        CGFloat scale=side/MAX(w,h);
        CGRect target=CGRectMake((side-w*scale)*.5,(side-h*scale)*.5,w*scale,h*scale);
        if (detail) {
            // Align both edges, including the centering of odd aspect ratios.
            CGFloat tw=MAX(1,round(w*scale)),th=MAX(1,round(h*scale));
            target=CGRectMake(floor((side-tw)/2),floor((side-th)/2),tw,th);
        }
        BOOL native=detail && w==target.size.width && h==target.size.height;
        CGContextSetInterpolationQuality(ctx,native?kCGInterpolationNone:kCGInterpolationHigh);
        CGContextDrawImage(ctx,target,image);
    }
    if (ctx) CGContextRelease(ctx);
    if (ok && detail && MAX(w,h)>side) CCGIFDetail(pixels,detail,side);
    CGImageRelease(image);
    return ok;
}
static NSData *prepare(CGImageSourceRef source,BOOL requestedGIF,BOOL corner,BOOL cover,NSProgress *work,NSString **failure) {
    NSString *type=(__bridge NSString *)CGImageSourceGetType(source);
    BOOL gif=[type isEqual:UTTypeGIF.identifier];
    size_t count=CGImageSourceGetCount(source);
    if (!type || !count || CGImageSourceGetStatus(source)!=kCGImageStatusComplete) return nil;
    if (corner && !cover && (!gif || count<2)) {
        *failure=CCText84(@"Hãy chọn ảnh GIF động có ít nhất hai khung hình.");
        return nil;
    }
    if (requestedGIF && !gif) {
        *failure=CCText84(@"Thư viện chỉ trả về ảnh tĩnh. Hãy chọn lại bản GIF gốc.");
        return nil;
    }
    if (!gif) count=1;
    CCPMArtHeader header=CCPMPlanArt(count);
    NSDictionary *info=CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(source,0,NULL));
    double width=[info[(__bridge NSString *)kCGImagePropertyPixelWidth] doubleValue];
    double height=[info[(__bridge NSString *)kCGImagePropertyPixelHeight] doubleValue];
    if (!header.count || !(width>0) || !(height>0) || !isfinite(width*height) || width*height>(gif?16000000.:150000000.)) {
        *failure=CCText84(@"Ảnh quá lớn hoặc GIF quá dài. Hãy chọn ảnh nhỏ hơn hoặc GIF dưới 2.001 khung hình.");
        return nil;
    }
    CCPMCornerPlan plan={0};
    if (cover && count==1) {
        plan.header=header=(CCPMArtHeader){CCPMStillMagic94,(unsigned)MIN(900,MAX(width,height)),1};
        plan.delay[0]=100;
    } else if (corner) {
        uint32_t sourceDelays[CCPMArtSourceLimit];
        for (size_t i=0;i<count;i++) {
            if (work.cancelled) return nil;
            @autoreleasepool { sourceDelays[i]=gifDelay(source,i); }
        }
        if (!CCPMPlanCorner(sourceDelays,(unsigned)count,(unsigned)MAX(width,height),&plan)) {
            *failure=CCText84(@"Không xử lý được thời lượng GIF. Hãy thử một GIF ngắn hơn.");
            return nil;
        }
        header=plan.header;
    }
    size_t length=corner?CCPMCornerLength(header):CCPMArtLength(header);
    if (!length) return nil;
    NSMutableData *data=[NSMutableData dataWithLength:length];
    [data replaceBytesInRange:NSMakeRange(0,sizeof(header)) withBytes:&header];
    uint32_t *delays=(uint32_t *)((uint8_t *)data.mutableBytes+sizeof(header));
    uint8_t *pixels=(uint8_t *)(delays+header.count);
    CGColorSpaceRef rgb=CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    if (!rgb) return nil;
    BOOL ok=YES;
    // Sample long GIFs evenly. Add every omitted frame's time to its
    // retained neighbour so the complete animation keeps its duration.
    for (size_t i=0;i<header.count;i++) {
        @autoreleasepool {
            if (work.cancelled) { ok=NO; break; }
            size_t first=corner?plan.first[i]:CCPMFirstFrame(i,count,header.count);
            if (corner) delays[i]=plan.delay[i];
            else {
                size_t end=CCPMFirstFrame(i+1,count,header.count);
                for (size_t j=first;j<end;j++) delays[i]+=gif ? gifDelay(source,j) : 100;
            }
            ok=drawFrame(source,first,header.side,pixels,rgb,NULL);
            if (!ok) break;
            pixels+=4*header.side*header.side;
        }
    }
    CGColorSpaceRelease(rgb);
    return ok?data:nil;
}
// Module GIFs have a dedicated timeline. Keep Music Plus' independent
// corner and transport button policies unchanged.
static NSData *prepareModule(CGImageSourceRef source,NSProgress *work,NSString **failure) {
    NSString *type=(__bridge NSString *)CGImageSourceGetType(source);
    size_t count=CGImageSourceGetCount(source);
    if (![type isEqual:UTTypeGIF.identifier] || count<2) {
        *failure=CCText84(@"Hãy chọn GIF động gốc từ Ảnh.");return nil;
    }
    if (CGImageSourceGetStatus(source)!=kCGImageStatusComplete) return nil;
    NSDictionary *first=CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(source,0,NULL));
    double width=[first[(__bridge NSString *)kCGImagePropertyPixelWidth] doubleValue];
    double height=[first[(__bridge NSString *)kCGImagePropertyPixelHeight] doubleValue];
    if (!(width>=1 && height>=1 && width*height<=16000000.)) return nil;
    BOOL spacious=NSProcessInfo.processInfo.physicalMemory>=5ULL*1024*1024*1024;
    CCPMArtHeader h=CCGIFSharpInput(count,(unsigned)MAX(width,height),spacious);
    size_t length=CCGIFLength(h);
    if (!length) { *failure=CCText84(@"Hãy chọn GIF có tối đa 2.000 khung hình.");return nil; }
    size_t prefix=sizeof(h)+4*h.count;
    size_t step=4*h.side*h.side;
    NSMutableData *result=[NSMutableData dataWithLength:length];
    if (!result) return nil;
    memcpy(result.mutableBytes,&h,sizeof(h));
    uint32_t *ms=(uint32_t *)((uint8_t *)result.mutableBytes+sizeof(h));
    uint8_t *pixels=(uint8_t *)(ms+h.count);
    NSMutableData *scratch=[NSMutableData dataWithLength:step*2];
    if (!scratch) return nil;
    CGColorSpaceRef rgb=CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    if (!rgb) return nil;
    BOOL ok=YES,badSize=NO;
    for (unsigned i=0;i<h.count;i++) {
        @autoreleasepool {
            if (work.cancelled) {ok=NO;break;}
            NSDictionary *meta=CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(source,i,NULL));
            double w=[meta[(__bridge NSString *)kCGImagePropertyPixelWidth] doubleValue];
            double height=[meta[(__bridge NSString *)kCGImagePropertyPixelHeight] doubleValue];
            if (!(w>0 && height>0 && w*height<=16000000.)) {
                badSize=YES;ok=NO;break;
            }
            NSDictionary *gif=meta[(__bridge NSString *)kCGImagePropertyGIFDictionary];
            NSNumber *delay=gif[(__bridge NSString *)kCGImagePropertyGIFUnclampedDelayTime];
            if (!(delay.doubleValue>0)) delay=gif[(__bridge NSString *)kCGImagePropertyGIFDelayTime];
            ms[i]=CCGIFDelayMS(delay.doubleValue);
            uint8_t *target=scratch.mutableBytes;
            memset(target,0,step);
            ok=drawFrame(source,i,h.side,target,rgb,target+step);
            if (ok) ok=CCGIFWriteCell(h,i,target,step,pixels,length-prefix);
            if (!ok) break;
        }
    }
    CGColorSpaceRelease(rgb);
    if (badSize) *failure=CCText84(@"Kích thước khung GIF không hợp lệ hoặc vượt quá 16 triệu điểm ảnh.");
    return ok?result:nil;
}
static NSProgress *importArt(NSItemProvider *provider,BOOL corner,BOOL module,BOOL cover,void (^completion)(NSData *,NSString *)) {
    BOOL gif=[provider hasItemConformingToTypeIdentifier:UTTypeGIF.identifier];
    NSString *identifier=gif?UTTypeGIF.identifier:UTTypeImage.identifier;
    NSProgress *work=[NSProgress progressWithTotalUnitCount:1];
    NSProgress *request=[provider loadFileRepresentationForTypeIdentifier:identifier completionHandler:^(NSURL *url,NSError *error) {
        if (work.cancelled) return;
        NSNumber *size=nil;
        [url getResourceValue:&size forKey:NSURLFileSizeKey error:nil];
        BOOL large=size.unsignedLongLongValue>64*1024*1024;
        NSData *bytes=nil;
        if (!large && size.unsignedLongLongValue && url.isFileURL && !error)
            bytes=[NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe error:nil];
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
            @autoreleasepool {
                if (work.cancelled) return;
                NSString *failure=large?CCText84(@"Tệp lớn hơn 64 MB. Hãy chọn ảnh nhỏ hơn."):
                    CCText84(@"Không đọc được ảnh. Hãy tải ảnh về từ iCloud hoặc chọn ảnh khác.");
                NSDictionary *options=@{(__bridge NSString *)kCGImageSourceShouldCache:@NO};
                CGImageSourceRef source=bytes.length?CGImageSourceCreateWithData((__bridge CFDataRef)bytes,
                                                                      (__bridge CFDictionaryRef)options):NULL;
                NSData *data=nil;
                if (source) data=module?prepareModule(source,work,&failure):prepare(source,gif,corner,cover,work,&failure);
                if (source) CFRelease(source);
                dispatch_async(dispatch_get_main_queue(),^{
                    if (work.cancelled) return;
                    work.completedUnitCount=1;
                    completion(data,data?nil:failure);
                });
            }
        });
    }];
    __weak NSProgress *transfer=request;
    work.cancellationHandler=^{ [transfer cancel]; };
    return work;
}

NSProgress *CCGIFImportModule(NSItemProvider *provider,void (^completion)(NSData *,NSString *)) {
    return importArt(provider,NO,YES,NO,completion);
}
NSProgress *CCPMImportButton(NSItemProvider *provider,void (^completion)(NSData *,NSString *)) {
    return importArt(provider,NO,NO,NO,completion);
}
NSProgress *CCPMImportCorner(NSItemProvider *provider,void (^completion)(NSData *,NSString *)) {
    return importArt(provider,YES,NO,NO,completion);
}
NSProgress *CCPMImportCover94(NSItemProvider *provider,void (^completion)(NSData *,NSString *)) {
    return importArt(provider,YES,NO,YES,completion);
}
static NSURL *assetURL(BOOL corner,NSString *token,BOOL cover) {
    if (cover) return CCPMCoverURL94(token);
    return corner?CCPMCornerURL(token):CCPMArtURL(token);
}
// Make the default-size rendition once in Settings, never on opening the panel.
// It shares the exact frame boundaries of the large rendition.
static void saveSmallCopy(NSData *large,CCPMArtHeader header,NSURL *url) {
    if (header.side<=CCPMCornerSmall || large.length!=CCPMCornerLength(header)) return;
    CCPMArtHeader small=header;
    small.side=CCPMCornerSmall;
    size_t prefix=sizeof(header)+header.count*sizeof(uint32_t);
    size_t from=header.side*header.side*4,to=small.side*small.side*4;
    NSMutableData *data=[NSMutableData dataWithLength:CCPMCornerLength(small)];
    if (!data) return;
    uint8_t *dst=data.mutableBytes;
    const uint8_t *src=large.bytes;
    memcpy(dst,src,prefix);
    memcpy(dst,&small,sizeof(small));
    CGColorSpaceRef rgb=CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    if (!rgb) return;
    CGBitmapInfo flags=kCGBitmapByteOrder32Little|kCGImageAlphaPremultipliedFirst;
    BOOL ok=YES;
    for (unsigned i=0;i<header.count;i++) {
        CGDataProviderRef provider=CGDataProviderCreateWithData(NULL,src+prefix+i*from,from,NULL);
        CGImageRef image=provider?CGImageCreate(header.side,header.side,8,32,4*header.side,rgb,
            flags,provider,NULL,true,kCGRenderingIntentDefault):NULL;
        if(provider) CGDataProviderRelease(provider);
        if (!image) {ok=NO;break;}
        CGContextRef ctx=CGBitmapContextCreate(dst+prefix+i*to,small.side,small.side,8,4*small.side,rgb,flags);
        if (ctx) {
            CGContextSetInterpolationQuality(ctx,kCGInterpolationHigh);
            CGContextDrawImage(ctx,CGRectMake(0,0,small.side,small.side),image);
            CGContextRelease(ctx);
        } else ok=NO;
        CGImageRelease(image);
        if (!ok) break;
    }
    CGColorSpaceRelease(rgb);
    if (ok) [data writeToURL:[url URLByAppendingPathExtension:@"compact"] options:NSDataWritingAtomic error:nil];
}
// Write a new file first. Only remove the old one after publishing the
// new identity. A stale picker completion must not replace a newer edit.
static BOOL commitArt(NSString *key,BOOL corner,NSString *expectedToken,NSData *replacement) {
    if (!key) return NO;
    BOOL cover=[key isEqual:CCPMCover94];
    NSString *token=nil;
    NSFileManager *fm=NSFileManager.defaultManager;
    if (replacement) {
        if (replacement.length<sizeof(CCPMArtHeader)) return NO;
        CCPMArtHeader header;
        [replacement getBytes:&header length:sizeof(header)];
        if ((corner?CCPMCornerLength(header):CCPMArtLength(header))!=replacement.length) return NO;
        token=NSUUID.UUID.UUIDString;
        NSURL *url=assetURL(corner,token,cover);
        if (!url) return NO;
        if (![fm createDirectoryAtURL:url.URLByDeletingLastPathComponent withIntermediateDirectories:YES
                         attributes:@{NSFilePosixPermissions:@0700} error:nil]) return NO;
        if (![replacement writeToURL:url options:NSDataWritingAtomic error:nil]) return NO;
        if (corner && !cover) saveSmallCopy(replacement,header,url);
    }
    __block BOOL matched=NO;
    BOOL saved=CCMutate(^(NSMutableDictionary *prefs) {
        NSString *current=CCPMArtToken(prefs[key]);
        if (current!=expectedToken && ![current isEqual:expectedToken]) return;
        matched=YES;
        if (token) prefs[key]=token;
        else [prefs removeObjectForKey:key];
    });
    NSDictionary *stored=CCRead();
    BOOL verified=token ? [token isEqual:stored[key]] : stored[key]==nil;
    if (!matched || !saved || !verified) {
        if (token && ![stored.allValues containsObject:token]) {
            [fm removeItemAtURL:assetURL(corner,token,cover) error:nil];
            if (corner && !cover) [fm removeItemAtURL:[CCPMCornerURL(token) URLByAppendingPathExtension:@"compact"] error:nil];
        }
        return NO;
    }
    if ((!corner || cover || !replacement) && expectedToken && ![stored.allValues containsObject:expectedToken]) {
        [fm removeItemAtURL:assetURL(corner,expectedToken,cover) error:nil];
        if (corner && !cover) [fm removeItemAtURL:[CCPMCornerURL(expectedToken) URLByAppendingPathExtension:@"compact"] error:nil];
    }
    return YES;
}

BOOL CCPMCommitButton(CCPMArtSlot slot,NSString *expectedToken,NSData *replacement) {
    return commitArt(CCPMArtKey(slot),NO,expectedToken,replacement);
}
BOOL CCPMCommitCorner(NSString *expectedToken,NSData *replacement) {
    return commitArt(CCPMCornerAsset,YES,expectedToken,replacement);
}

BOOL CCPMCommitCover94(NSString *expectedToken,NSData *replacement) {
    return commitArt(CCPMCover94,YES,expectedToken,replacement);
}
