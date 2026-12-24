#pragma once
#import <UIKit/UIKit.h>
@interface CCPVideoGallery : UIViewController
@property(nonatomic,copy) NSArray<NSString *> *destinations;
- (instancetype)initForMusicPlus;
- (instancetype)initWithSlot:(NSInteger)slot title:(NSString *)title;
@end
