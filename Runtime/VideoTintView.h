#pragma once
#import "Runtime.h"
#import "VideoTint.h"
@interface CCVTileTint : NSObject
- (void)applyTo:(UIView *)content video:(CALayer *)video slot:(int)slot expanded:(BOOL)expanded;
- (void)clear;
@end
BOOL CCVTintVisibleIn(UIView *view,UIView *root);
void CCVTintControlChanged(void);
void CCVRefreshPowerTint(void);
