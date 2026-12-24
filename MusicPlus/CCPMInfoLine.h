#pragma once
#import <UIKit/UIKit.h>
@interface CCPMInfoLine : UIView
@property(nonatomic,copy) NSString *text;
@property(nonatomic,strong) UIFont *font;
@property(nonatomic) NSTextAlignment textAlignment;
- (void)configure:(NSDictionary *)prefs tint:(UIColor *)tint;
- (void)present:(BOOL)visible;
- (void)checkMotion;
@end
