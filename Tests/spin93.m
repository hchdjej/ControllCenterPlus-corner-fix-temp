// Build the shipping syncSpin method against a monotonic fake CALayer.
// This exercises scheduling, not GPU output.
#include <objc/runtime.h>
#include <stdio.h>
#include <assert.h>
#include "../Common/Display93.h"
typedef double CGFloat;
typedef struct { double a,b; } CGAffineTransform;
typedef struct { unsigned min,max,pref; } Range;
static CGAffineTransform CGAffineTransformMakeRotation(double a) {return (CGAffineTransform){cos(a),sin(a)};}
static CGAffineTransform CGAffineTransformScale(CGAffineTransform t,double a,double b) {
    return (CGAffineTransform){t.a*a,t.b*b};
}
static BOOL reduce;
static double now;
static unsigned starts;
#define CAFrameRateRangeMake(a,b,c) ((Range){a,b,c})
#define UIAccessibilityIsReduceMotionEnabled() reduce
#define CACurrentMediaTime() now
#define FMNoActions() ((void)0)
#define kCAMediaTimingFunctionLinear nil
typedef void NSString;
__attribute__((objc_root_class))
@interface Mock { Class isa; @public CGAffineTransform stored; BOOL attached; Range hz; double length; }
+(id)new;
+(void)commit;
+(id)animationWithKeyPath:(void *)key;
+(id)functionWithName:(id)key;
-(Mock *)layer;
-(id)animationForKey:(void *)key;
-(void)removeAnimationForKey:(void *)key;
-(void)addAnimation:(Mock *)animation forKey:(void *)key;
-(double)convertTime:(double)value fromLayer:(id)layer;
@property CGAffineTransform transform;
@property Range preferredFrameRateRange;
@property double duration;
@property double beginTime;
@property BOOL additive;
@property double fromValue;
@property double toValue;
@property float repeatCount;
@property id timingFunction;
@end
static Mock *turnMock;
@implementation Mock
+(id)new{return class_createInstance(self,0);}
+(void)commit{}
+(id)animationWithKeyPath:(void *)key{return turnMock;}
+(id)functionWithName:(id)key{return nil;}
-(Mock *)layer{return self;}
-(id)animationForKey:(void *)key{return attached?self:nil;}
-(void)removeAnimationForKey:(void *)key{attached=NO;}
-(void)addAnimation:(Mock *)animation forKey:(void *)key{
    assert(!attached);attached=YES;starts++;hz=animation->hz;length=animation->length;
}
-(double)convertTime:(double)value fromLayer:(id)layer{return value;}
@synthesize transform=stored,preferredFrameRateRange=hz,duration=length;
-(void)setAdditive:(BOOL)v{assert(v);}
-(void)setFromValue:(double)v{assert(!v);}
-(void)setToValue:(double)v{assert(v==2*M_PI);}
-(void)setTimingFunction:(id)v{}
-(void)setBeginTime:(double)v{assert(v==now);}
-(void)setRepeatCount:(float)v{assert(isinf(v));}
@end
#define CABasicAnimation Mock
#define CAMediaTimingFunction Mock
#define CATransaction Mock
typedef Mock CALayer;
@interface Album : Mock {
@public Mock *_imageView;
    unsigned _spinRate;
    double _spinSpeed,_speed,_angle,_spinStart;
    BOOL _spin;
}
@end
@implementation Album
#include "spin93.inc"
@end
int main(void) {
    turnMock=[Mock new];
    Album *a=[Album new];
    Mock *v=a->_imageView=[Mock new];
    v->stored=(CGAffineTransform){1.15,0};
    a->_spin=YES;a->_speed=1;now=100;
    [a syncSpin:YES rate:120];
    assert(v->attached && v->hz.min==80 && v->hz.pref==120 && v->length==18);
    for(unsigned i=0;i<12000;i++) {
        now+=1./120;
        [a syncSpin:YES rate:120];
    }
    assert(starts==1);
    [a syncSpin:NO rate:0];
    double paused=a->_angle;
    assert(!v->attached && fabs(paused-CCPMSpinPhase93(0,100,1))<1e-8);
    now+=32;
    [a syncSpin:YES rate:120];
    assert(a->_angle==paused);
    now+=4.5;
    a->_speed=2;
    [a syncSpin:YES rate:60];
    assert(fabs(a->_angle-paused-M_PI_2)<1e-8 && v->length==9);
    v->attached=NO;
    now+=2.25;
    [a syncSpin:YES rate:60];
    assert(v->attached && starts==4 && v->hz.max==60 && fabs(a->_angle-CCPMSpinPhase93(paused,9,1))<1e-8);
    reduce=YES;
    [a syncSpin:NO rate:0];
    assert(!v->attached && !a->_angle && !v->stored.b && fabs(v->stored.a-1.15)<1e-9);
    puts("PASS production rotation method: 12000 repeat layouts, pause, resume, speed change, lost animation, Reduce Motion and scale preservation.");
}
