#pragma once
#import <UIKit/UIKit.h>

// Both binaries live in SpringBoard. Optional lookup keeps the module
// operable if the main tweak is disabled or excluded from injection.
#define CCPMThemeNotice @"com.saoqiang.controllcenter.musicplus.artwork"
@protocol CCPMThemeProvider <NSObject>
+ (NSUInteger)musicGeneration;
+ (UIImage *)musicImage:(NSString *)symbol;
+ (id)musicPackage:(NSString *)name;
@end
