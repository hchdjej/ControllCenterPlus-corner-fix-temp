#pragma once
#import <UIKit/UIKit.h>
#import "CCPMIdleLayout.h"

@interface CCPMIdleView : UIView
- (void)showCaption:(NSString *)caption;
- (void)fitWidth:(CGFloat)width height:(CGFloat)height aboveButtons:(CGFloat)top;
- (void)setAnimating:(BOOL)animating;
@end
