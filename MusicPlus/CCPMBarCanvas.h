#pragma once
#import <UIKit/UIKit.h>
#include "MusicBars.h"
@interface CCPMBarCanvas : UIView {
@public
    MBScene scene;
    MBColor particleInk;
    CGFloat particleAlpha, opacity, magnification, room;
}
@property(nonatomic,weak) CCPMBarCanvas *front;
@end
