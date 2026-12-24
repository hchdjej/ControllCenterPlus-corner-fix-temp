#include <stdlib.h>
#include <objc/runtime.h>
#include <objc/message.h>
#include <assert.h>
#include <stdio.h>
#include <string.h>
#include "src/Common/VideoTint.h"
typedef double CGFloat;
typedef unsigned long UIControlEvents;
enum { UIControlEventValueChanged=1,UIControlEventTouchUpInside=2,UIControlEventPrimaryActionTriggered=4 };
static int events;
static void CCVTintControlChanged(void){ events++; }
typedef unsigned long NSUInteger;
typedef struct {double width,height;} CGSize;
typedef struct {double x,y;CGSize size;} CGRect;
static CGRect CGRectMake(double x,double y,double w,double h){return (CGRect){x,y,{w,h}};}
#define CGRectIntersection(a,b) (a)
#define CGRectIsEmpty(a) ((a).size.width<=0)
static BOOL CGRectEqualToRect(CGRect a,CGRect b){return !memcmp(&a,&b,sizeof(CGRect));}
#define MIN(a,b) ((a)<(b)?(a):(b))
#define UIAccessibilityTraitSelected 4
#define UIAccessibilityIsReduceMotionEnabled() NO
#define kCACornerCurveContinuous nil
#define kCAMediaTimingFunctionEaseInEaseOut nil
typedef struct {NSUInteger state;id *itemsPtr; unsigned long *mutationsPtr;unsigned long extra[5];} NSFastEnumerationState;
@protocol NSFastEnumeration
-(NSUInteger)countByEnumeratingWithState:(NSFastEnumerationState*)s objects:(id*)arr count:(NSUInteger)n;
@end
__attribute__((objc_root_class)) @interface NSObject { Class isa; }
+(id)new; +(Class)class; -(Class)class; -(BOOL)isKindOfClass:(Class)c; -(BOOL)respondsToSelector:(SEL)s;
@end
@implementation NSObject
+(id)new{return class_createInstance(self,0);}
+(Class)class{return self;}
-(Class)class{return object_getClass(self);}
-(BOOL)isKindOfClass:(Class)c{for(Class h=object_getClass(self);h;h=class_getSuperclass(h))if(c==h)return YES;return NO;}
-(BOOL)respondsToSelector:(SEL)s{return class_respondsToSelector(object_getClass(self),s);}
@end
@interface NSString:NSObject {const char *data;unsigned int len;} -(const char*)UTF8String; -(NSString*)stringByAppendingString:(NSString*)k;
@end
@implementation NSString
-(const char*)UTF8String{return data;}
-(NSString*)stringByAppendingString:(NSString*)k{ NSString *v=[NSString new];char *str=calloc(1,512);snprintf(str,512,"%s%s",data,k.UTF8String);v->data=str;return v;}
@end
#define NSSelectorFromString(k) sel_registerName((k).UTF8String)
@interface NSNumber:NSObject {float f;} +(id)numberWithFloat:(float)v; -(BOOL)boolValue;
@end
@implementation NSNumber
+(id)numberWithFloat:(float)v{NSNumber *t=[self new];t->f=v;return t;}
-(BOOL)boolValue{return f!=0;}
@end
@interface NSMutableArray<T>:NSObject<NSFastEnumeration>{id items[256];NSUInteger size;}
+(instancetype)array; -(void)addObject:(id)v; -(T)lastObject; -(T)at:(NSUInteger)i; -(NSUInteger)count; -(void)removeAllObjects; -(void)removeLastObject;
@end
@implementation NSMutableArray
+(instancetype)array{return [self new];}
-(void)addObject:(id)v{assert(size<256);items[size++]=v;}
-(id)lastObject{return size?items[size-1]:nil;}
-(id)at:(NSUInteger)i{return items[i];}
-(NSUInteger)count{return size;}
-(void)removeAllObjects{size=0;}
-(void)removeLastObject{--size;}
-(NSUInteger)countByEnumeratingWithState:(NSFastEnumerationState*)s objects:(id*)arr count:(NSUInteger)n{if(s->state)return 0;s->state=1;s->itemsPtr=items;s->mutationsPtr=&size;return size;}
@end
#define NSArray NSMutableArray
@interface UIColor:NSObject
+(UIColor*)whiteColor; -(id)CGColor;
@end
@implementation UIColor
+(UIColor*)whiteColor{return [self new];} -(id)CGColor{return self;}
@end
@interface CABasicAnimation:NSObject{id a,b,c;double d,speed,timeOffset;}
@property(assign) id fromValue,toValue,timingFunction;
@property double duration,speed,timeOffset;
+(id)animationWithKeyPath:(id)key;
@end
@implementation CABasicAnimation
@synthesize fromValue=a,toValue=b,timingFunction=c,duration=d,speed=speed,timeOffset=timeOffset;
+(id)animationWithKeyPath:(id)key{return [self new];}
@end
@interface CAMediaTimingFunction:NSObject
+(id)functionWithName:(id)name;
@end
@implementation CAMediaTimingFunction
+(id)functionWithName:(id)name{return nil;}
@end
@interface CALayer:NSObject{CALayer *parent,*masked;id nm,ink,curve;CABasicAnimation *held;float op;double rad;CGRect box,bds;@public CALayer *leaf;int children;}
@property(assign) CALayer *superlayer,*mask;
@property(assign) id name,backgroundColor,cornerCurve;
@property float opacity; @property double cornerRadius;
@property CGRect frame,bounds;
-(id)animationForKey:(NSString*)k;+(CALayer*)layer;-(CALayer*)presentationLayer;
-(void)addSublayer:(CALayer*)child;-(void)insertSublayer:(CALayer*)child above:(CALayer*)other;-(void)insertSublayer:(CALayer*)child atIndex:(int)n;
-(void)removeFromSuperlayer;-(void)removeAnimationForKey:(id)k;-(void)addAnimation:(CABasicAnimation*)a forKey:(id)k;-(CGRect)convertRect:(CGRect)r toLayer:(CALayer*)l;
@end
@implementation CALayer
@synthesize superlayer=parent,mask=masked,name=nm,backgroundColor=ink,cornerCurve=curve,opacity=op,cornerRadius=rad,frame=box,bounds=bds;
+(CALayer*)layer{CALayer *t=[self new];t.opacity=1;t.bounds=(CGRect){0,0,{100,100}};return t;}
-(CALayer*)presentationLayer{return nil;}
-(void)addSublayer:(CALayer*)child{child.superlayer=self;leaf=child;children++;}
-(void)insertSublayer:(CALayer*)child above:(CALayer*)other{[self addSublayer:child];}
-(void)insertSublayer:(CALayer*)child atIndex:(int)n{[self addSublayer:child];}
-(void)removeFromSuperlayer{if(parent){parent->children--;if(parent->leaf==self)parent->leaf=nil;parent=nil;}}
-(id)animationForKey:(NSString*)k{return held;}
-(void)removeAnimationForKey:(id)k{held=nil;}
-(void)addAnimation:(CABasicAnimation*)a forKey:(id)k{if(a.duration==1){assert(a.speed==0 && a.timeOffset==.5);held=a;}else assert(fabs(a.duration-.17)<.001);}
-(CGRect)convertRect:(CGRect)r toLayer:(CALayer*)l{return r;}
@end
@interface UIView:NSObject{UIView *parent,*win,*plate;CALayer *l;NSMutableArray *kids;BOOL h,sel;double al;NSUInteger attrs;id controller;}
@property(assign) UIView *superview,*window,*highlightedBackgroundView;
@property(assign) CALayer *layer;
@property(assign) NSMutableArray *subviews;
@property(assign) id owner;
@property BOOL hidden,selected;
@property double alpha;
@property NSUInteger accessibilityTraits;
-(CGRect)bounds;-(void)add:(UIView*)v;-(BOOL)isDescendantOfView:(UIView*)v;
@end
@implementation UIView
@synthesize superview=parent,window=win,highlightedBackgroundView=plate,layer=l,subviews=kids,owner=controller,hidden=h,selected=sel,alpha=al,accessibilityTraits=attrs;
+(id)new{UIView *v=[super new];v.layer=[CALayer layer];v.alpha=1;v.window=v;v.subviews=[NSMutableArray array];return v;}
-(CGRect)bounds{return self.layer.bounds;}
-(void)add:(UIView*)v{v.superview=self;v.layer.superlayer=l;[kids addObject:v];}
-(BOOL)isDescendantOfView:(UIView*)v{for(UIView *i=self;i;i=i.superview)if(i==v)return YES;return NO;}
@end
#define CLASS(A,B) @interface A:B @end @implementation A @end
@interface UIControl:UIView { @public id listener; SEL eventAction; }
-(void)addTarget:(id)target action:(SEL)cmd forControlEvents:(unsigned long)mask;
-(void)removeTarget:(id)target action:(SEL)cmd forControlEvents:(unsigned long)mask;
-(void)fire;
@end
@implementation UIControl
-(void)addTarget:(id)target action:(SEL)cmd forControlEvents:(unsigned long)mask {assert(mask==7);listener=target;eventAction=cmd;}
-(void)removeTarget:(id)target action:(SEL)cmd forControlEvents:(unsigned long)mask {if(listener==target)listener=nil;}
-(void)fire{ if(listener)((void(*)(id,SEL,id))objc_msg_lookup(listener,eventAction))(listener,eventAction,self); }
@end
CLASS(UISlider,UIControl)
CLASS(CCUIButtonModuleView,UIControl)
CLASS(CCUIRoundButton,UIControl)
CLASS(CCPConnectionTile,UIControl)
CLASS(FCUIActivityControl,UIControl)
CLASS(UITableViewCell,UIView)
CLASS(UICollectionViewCell,UIView)
CLASS(UIImageView,UIView)
CLASS(UILabel,UIView)
CLASS(UIViewController,UIView)
static BOOL CCNamed(id v,NSString *key){return !!strstr(object_getClassName(v),key.UTF8String);}
static UIViewController *CCController(UIView *v,NSString *key){return v.owner;}
@interface ModuleSignals:UIViewController { @public int state; }
@end
@implementation ModuleSignals
-(BOOL)isRecording{return state==9;}
-(BOOL)isListening{return state==10;}
-(BOOL)isTorchOn{return state==11;}
-(BOOL)isRunning{return state==13;}
-(BOOL)isMirroring{return state==14;}
-(BOOL)isEnabled{return state==1;}
@end
static id CCField(id v,NSString *key){
 if([v isKindOfClass:ModuleSignals.class] && [v respondsToSelector:NSSelectorFromString(key)]){
   SEL sel=NSSelectorFromString(key);
   BOOL r=((BOOL(*)(id,SEL))objc_msg_lookup(v,sel))(v,sel);
   return [NSNumber numberWithFloat:r];
 }
 if(!strcmp(key.UTF8String,"highlightedBackgroundView"))return [v highlightedBackgroundView];
 if(!strcmp(key.UTF8String,"isSelected"))return [NSNumber numberWithFloat:[v selected]];
 return nil;
}
@interface CCVTileTint:NSObject {NSMutableArray *_marks;UIView *_button;}
-(void)applyTo:(UIView*)content video:(CALayer*)video slot:(int)slot expanded:(BOOL)expanded;
-(void)clear;
@end
#include "src/Common/PowerSync.h"
static BOOL mockSaving;
@interface NSProcessInfo:NSObject
+(instancetype)processInfo;
-(BOOL)isLowPowerModeEnabled;
@property(readonly,getter=isLowPowerModeEnabled) BOOL lowPowerModeEnabled;
@end
@implementation NSProcessInfo
+(instancetype)processInfo{static id proc;if(!proc)proc=[self new];return proc;}
-(BOOL)isLowPowerModeEnabled{return mockSaving;}
@end
