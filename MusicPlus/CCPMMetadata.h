#pragma once
#include "CCPMTimebase.h"
#include <stdint.h>
#include <string.h>

// Original 0x22134, 0x221b8: the midpoint need not be word-aligned.
static inline bool CCPMSodaArtworkSample(const void *data, size_t n, uint32_t words[3]) {
    if (!data || n <= 16) return false;
    const uint8_t *bytes = data;
    memcpy(&words[0], bytes, 4);
    memcpy(&words[1], bytes + n / 2, 4);
    memcpy(&words[2], bytes + n - 4, 4);
    return true;
}

#ifdef __OBJC__
#import <UIKit/UIKit.h>

/// Only scalar and artwork fields read by the player are retained.
@interface CCPMMetadata : NSObject
@property(nonatomic,copy) NSString *title, *artist, *album, *bundle, *identifier;
@property(nonatomic,strong) id artwork;
@property(nonatomic,copy) NSString *lyrics;
- (NSString *)bridgeLyrics;
- (NSString *)bridgeLyricsFromSnapshot:(NSDictionary *)snapshot now:(double)now;
+ (instancetype)metadata:(NSDictionary *)info bundle:(NSString *)fallback sodaFix:(BOOL)fix includeLyrics:(BOOL)lyrics;
@property(nonatomic,readonly) BOOL missingSodaIdentifier;
@property(nonatomic) double duration, elapsed, timestamp, rate, bpm, progress;
@property(nonatomic,copy) NSString *contentID;
@property(nonatomic) BOOL live, hasLiveFlag;
- (BOOL)mergeFrom:(CCPMMetadata *)prior sameApp:(BOOL)sameApp skipping:(BOOL)skipping;
+ (instancetype)metadata:(NSDictionary *)info bundle:(NSString *)fallback sodaFix:(BOOL)fix;
- (UIImage *)image;
- (NSString *)stableSignatureWithDuration:(NSTimeInterval)duration;
@end

/// Resolve exported NSString constants where possible. Some iOS versions
/// send the symbolic name itself, other versions send the constant value.
NSString *CCPMRemoteKey(NSString *symbol);
void *CCPMRemoteSymbol(const char *symbol);
#endif
