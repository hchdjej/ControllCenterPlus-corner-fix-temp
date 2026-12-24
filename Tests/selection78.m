#include <objc/runtime.h>
#include <stdio.h>
#include <assert.h>
#include "../Common/StackSurface.h"
typedef double CGFloat;
typedef struct { struct {double x,y;}origin;struct {double width,height;}size;} CGRect;
#define CGRectMake(x,y,w,h) ((CGRect){{x,y},{w,h}})
#define CGRectEqualToRect(a,b) equal(a,b)
static bool equal(CGRect a,CGRect b) {return !memcmp(&a,&b,sizeof(a));}
#define CGRectIsEmpty(r) ((r).size.width<=0 || (r).size.height<=0)
#define CGRectIsInfinite(r) 0
#define CGAffineTransformIsIdentity(t) (!(t))
#define kCACornerCurveContinuous nil
typedef struct { unsigned long state;id *itemsPtr;unsigned long *mutationsPtr;unsigned long extra[5]; } State;
__attribute__((objc_root_class))
@interface NSObject { Class isa; }
+(id)new;
+(Class)class;
-(Class)class;
-(BOOL)isKindOfClass:(Class)c;
-(id)retain;
-(oneway void)release;
@end
@implementation NSObject
+(id)new {return class_createInstance(self,0);}
+(Class)class{return self;}
-(Class)class{return object_getClass(self);}
-(BOOL)isKindOfClass:(Class)c {return object_getClass(self)==c;}
-(id)retain{return self;}
-(oneway void)release{}
@end
@interface NSHashTable:NSObject { id items[6];unsigned n; }
+(id)weakObjectsHashTable;
-(NSHashTable *)allObjects;
-(void)addObject:(id)v;
-(void)removeObject:(id)v;
-(unsigned long)countByEnumeratingWithState:(State *)s objects:(id *)b count:(unsigned long)n;
@end
@implementation NSHashTable
+(id)weakObjectsHashTable{return [self new];}
-(NSHashTable *)allObjects{return self;}
-(void)addObject:(id)v {assert(n<6);items[n++]=v;}
-(void)removeObject:(id)v {for(unsigned k=0;k<n;k++)if(items[k]==v){items[k]=items[--n];break;}}
-(unsigned long)countByEnumeratingWithState:(State *)s objects:(id *)b count:(unsigned long)count{
    static unsigned long x;
    if(s->state++)return 0;assert(count>=n);
    s->itemsPtr=b;s->mutationsPtr=&x;
    for(unsigned j=0;j<n;j++)b[j]=items[j];return n;
}
@end
static unsigned strokes;
@interface CALayer:NSObject {
@public CALayer *mask,*superlayer;CGRect frame;CGFloat borderWidth,cornerRadius;
id borderColor,cornerCurve,name,backgroundColor;
}
@property(assign) CALayer *mask;
@property CGRect frame;
@property CGFloat borderWidth,cornerRadius;
@property(assign) id borderColor,cornerCurve,name,backgroundColor;
+(id)layer;
+(CALayer *)whiteColor;
+(CALayer *)blackColor;
-(id)CGColor;
-(void)addSublayer:(CALayer *)layer;
-(void)removeFromSuperlayer;
@end
@implementation CALayer
@synthesize frame,mask,borderWidth,cornerRadius,borderColor,cornerCurve,name,backgroundColor;
+(id)layer {return [self new];}
+(CALayer *)blackColor{return nil;}
+(CALayer *)whiteColor{return nil;}
-(id)CGColor {return nil;}
-(void)addSublayer:(CALayer *)v{assert(!v->superlayer);v->superlayer=self;strokes++;}
-(void)removeFromSuperlayer{if(superlayer){assert(strokes);--strokes;superlayer=nil;}}
@end
#define UIColor CALayer
@interface CCUIButtonModuleView:NSObject {
@public CCUIButtonModuleView *_highlightedBackgroundView,*superview;
id style;BOOL on,transform;CALayer *layer;CGRect bounds;CGFloat displayScale;
}
@property(assign) CCUIButtonModuleView *superview;
@property(assign) CALayer *layer;
@property CGRect bounds;
@property CGFloat displayScale;
@property BOOL transform;
-(CCUIButtonModuleView *)traitCollection;
-(BOOL)isSelected;
-(CGRect)convertRect:(CGRect)r toView:(id)child;
@end
#define UIView CCUIButtonModuleView
#define UIControl CCUIButtonModuleView
@implementation CCUIButtonModuleView
@synthesize superview,layer,bounds,displayScale,transform;
+(id)new {UIView *v=[super new];v->layer=[CALayer new];v->displayScale=3;return v;}
-(CCUIButtonModuleView *)traitCollection{return self;}
-(BOOL)isSelected{return on;}
-(CGRect)convertRect:(CGRect)r toView:(id)child{return r;}
@end
#define objc_getAssociatedObject(v,k) ((v)->style)
#define objc_setAssociatedObject(v,k,s,a) ((v)->style=(s))
#define CCField(v,k) ((v)->_highlightedBackgroundView)
#include "style.inc"
int main(void) {
    UIView *v[3],*fill[3],*other=[UIView new];CALayer *foreign=[CALayer new];
    for(int k=0;k<3;k++){v[k]=[UIView new];fill[k]=[UIView new];}
    for(int j=0;j<12000;j++){
        for(int k=0;k<3;k++){
            UIView *b=v[k],*f=fill[k];
            b->displayScale=2+j%2;
            b->bounds=f->bounds=CGRectMake(0,0,158+j%19,75+j%5);
            b->_highlightedBackgroundView=f;f.superview=b;
            f.layer.frame=b.bounds; f.layer.cornerRadius=19;
            b->on=YES;CCPDrawSelection(b,YES);
            assert(f.layer.mask && equal(f.layer.frame,b.bounds));
            CCPSelectionStyle *s=b->style;
            assert(s.stroke.borderWidth==1./b.displayScale);
            CCPDrawSelection(b,YES);assert(b->style==s);
            b->on=NO;CCPDrawSelection(b,YES);assert(!s.stroke.borderWidth);
            if(k==0){
                // The button stays put but the material is replaced.
                b->on=YES;b->_highlightedBackgroundView=other;
                other.superview=b;other.bounds=b.bounds;other.layer.frame=b.bounds;
                CCPDrawSelection(b,YES);assert(!f.layer.mask && other.layer.mask);
            }
            if(k==1) f.layer.mask=foreign;
            if(k==2) f.layer.frame=CGRectMake(0,0,173,72);
        }
        CCPReleaseAllSelections();
        assert(!strokes && !other.layer.mask);
        for(int k=0;k<3;k++){
            assert(!v[k]->style && fill[k].layer.cornerRadius==19);
            assert(fill[k].layer.mask==(k==1?foreign:nil));
            if(k==2)assert(equal(fill[k].layer.frame,CGRectMake(0,0,173,72)));
            fill[k].layer.mask=nil;
            v[k]->on=YES;CCPDrawSelection(v[k],NO);assert(!v[k]->style);
        }
    }
    puts("PASS 12000 group resets, 36000 buttons, deselection, replacement, autosizing, 2x/3x scale and unrelated masks. No residual group mask/border or native frame writes.");
}
