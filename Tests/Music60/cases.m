#include "mocks.inc"
#define __unused __attribute__((unused))
#define CGRectZero CGRectMake(0,0,0,0)
#define CGSizeMake(w,h) ((CGSize){(w),(h)})
#define CGPointMake(x,y) ((CGPoint){(x),(y)})
#define CGRectGetMidX(f) ((f).size.width*.5)
#define CGRectGetMidY(f) ((f).size.height*.5)
#define CGAffineTransformMakeScale(w,h) CGSizeMake(w,h)
#define UIAccessibilityTraitButton 1
#define UIImageSymbolWeightMedium 2
typedef struct {double x,y;} CGPoint;
@protocol NSObject
+(BOOL)respondsToSelector:(SEL)s;
@end
@interface NSMethodSignature:NSObject
-(int)numberOfArguments;
-(const char *)methodReturnType;
-(const char *)getArgumentTypeAtIndex:(int)i;
@end
@implementation NSMethodSignature
-(int)numberOfArguments{return 3;}
-(const char *)methodReturnType{return "v";}
-(const char *)getArgumentTypeAtIndex:(int)i{assert(i==2);return "@";}
@end
@interface NSObject(Lookup)
+(BOOL)respondsToSelector:(SEL)s;
+(NSMethodSignature *)instanceMethodSignatureForSelector:(SEL)s;
-(id)valueForKey:(id)key;
@end
@implementation NSObject(Lookup)
+(BOOL)respondsToSelector:(SEL)s{return class_respondsToSelector(object_getClass(self),s);}
+(NSMethodSignature *)instanceMethodSignatureForSelector:(SEL)s{return [self instancesRespondToSelector:s]?[NSMethodSignature new]:nil;}
-(id)valueForKey:(id)key{assert([key isEqual:@"packageDescription"]);return [(CCUICAPackageView *)self packageDescription];}
@end
@interface UIView(Geometry)
@property BOOL isAccessibilityElement;
@property(assign) UIColor *tintColor;
@property CGPoint center;
@property CGSize transform;
@property CGRect bounds;
@property int tag;
-(void)setHighlighted:(BOOL)v;
@end
static int side;
static double mirror;
@implementation UIView(Geometry)
@dynamic isAccessibilityElement,tintColor,center,transform,bounds,tag;
-(void)setIsAccessibilityElement:(BOOL)v{assert(v);}
-(void)setTintColor:(id)v{assert(v);}
-(void)setCenter:(CGPoint)v{assert(v.x==v.y);}
-(void)setTransform:(CGSize)v{mirror=v.width;}
-(void)setBounds:(CGRect)v{assert(v.size.width>0);self.layer.bounds=v;}
-(int)tag{return side;}
-(void)setHighlighted:(BOOL)v{}
@end
static int calls;
static NSString *requested;
static double points;
@interface UIImageSymbolConfiguration:NSObject
+(id)configurationWithPointSize:(double)p weight:(int)w;
@end
@implementation UIImageSymbolConfiguration
+(id)configurationWithPointSize:(double)p weight:(int)w{points=p;return nil;}
@end
@interface UIImage(Symbol)
+(id)systemImageNamed:(NSString*)key withConfiguration:(id)configuration;
-(CGSize)size;
@end
@implementation UIImage(Symbol)
+(id)systemImageNamed:(NSString*)key withConfiguration:(id)configuration{requested=key;return [self new];}
-(CGSize)size{return CGSizeMake(points,points);}
@end
static BOOL loaded;
static Class NSClassFromString(NSString *s) {
    if(!loaded && [s isEqual:@"CCPMusicThemeProvider"]) return Nil;
    return objc_getClass(s.UTF8String);
}
static BOOL personalMoving;
static int personalChanges;
@interface CCPMButtonArt:NSObject { @public UIImage *poster; }
+(void)stopOn:(UIImageView *)view;
-(void)applyTo:(UIImageView *)view animate:(BOOL)active;
@end
@implementation CCPMButtonArt
+(void)stopOn:(UIImageView *)view{personalMoving=NO;}
-(void)applyTo:(UIImageView *)view animate:(BOOL)active{
    view.image=poster;personalMoving=active;personalChanges++;
}
@end
#include "subject.inc"
static NSUInteger generation;
static BOOL animated;
static UIImage *png;
@interface CCPMusicThemeProvider:NSObject
@end
@implementation CCPMusicThemeProvider
+(NSUInteger)musicGeneration{return generation;}
+(UIImage *)musicImage:(NSString *)key{calls++;requested=key;return png;}
+(id)musicPackage:(NSString *)key{
    assert([key isEqual:side==1?@"PlayPauseStop":@"ForwardBackward"]);
    return animated?@"mock.ca":nil;
}
@end
int main(void) {
    int total=0;
    for (side=0;side<3;side++) {
        loaded=NO;
        CCPMTransport *b=[[CCPMTransport alloc] initWithFrame:CGRectMake(0,0,48,48)];
        UIImageView *icon=b.subviews.lastObject;
        for(int i=0;i<100;i++) for(int big=0;big<2;big++) for(int play=0;play<2;play++) {
            NSString *want=side==1?(play?@"pause.fill":@"play.fill"):(side?@"forward.fill":@"backward.fill");
            loaded=NO;animated=NO;png=nil;
            [b showPlaying:play expanded:big];[b layoutSubviews];
            assert([requested isEqual:want] && icon.image && !icon.hidden);
            assert(points==(side==1?(big?34:23):(big?24:18)));
            loaded=YES;animated=YES;generation++;
            [b showPlaying:play expanded:big];[b layoutSubviews];
            assert(b.subviews.count==2 && icon.hidden && !icon.image);
            assert((mirror<0)==(side==0));
            if(side==1){
                CCUICAPackageView *v=b.subviews.lastObject;
                assert([v.stateName isEqual:play?@"pause":@"play"]);
                [b showPlaying:!play expanded:big];
                assert(v==b.subviews.lastObject && [v.stateName isEqual:play?@"play":@"pause"]);
            }
            png=[UIImage new];generation++;
            [b showPlaying:play expanded:big];[b layoutSubviews];
            assert(b.subviews.count==1 && !icon.hidden && icon.image==png && [requested isEqual:want]);
            int before=calls;
            [b showPlaying:play expanded:big];assert(calls==before);
            CCPMButtonArt *custom=[CCPMButtonArt new];
            custom->poster=[UIImage new];
            [b setPersonalArt:custom animate:YES];
            [b showPlaying:play expanded:big];[b layoutSubviews];
            assert(icon.image==custom->poster && personalMoving && !icon.hidden);
            int changes=personalChanges;
            generation++;
            [b setPersonalArt:custom animate:YES];
            [b showPlaying:play expanded:!big];
            assert(icon.image==custom->poster && changes==personalChanges);
            personalMoving=NO; // host removed animation but left poster image intact
            [b restorePersonalAnimation];
            assert(personalMoving && icon.image==custom->poster);
            [b setPersonalArt:custom animate:NO];
            [b restorePersonalAnimation];
            assert(!personalMoving && icon.image==custom->poster);
            [b setPersonalArt:nil animate:NO];
            [b showPlaying:play expanded:big];
            assert(icon.image==png && !icon.hidden);
            png=nil;animated=NO;generation++;
            [b showPlaying:play expanded:big];[b layoutSubviews];
            assert(icon.image && !icon.hidden && b.subviews.count==1 && [requested isEqual:want]);
            [b setHighlighted:YES];assert(b.alpha<1);[b setHighlighted:NO];assert(b.alpha==1);
            total++;
        }
    }
    printf("PASS %d MusicPlus transport cycles: provider absent, CA, PNG, personal overrides, animation stop, cached and restored SF symbols\n",total);
}
