#import "VideoLoop119.h"
#import "VideoLoopPolicy119.h"
#import <CoreVideo/CoreVideo.h>

static atomic_size_t reserved119;

// Do not let opaque decoder attachments retain a frame from the pool.
// Color spaces and standard property-list metadata are safe to share.
static BOOL supported119(CFDictionaryRef values) {
    NSDictionary *dict=(__bridge NSDictionary *)values;
    for (id key in dict) {
        CFTypeRef value=(__bridge CFTypeRef)dict[key];
        if (CFGetTypeID(value)!=CGColorSpaceGetTypeID() &&
            !CFPropertyListIsValid(value,kCFPropertyListBinaryFormat_v1_0)) return NO;
    }
    return YES;
}
static BOOL copyPixels119(CVPixelBufferRef src,CVPixelBufferRef dst,CCVLoopPlan119 plan) {
    if (!CVPixelBufferGetIOSurface(dst) || CVPixelBufferGetPlaneCount(dst)!=2 ||
        CVPixelBufferGetDataSize(dst)>plan.pixelsPerFrame) return NO;
    if (CVPixelBufferLockBaseAddress(src,kCVPixelBufferLock_ReadOnly)!=kCVReturnSuccess) return NO;
    BOOL ok=CVPixelBufferLockBaseAddress(dst,0)==kCVReturnSuccess;
    if (ok) {
        size_t room=plan.pixelsPerFrame;
        for (size_t i=0;i<2 && ok;i++) {
            size_t rows=plan.height>>i,cols=plan.width>>i;
            size_t pitch=CVPixelBufferGetBytesPerRowOfPlane(dst,i);
            ok=pitch<=room/rows &&
                CVPixelBufferGetWidthOfPlane(src,i)==cols && CVPixelBufferGetHeightOfPlane(src,i)==rows &&
                CVPixelBufferGetWidthOfPlane(dst,i)==cols && CVPixelBufferGetHeightOfPlane(dst,i)==rows &&
                CCVLoopCopyPlane119(CVPixelBufferGetBaseAddressOfPlane(dst,i),pitch,
                    CVPixelBufferGetBaseAddressOfPlane(src,i),CVPixelBufferGetBytesPerRowOfPlane(src,i),
                    plan.width,rows);
            if (ok) room-=pitch*rows;
        }
        if (CVPixelBufferUnlockBaseAddress(dst,0)!=kCVReturnSuccess) ok=NO;
    }
    if (CVPixelBufferUnlockBaseAddress(src,kCVPixelBufferLock_ReadOnly)!=kCVReturnSuccess) ok=NO;
    return ok;
}
static BOOL copySampleMetadata119(CMSampleBufferRef from,CMSampleBufferRef to) {
    for (CMAttachmentMode mode=0;mode<=1;mode++) {
        CFDictionaryRef values=CMCopyDictionaryOfAttachments(kCFAllocatorDefault,from,mode);
        if (!values) continue;
        BOOL ok=supported119(values);
        if (ok) CMSetAttachments(to,values,mode);
        CFRelease(values);
        if (!ok) return NO;
    }
    CFArrayRef source=CMSampleBufferGetSampleAttachmentsArray(from,false);
    if (!source || !CFArrayGetCount(source)) return YES;
    CFArrayRef dest=CMSampleBufferGetSampleAttachmentsArray(to,true);
    if (CFArrayGetCount(source)!=1 || !dest || CFArrayGetCount(dest)!=1) return NO;
    CFDictionaryRef values=CFArrayGetValueAtIndex(source,0);
    if (!supported119(values)) return NO;
    NSMutableDictionary *target=(__bridge NSMutableDictionary *)CFArrayGetValueAtIndex(dest,0);
    [target addEntriesFromDictionary:(__bridge NSDictionary *)values];
    return YES;
}
// A CMSampleBufferCreateCopy alone still pins the reader's original pool.
// Allocate independent storage, keep the native NV12 planes and validate
// that the display format including aperture and color still matches.
static CMSampleBufferRef copyFrame119(CMSampleBufferRef source,CCVLoopPlan119 plan,
                                     const CMSampleTimingInfo *time) CF_RETURNS_RETAINED {
    CVPixelBufferRef src=CMSampleBufferGetImageBuffer(source);
    CMVideoFormatDescriptionRef format=CMSampleBufferGetFormatDescription(source);
    OSType nv12=kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange;
    if (!src || !format || CVPixelBufferGetPixelFormatType(src)!=nv12 ||
        CVPixelBufferGetPlaneCount(src)!=2 || CVPixelBufferGetWidth(src)!=plan.width ||
        CVPixelBufferGetHeight(src)!=plan.height) return NULL;
    NSDictionary *attrs=@{(id)kCVPixelBufferIOSurfacePropertiesKey:@{}};
    CVPixelBufferRef dst=NULL;
    if (CVPixelBufferCreate(kCFAllocatorDefault,plan.width,plan.height,nv12,
            (__bridge CFDictionaryRef)attrs,&dst)!=kCVReturnSuccess || !dst) return NULL;
    BOOL ok=copyPixels119(src,dst,plan);
    for (CVAttachmentMode mode=0;mode<=1 && ok;mode++) {
        CFDictionaryRef values=CVBufferCopyAttachments(src,mode);
        if (!values) continue;
        ok=supported119(values);
        if (ok) CVBufferSetAttachments(dst,values,mode);
        CFRelease(values);
    }
    CMSampleBufferRef result=NULL;
    ok=ok && CMVideoFormatDescriptionMatchesImageBuffer(format,dst) &&
        CMSampleBufferCreateReadyWithImageBuffer(kCFAllocatorDefault,dst,format,time,&result)==noErr &&
        result && copySampleMetadata119(source,result);
    CVPixelBufferRelease(dst);
    if (!ok && result) { CFRelease(result);result=NULL; }
    return result;
}

@implementation CCVLoopStore119 {
    CCVLoopPlan119 _plan;
    CMSampleBufferRef _frames[CCVLoopMax119];
    unsigned _count,_next;
    double _end;
    BOOL _sealed;
}
+ (instancetype)storeForTrack:(AVAssetTrack *)track {
    if (!track) return nil;
    CMTimeRange segment=track.timeRange;
    if (!CMTIMERANGE_IS_VALID(segment) || !CMTIME_IS_NUMERIC(segment.duration) ||
        !CMTIME_IS_NUMERIC(segment.start) || CMTimeCompare(segment.start,kCMTimeZero)!=0) return nil;
    NSProcessInfo *power=NSProcessInfo.processInfo;
    if (power.thermalState>=NSProcessInfoThermalStateSerious) return nil;
    BOOL spacious=power.physicalMemory>=5ULL*1024*1024*1024;
    CGSize size=track.naturalSize;
    CCVLoopPlan119 plan=CCVLoopEstimate119(size.width,size.height,track.nominalFrameRate,
        CMTimeGetSeconds(segment.duration),spacious);
    if (!plan.bytes) return nil;
    CCVLoopStore119 *store=[self new];
    if (!store || !CCVLoopReserve119(&reserved119,plan.bytes,CCVLoopLimit119(spacious))) return nil;
    store->_plan=plan;
    return store;
}
- (void)discard {
    while (_count) { --_count;CFRelease(_frames[_count]);_frames[_count]=NULL; }
    if (_plan.bytes) CCVLoopRelease119(&reserved119,_plan.bytes);
    _plan=(CCVLoopPlan119){0};_sealed=NO;
}
- (void)dealloc { [self discard]; }
- (void)record:(CMSampleBufferRef)sample {
    if (!_plan.bytes || _sealed) return;
    CMSampleTimingInfo time;
    if (!sample || !CMSampleBufferDataIsReady(sample) || CMSampleBufferGetNumSamples(sample)!=1 ||
        CMSampleBufferGetSampleTimingInfo(sample,0,&time)!=noErr) { [self discard];return; }
    double pts=CMTimeGetSeconds(time.presentationTimeStamp),duration=CMTimeGetSeconds(time.duration);
    if (!CCVLoopInOrder119(_plan,_count,_end,pts,duration)) { [self discard];return; }
    CMSampleBufferRef frame=copyFrame119(sample,_plan,&time);
    if (!frame) { [self discard];return; }
    _frames[_count++]=frame;
    _end=pts+duration;
}
- (BOOL)complete {
    if (_sealed) return YES;
    if (!CCVLoopComplete119(_plan,_count,_end)) { [self discard];return NO; }
    _sealed=YES;_next=0;
    return YES;
}
- (BOOL)beginning { return _sealed && !_next; }
- (CMSampleBufferRef)copyNext {
    if (!_sealed) return NULL;
    CMSampleBufferRef frame=_frames[_next];
    if (++_next==_count) _next=0;
    CFRetain(frame);
    return frame;
}
@end
