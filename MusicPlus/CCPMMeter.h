#import <Foundation/Foundation.h>
#import "MusicBars.h"
#import <CoreGraphics/CoreGraphics.h>

/// Display-link client, used on the main thread. Values are normalized to 0…1.
@interface CCPMMeter : NSObject
+ (instancetype)shared;
- (void)recheckSource:(BOOL)reset;
- (void)setCaptured:(BOOL)captured;
- (void)setPaced:(BOOL)paced;
- (void)setActive:(BOOL)active;
- (void)noteDrawing:(unsigned)drawn expected:(unsigned)expected expanded:(BOOL)large;
/// Fills count levels and returns the bass envelope. Inactive or stale data yields zero.
- (CGFloat)copyLevels:(CGFloat *)levels count:(NSUInteger)count;
// Album art ring. Uses the original 72-point circular remapping.
- (CGFloat)copyRingLevels:(CGFloat *)levels count:(NSUInteger)count;
// Call after copyRingLevels so both visualizers consume the same source and tick.
- (void)copySpectrum:(CGFloat *)levels count:(NSUInteger)count albumBars:(BOOL)bars;
// Obtain the raw spectrum selected for this same tick before any mirrored shaping.
- (void)copyBarInput:(MBInput *)input;
@end
