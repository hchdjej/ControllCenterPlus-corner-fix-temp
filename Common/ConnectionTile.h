#pragma once
#import "CCPrefs.h"
#include "SplitGeometry.h"

#define CCPSplitEnabled @"ccbConnectivitySplitEnabled"
#define CCPSplitOrder @"ccbConnectivitySplitOrder"
NSString *CCPSizeKey(int index);
NSString *CCPFullName(int index);
NSString *CCPOrder(NSDictionary *p);
NSString *CCPExchange(NSDictionary *p,int from,int to);
CCPGrid CCPGridForOptions(NSDictionary *p);
CGRect CCPFrame(CCPGrid grid,int k,CGSize size,BOOL preview);
CGFloat CCPRadius(NSDictionary *p,CGFloat system);
UIImage *CCPConnectionGlyph(int index);

@interface CCPConnectionTile : UIControl
@property(nonatomic,readonly) int kind;
@property(nonatomic,readonly) CGRect iconFrame;
@property(nonatomic,readonly) UIView *compactSymbol;
// Used only on a detached transition replica, never on a live control.
- (UIView *)takeTransitionIcon;
- (instancetype)initWithKind:(int)index;
- (void)applyOptions:(NSDictionary *)p wide:(BOOL)wide active:(BOOL)active
             detail:(NSString *)detail nativeIcon:(BOOL)native radius:(CGFloat)radius;
@end

