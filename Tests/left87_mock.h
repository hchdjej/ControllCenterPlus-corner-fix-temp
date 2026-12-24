// Mocks for the layer API. No rendered pixels or iPhone timings are inferred.
#define CGRectGetMidX(r) ((r).x+.5*(r).size.width)
#define CGRectGetMidY(r) ((r).y+.5*(r).size.height)
#define CGRectIsInfinite(r) (!isfinite((r).size.width+(r).size.height))
static CGRect CGRectOffset(CGRect r,double x,double y){r.x+=x;r.y+=y;return r;}
static CGRect CGRectInset(CGRect r,double x,double y){
 return CGRectMake(r.x+x,r.y+y,r.size.width-2*x,r.size.height-2*y);
}
@interface UIScreen:NSObject
+(UIScreen *)mainScreen;
-(double)scale;
@end
@implementation UIScreen
+(UIScreen *)mainScreen{static UIScreen *screen;if(!screen) screen=[self new];return screen;}
-(double)scale{return 3;}
@end
#include "src/Common/ModuleGIFLeft.h"
#define CLASS(A,B) @interface A:B @end @implementation A @end
CLASS(UILabel,UIView)
CLASS(UIControl,UIView)
CLASS(UIImageView,UIView)
CLASS(CCUICAPackageView,UIView)
CLASS(CCPVideoPlate,UIView)
CLASS(BackgroundView,UIView)
CLASS(GlowView,UIView)
@implementation UIImageView(Images)
-(UIImageView*)image{return self;}
-(CGSize)size{return self.bounds.size;}
@end
@implementation NSMutableArray(Copies)
-(id)mutableCopy{return self.allObjects;}
@end
static BOOL mockTheme;
#define NSDictionary NSObject
#define CCActive() nil
#define CCSafeName(value) mockTheme
#define CCFlag(p,k) mockTheme
#define CCField(v,k) nil
#define CCLevelThemePackage(d) mockTheme
#define CCPIsThemePNG(v) mockTheme
#define CCPIsThemeRoot(v) mockTheme
static BOOL CCNamed(id v,NSString *k){return v && strstr(object_getClassName(v),k.UTF8String)!=NULL;}
#define kCAFillRuleEvenOdd 123
typedef struct {int count;CGRect r[3];} MockPath;
typedef MockPath *CGMutablePathRef;
static int paths=0;
static CGMutablePathRef CGPathCreateMutable(void){paths++;return calloc(1,sizeof(MockPath));}
static void CGPathAddRect(CGMutablePathRef p,void *t,CGRect r){assert(p->count<3);p->r[p->count++]=r;}
static void CGPathRelease(CGMutablePathRef p){free(p);}
@interface CAShapeLayer:CALayer{int rule;id color;double scale;MockPath copied;}
@property int fillRule;
@property(assign) id fillColor;
@property double contentsScale;
@property(assign) CGMutablePathRef path;
@end
@implementation CAShapeLayer
@synthesize fillRule=rule,fillColor=color,contentsScale=scale;
-(void)setPath:(CGMutablePathRef)p{copied=p?*p:(MockPath){0};}
-(CGMutablePathRef)path{return &copied;}
@end

// Minimal stand-ins for artwork, text and vector bounds in a layered package.
CLASS(CATextLayer,CALayer)
typedef MockPath *CGPathRef;
static CGRect CGPathGetPathBoundingBox(CGPathRef path){return path->r[0];}
@implementation NSString(Names91)
-(NSUInteger)length{return strlen(self.UTF8String);}
-(id)lowercaseString{return self;}
-(BOOL)containsString:(NSString *)piece{return strstr(self.UTF8String,piece.UTF8String)!=NULL;}
@end
