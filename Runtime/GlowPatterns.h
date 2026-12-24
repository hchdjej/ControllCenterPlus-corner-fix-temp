#pragma once
#import "Glow.h"
// CCGAt defines the other half of every perimeter by a half turn. A
// vector copy keeps every vertex, tangent, clock sample and interpolation
// step while avoiding a second contour search at every point of the tail.
static inline id CCGHalfTurn119(CCGTrack p,id path) {
    if (!path) return nil;
    CGAffineTransform m=CGAffineTransformMake(-1,0,0,-1,p.w,p.h);
    return CFBridgingRelease(CGPathCreateCopyByTransformingPath((__bridge CGPathRef)path,&m));
}
// Called only for the coloured styles. Timing is in the full module's clock.
// Returns the installed wheel, or nil for a style without a wheel.
CALayer *CCGMountPattern(CALayer *surface,CCGTrack p,int style,CGFloat scale,
                     CFTimeInterval start,NSString *key,BOOL captured);
