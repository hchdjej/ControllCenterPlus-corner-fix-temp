#pragma once
#import <UIKit/UIKit.h>
UIViewController *CCPMStylePicker(NSArray<NSString *> *titles,NSUInteger selected,BOOL (^commit)(NSUInteger));
