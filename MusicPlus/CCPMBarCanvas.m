#import "CCPMBarCanvas.h"
#import "MusicBarDrawing.h"
@implementation CCPMBarCanvas
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.userInteractionEnabled=NO;
        self.accessibilityElementsHidden=YES;
        self.opaque=NO;
        self.backgroundColor=UIColor.clearColor;
        self.clearsContextBeforeDrawing=YES;
        self.contentMode=UIViewContentModeRedraw;
        self.hidden=YES;
        self->particleAlpha=self->opacity=1;
    }
    return self;
}
- (void)drawRect:(CGRect)rect {
    CCPMBarCanvas *owner=self.front ?: self;
    MBPaintScene(UIGraphicsGetCurrentContext(),self.bounds,&owner->scene,owner!=self,
                 owner->magnification,owner->opacity,&owner->particleInk,owner->particleAlpha,owner->room);
}
@end
