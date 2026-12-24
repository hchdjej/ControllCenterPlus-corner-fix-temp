#include "../Common/MusicCorner98.h"
#include "../Common/MusicCorner99.h"
#include "../Common/VideoGeometry.h"
#include <assert.h>
#include <objc/runtime.h>
#include <stdio.h>
#include <string.h>
typedef struct {double width,height;} CGSize;
typedef struct {struct {double x,y;} origin; CGSize size;} CGRect;
#define CGRectMake(x,y,w,h) ((CGRect){{(x),(y)},{(w),(h)}})
static BOOL CGRectEqualToRect(CGRect a,CGRect b) { return memcmp(&a,&b,sizeof(a))==0; }

__attribute__((objc_root_class))
@interface UIView { Class isa;
    UIView *parent,*below;
    BOOL touch,_hidden,clipped,inaccessible;
    CGRect rawBounds,rawFrame;
    double cornerRadius;
    unsigned maskedCorners;
@public
    double requested;
    BOOL isLocal;
}
+(instancetype)alloc;
-(instancetype)initWithFrame:(CGRect)frame;
@property(assign) UIView *superview,*below;
@property BOOL hidden,userInteractionEnabled,clipsToBounds,accessibilityElementsHidden;
@property(nonatomic) CGRect bounds,frame;
@property unsigned maskedCorners;
@property double cornerRadius;
-(UIView *)window;
-(UIView *)layer;
-(BOOL)isDescendantOfView:(UIView *)a;
-(void)addSubview:(UIView *)v;
-(void)insertSubview:(UIView *)v belowSubview:(UIView *)front;
-(void)insertSubview:(UIView *)v atIndex:(unsigned)i;
-(void)removeFromSuperview;
-(BOOL)usesModuleCorner96;
-(double)requestedSide97;
-(void)placeIn:(CGRect)region modules:(CGRect)pin presented:(BOOL)shown empty:(BOOL)empty;
@end
@implementation UIView
@synthesize superview=parent,below,hidden=_hidden,userInteractionEnabled=touch,clipsToBounds=clipped,accessibilityElementsHidden=inaccessible,bounds=rawBounds,frame=rawFrame,maskedCorners,cornerRadius;
+(instancetype)alloc {return class_createInstance(self,0);}
-(instancetype)initWithFrame:(CGRect)rect {self.frame=rect;touch=YES;return self;}
-(void)setFrame:(CGRect)rect {rawFrame=rect;rawBounds.size=rawFrame.size;}
-(UIView *)window {return parent?[parent window]:self;}
-(UIView *)layer {return self;}
-(BOOL)isDescendantOfView:(UIView *)a {return self==a || (parent && [parent isDescendantOfView:a]);}
-(void)addSubview:(UIView *)v {v.superview=self;}
-(void)insertSubview:(UIView *)v belowSubview:(UIView *)front {assert(front.superview==self);v.superview=self;v.below=front;}
-(void)insertSubview:(UIView *)v atIndex:(unsigned)i {assert(i==0);v.superview=self;}
-(void)removeFromSuperview {parent=nil;}
-(BOOL)usesModuleCorner96 {return isLocal;}
-(double)requestedSide97 {return requested;}
-(void)placeIn:(CGRect)region modules:(CGRect)pin presented:(BOOL)shown empty:(BOOL)empty {
    if(!shown || empty){self.hidden=YES;[self removeFromSuperview];return;}
    assert(parent && region.size.width==parent.bounds.size.width);
    self.hidden=NO;
    CCPMCornerRect r=isLocal?CCPMCornerDraw99(requested,pin.origin.x+pin.size.width,pin.origin.y,pin.size.width,pin.size.height)
                           :CCPMScreen95(region.size.width,region.size.height,requested,139,40);
    self.frame=CGRectMake(r.x,r.y,r.side,r.side);
}
@end

@interface Panel:UIView {
@public
    UIView *_cornerCrop99,*_cornerGIF,*_shownHost,*_albumView,*_outputs,*content;
    BOOL _large,_cornerOpening97,_cornerStaged98,_effectsParked,_visible,_backgroundSuppressed,_cornerClosing95;
    struct {int mode;} _idle;
}
@end
@implementation Panel
-(UIView *)viewIfLoaded{return content;}
-(CCVShape)musicClipShape99:(CGRect)frame expanded:(BOOL)large {
    return CCVClipShape(frame.size.width,frame.size.height,large?33:19,15,15);
}
#include "mount.inc"
@end
int main(void) {
    Panel *p=[Panel alloc];
    UIView *host=p->_shownHost=[[UIView alloc] initWithFrame:CGRectMake(0,0,430,932)];
    UIView *tile=p->content=[[UIView alloc] initWithFrame:CGRectMake(90,180,166,166)];
    [host addSubview:tile];
    UIView *album=p->_albumView=[UIView alloc];
    [tile addSubview:album];
    UIView *out=[UIView alloc];
    UIView *gif=p->_cornerGIF=[UIView alloc];
    for(int i=0;i<5000;i++){
        gif->isLocal=YES;gif->requested=(i%2)?100:300;
        p->_large=(i%3)==1;
        if(p->_large){p->_outputs=out;[tile addSubview:out];}
        else{p->_outputs=nil;[out removeFromSuperview];}
        p->_cornerStaged98=p->_cornerOpening97=YES;p->_visible=NO;
        CCPMCornerRect guide={112,21,35};
        [p placeCorner97:guide hidden:NO];
        UIView *crop=p->_cornerCrop99;
        assert(crop && crop.superview==tile && crop.below==(p->_large?out:album));
        assert(!crop.userInteractionEnabled && crop.clipsToBounds && crop.accessibilityElementsHidden);
        assert(crop.cornerRadius==(p->_large?33:19) && crop.maskedCorners==15);
        assert(!gif.hidden && gif.superview==crop && gif.frame.size.width==gif->requested);
        p->_visible=YES;p->_cornerOpening97=NO;
        tile.frame=CGRectMake(30,410,344,166);
        [p placeCorner97:(CCPMCornerRect){253,9,72} hidden:NO];
        assert(crop==p->_cornerCrop99 && crop.bounds.size.width==344 && gif.superview==crop);
        assert(gif.frame.origin.x+.5*gif->requested==289);
        p->_idle.mode=CCPMIdleEmpty;[p placeCorner97:guide hidden:NO];
        assert(gif.hidden && !gif.superview);
        p->_idle.mode=0;[p placeCorner97:guide hidden:NO];assert(gif.superview==crop);
        p->_cornerClosing95=YES;[p placeCorner97:guide hidden:NO];assert(!gif.superview);
        p->_cornerClosing95=NO;[p placeCorner97:guide hidden:NO];assert(gif.superview==crop);
        if(i%2) {
            gif->isLocal=NO;
            [p placeCorner97:(CCPMCornerRect){0} hidden:NO];
            assert(!p->_cornerCrop99 && !crop.superview && gif.superview==host && gif.frame.origin.y==332.8);
        } else {
            gif->requested=12;
            [p placeCorner97:(CCPMCornerRect){110,13,12} hidden:NO];
            assert(!p->_cornerCrop99 && !crop.superview && gif.superview==tile && gif.frame.size.width==12);
        }
        [p placeCorner97:guide hidden:YES];assert(!gif.superview);
        object_dispose(crop);
        tile.frame=CGRectMake(90,180,166,166);
    }
    puts("PASS 5000 panel mounts, corner crop isolation, resizing, AirPlay layering, manual switch, idle and closing");
}
