#pragma once
#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>

// ARC owns the CGImage returned as id, including across dispatch blocks.
// No use of UIKit or screen, trait or application state on decoding queues.
static inline id CCVDecodeImage(NSURL *url, NSUInteger edge) {
    if (!url.isFileURL || !edge || edge>2048) return nil;
    NSDictionary *read=@{(__bridge NSString *)kCGImageSourceShouldCache:@NO};
    CGImageSourceRef source=CGImageSourceCreateWithURL((__bridge CFURLRef)url,
        (__bridge CFDictionaryRef)read);
    if (!source) return nil;
    CGImageRef cg=NULL;
    if (CGImageSourceGetCount(source)>0) {
        NSDictionary *opts=@{(__bridge NSString *)kCGImageSourceCreateThumbnailFromImageAlways:@YES,
            (__bridge NSString *)kCGImageSourceCreateThumbnailWithTransform:@YES,
            (__bridge NSString *)kCGImageSourceThumbnailMaxPixelSize:@(edge),
            (__bridge NSString *)kCGImageSourceShouldCacheImmediately:@YES};
        cg=CGImageSourceCreateThumbnailAtIndex(source,0,(__bridge CFDictionaryRef)opts);
    }
    CFRelease(source);
    return cg?CFBridgingRelease(cg):nil;
}
