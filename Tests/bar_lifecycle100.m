#include "../Common/MusicBars.h"
#include <assert.h>
#include <objc/runtime.h>
#include <stdio.h>
typedef double CGFloat;
typedef struct {double x,y;} CGPoint;
typedef struct {double width,height;} CGSize;
typedef struct {CGPoint origin; CGSize size;} CGRect;
#define CGPointMake(x,y) ((CGPoint){x,y})
#define CGRectMake(x,y,w,h) ((CGRect){{x,y},{w,h}})
#define CGRectZero CGRectMake(0,0,0,0)
#define kCAGradientLayerRadial 1
static BOOL reduce;
static BOOL UIAccessibilityIsReduceMotionEnabled(void){return reduce;}
static void FMNoActions(void){}
__attribute__((objc_root_class))
@interface Stub {Class isa;}
+ (instancetype)alloc;
@end
@implementation Stub
+ (instancetype)alloc{return class_createInstance(self,0);}
@end
@interface NSNumber : Stub
+ (instancetype)numberWithDouble:(double)v;
+ (instancetype)numberWithInt:(int)v;
@end
@implementation NSNumber
+ (instancetype)numberWithDouble:(double)v{return nil;}
+ (instancetype)numberWithInt:(int)v{return nil;}
@end
@interface NSArray : Stub
+ (instancetype)arrayWithObjects:(const id[])objects count:(unsigned long)n;
@end
@implementation NSArray
+ (instancetype)arrayWithObjects:(const id[])objects count:(unsigned long)n{return nil;}
@end
@interface CATransaction : Stub
+ (void)commit;
@end
@implementation CATransaction
+ (void)commit{}
@end
@interface UIColor : Stub
+ (instancetype)colorWithRed:(double)r green:(double)g blue:(double)b alpha:(double)a;
- (instancetype)colorWithAlphaComponent:(double)a;
- (id)CGColor;
@end
@implementation UIColor
+ (instancetype)colorWithRed:(double)r green:(double)g blue:(double)b alpha:(double)a{return nil;}
- (instancetype)colorWithAlphaComponent:(double)a{return self;}
- (id)CGColor{return self;}
@end

static int attached,halos;
@interface CAGradientLayer : Stub {
    int type;
    CGPoint startPoint,endPoint,position;
    double opacity;
    CGRect bounds;
    id locations,colors;
}
@property int type;
@property CGPoint startPoint,endPoint,position;
@property double opacity;
@property CGRect bounds;
@property(assign) id locations,colors;
+ (instancetype)layer;
- (void)removeFromSuperlayer;
- (void)insertSublayer:(CAGradientLayer*)layer atIndex:(int)i;
@end
@implementation CAGradientLayer
@synthesize type,startPoint,endPoint,position,opacity,bounds,locations,colors;
+ (instancetype)layer{return [self alloc];}
- (void)removeFromSuperlayer{--halos;}
- (void)insertSublayer:(CAGradientLayer*)layer atIndex:(int)i{++halos;}
@end

@interface CCPMBarCanvas : Stub {
    CCPMBarCanvas *front;
    BOOL hidden;
    CGRect bounds;
    CGPoint center;
@public
    MBScene scene;
    CGFloat opacity,magnification,room;
    unsigned paints;
    int depth;
}
@property(assign) CCPMBarCanvas *front;
@property BOOL hidden;
@property CGRect bounds;
@property CGPoint center;
- (instancetype)initWithFrame:(CGRect)frame;
- (void)removeFromSuperview;
- (void)setNeedsDisplay;
@end
@implementation CCPMBarCanvas
@synthesize front,hidden,bounds,center;
- (instancetype)initWithFrame:(CGRect)frame{bounds=frame;hidden=YES;return self;}
- (void)removeFromSuperview{assert(depth!=0);depth=0;--attached;}
- (void)setNeedsDisplay{++paints;}
@end

@interface CCPMMeter : Stub {double barLevel;}
@property double barLevel;
- (void)copyBarInput:(MBInput *)input;
- (void)applyParticleInk:(CCPMBarCanvas*)canvas;
@end
@implementation CCPMMeter
@synthesize barLevel;
- (void)copyBarInput:(MBInput *)input{
    *input=(MBInput){.rms=.23*barLevel};
    for(int i=0;i<MBBands;i++) input->v[i]=barLevel;
}
- (void)applyParticleInk:(CCPMBarCanvas*)canvas{}
@end

@interface Album : Stub {
    CCPMBarCanvas *_barFront,*_barRear,*_imageView;
    CCPMMeter *_effects;
    CAGradientLayer *_barHalo,*layer;
    BOOL _ring,_zoom,_pacedDrawing,_warmSheet,_deferRear;
    struct {unsigned mode,outer,inner;} _plan;
    double _barUnit,_lastRoom,_orbitRate94,_orbitPhase94,_twinPhase100,_mysticGain101;
}
@property(assign) CAGradientLayer *layer;
- (void)run;
@end
@implementation Album
@synthesize layer;
- (void)insertSubview:(CCPMBarCanvas*)c aboveSubview:(CCPMBarCanvas*)image {
    assert(image==_imageView);c->depth=1;++attached;
}
- (void)insertSubview:(CCPMBarCanvas*)c belowSubview:(CCPMBarCanvas*)image {
    assert(image==_imageView);c->depth=-1;++attached;
}
#include "bars.inc"
- (void)run {
    _imageView=[CCPMBarCanvas alloc];
    layer=[CAGradientLayer layer];
    _effects=[CCPMMeter alloc];
    unsigned styles[]={MBTwinOrbit,MBOrbit,MBMystic,MBMoon,MBMinis,MBLotus,MBKoi,MBStarWing,MBGalaxy,MBAurora,MBNone};
    for(int i=0;i<11000;i++){
        _plan.mode=styles[i%11];
        _lastRoom=(i&1)?42:95;
        _ring=(i>>1)&1;
        _zoom=(i>>6)&1;
        double coverSide=(double[]){44,51.2,79.2,76}[i%4];
        _imageView.bounds=CGRectMake(0,0,coverSide,coverSide);
        _pacedDrawing=(i>>2)&1;
        _warmSheet=(i>>3)&1;
        reduce=(i>>4)&1;
        _plan.inner=i%50+1;
        _orbitRate94=(i&1?-1:1)*MBTau/(10+i%111);
        _deferRear=i%5==0;
        _mysticGain101=.5+(i%31)*.05;
        _effects.barLevel=.8;
        [self layoutBars:coverSide];
        [self layoutBars:coverSide];
        BOOL orbits=MBUsesOrbit(_plan.mode);
        assert(halos==!!_plan.mode && attached==!!_plan.mode+orbits);
        if(!_plan.mode){assert(!_barRear && !_barFront && !_barHalo);continue;}
        assert(_barFront->depth==1 && _barFront->scene.mode==_plan.mode);
        assert(_barFront->scene.limit==_plan.inner);
        if(orbits)assert(_barRear.front==_barFront && _barRear->depth==-1);
        else assert(!_barRear);
        unsigned rearCount=orbits?_barRear->paints:0;
        double twin=_twinPhase100,single=_orbitPhase94;
        [self updateBars:1./60 pulse:1 meter:_effects];
        assert(!_barFront.hidden && _barFront->magnification>0);
        assert(_imageView.bounds.size.width==coverSide && _imageView.bounds.size.height==coverSide);
        if (!_zoom && !_ring) assert(_barFront->magnification>=_barUnit);
        assert(_barFront->scene.light==(_pacedDrawing || _warmSheet || _lastRoom<60));
        if(orbits){
            assert(!_barRear.hidden && _barRear->paints==rearCount+!_deferRear);
            assert(_barFront->scene.reverse100==(_orbitRate94<0));
            if(_plan.mode==MBMystic){
                MBScene *state=&_barFront->scene;
                assert(state->mystic.gain==_mysticGain101);
                assert(state->mystic.drive>0 && state->mystic.still==reduce);
                assert((state->mystic.cycle!=0)==!reduce);
                assert(fabs(state->phase-(reduce?0:_orbitRate94/60))<1e-9);
            }else assert(_barFront->scene.phase==(_plan.mode==MBOrbit?_orbitPhase94:_twinPhase100));
        }
        assert((_twinPhase100!=twin)==(_plan.mode==MBTwinOrbit&&!reduce));
        assert((_orbitPhase94!=single)==(_plan.mode==MBOrbit&&!reduce));
        _effects.barLevel=0;
        for(int j=0;j<12;j++)[self updateBars:1./60 pulse:1 meter:_effects];
        assert(_barFront.hidden && (!orbits||_barRear.hidden));
        _effects.barLevel=.68;
        [self updateBars:1./60 pulse:1 meter:_effects];
        assert(!_barFront.hidden && (!orbits||!_barRear.hidden));
    }
}
@end
int main(void){
    [[Album alloc] run];
    puts("PASS 11000 style changes, mounting, depth, phase isolation, paced drawing, reduced motion, idle and restart");
}
