#pragma once
#import "CCPrefs.h"
#import "SquareSlider.h"

// Non-interactive labels for a Control Center slider.
@interface ControllCenterPlusSliderReadout : UIView
@property(nonatomic) BOOL videoForeground;
@property(nonatomic) BOOL square;
- (void)render:(NSDictionary *)prefs brightness:(BOOL)bright level:(double)level
    horizontal:(BOOL)horizontal dragging:(BOOL)dragging symbol:(BOOL)symbol
    scale:(CGFloat)scale fill:(CGRect)fill;
@end

static inline NSString *CCSliderCaption(NSDictionary *p) {
    if (![p[@"ccbSliderCustomIDEnabled"] boolValue]) return nil;
    return [p[@"ccbSliderCustomID"] description] ?: @"saoqiang";
}
static inline CGRect CCSliderRect(CCRect r) {
    return CGRectMake(r.x,r.y,r.width,r.height);
}

static inline CCSliderLayout CCPSquareForSize(CGSize size,NSDictionary *p) {
    return CCPSquareContents(size.width,size.height,[p[@"ccbSliderPercentEnabled"] boolValue],
        CCSliderCaption(p).length>0,[p[@"ccbSliderTextScaleEnabled"] boolValue]?
        CCNumber(p[@"ccbSliderTextScale"],13,4,80):13,CCNumber(p[@"ccbSliderPercentOffset"],0,-200,200));
}
