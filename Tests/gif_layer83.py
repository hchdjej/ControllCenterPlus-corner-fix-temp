"""Compile the released Objective-C display method against small GNU ABI
doubles. Capture animation settings without faking phone performance."""
from pathlib import Path
from tempfile import TemporaryDirectory
import os,subprocess as sp
src=Path("Common/ModuleGIF.m").read_text()
body=src[src.index('- (void)display:'):].split('@end')[0].replace('__bridge id','id')
mock=Path('Tests/Tint35/mocks.h').read_text().split('@interface CABasicAnimation')[0]
mock=mock.replace('items[256]','items[2112]').replace('size<256','size<2112')
prefix=r'''
#include "src/Common/ModuleGIFPlayback.h"
typedef double CFTimeInterval;
typedef long NSInteger;
#define kCAFillModeBackwards @"backwards"
static int depth,disabled,cropped;
@interface CATransaction:NSObject
@end
@implementation CATransaction
+(void)begin{assert(!depth++);cropped=disabled=0;}
+(void)setDisableActions:(BOOL)b{disabled=b;}
+(void)commit{assert(depth--==1 && disabled && cropped);}
@end
@interface NSNumber(Time)
-(double)doubleValue;
@end
@implementation NSNumber(Time)
-(double)doubleValue{return f;}
@end
typedef struct {float min,max,pref;} CAFrameRateRange;
static CAFrameRateRange CAFrameRateRangeMake(float a,float b,float c){
 assert(a>0 && a<=c && c<=b && b<=120);
 return (CAFrameRateRange){a,b,c};
}
static unsigned maxHz;static int low;
@interface NSProcessInfo:NSObject
+(NSProcessInfo*)processInfo;-(BOOL)lowPowerModeEnabled;
@end
@implementation NSProcessInfo
+(NSProcessInfo*)processInfo{static NSProcessInfo *p;if(!p)p=[self new];return p;}
-(BOOL)lowPowerModeEnabled{return low;}
@end
static double now;
static double CACurrentMediaTime(void){return now;}
@interface UIScreen:NSObject
+(instancetype)mainScreen;
-(double)scale;
-(NSInteger)maximumFramesPerSecond;
@end
@implementation UIScreen
+(instancetype)mainScreen{static id x;if(!x)x=[self new];return x;}
-(double)scale{return 3;}
-(NSInteger)maximumFramesPerSecond{return maxHz;}
@end
#define kCAAnimationDiscrete @"discrete"
#define kCAMediaTimingFunctionLinear @"linear"
@interface CAMediaTimingFunction:NSObject
+(id)functionWithName:(id)x;
@end
@implementation CAMediaTimingFunction
+(id)functionWithName:(id)x{return x;}
@end
@interface CAKeyframeAnimation:NSObject {
@public NSString *path;
 NSArray *vals,*times;
 double secs,repeat,start;
 id timing,mode,fill;
}
@property(assign) NSArray *values,*keyTimes;
@property double duration,repeatCount,beginTime;
@property(assign) id calculationMode,timingFunction,fillMode;
@property CAFrameRateRange preferredFrameRateRange;
+(instancetype)animationWithKeyPath:(NSString *)s;
@end
@implementation CAKeyframeAnimation
@synthesize values=vals,keyTimes=times,duration=secs,repeatCount=repeat,beginTime=start;
@synthesize fillMode=fill,calculationMode=mode,timingFunction=timing,preferredFrameRateRange;
+(instancetype)animationWithKeyPath:(NSString *)s{CAKeyframeAnimation *a=[self new];a->path=s;return a;}
@end
@interface Cell:NSObject { @public int index; }
-(CGRect)CGRectValue;
@end
@implementation Cell
-(CGRect)CGRectValue{return CGRectMake(index/3000.,.01,.04,.04);}
@end
@interface NSMutableArray(First)
-(Cell *)firstObject;
-(id)objectAtIndex:(NSUInteger)i;
@end
@implementation NSMutableArray(First)
-(id)objectAtIndex:(NSUInteger)i{assert(i<size);return items[i];}
-(Cell *)firstObject{return items[0];}
@end
@interface CALayer:NSObject {
@public CGRect crop;id picture;CAKeyframeAnimation *anim;
}
@property(assign) id contents;
@property CGRect contentsRect;
-(void)setContentsScale:(double)s;
-(double)convertTime:(double)t fromLayer:(id)v;
-(void)addAnimation:(CAKeyframeAnimation*)a forKey:(NSString*)s;
-(void)removeAnimationForKey:(NSString*)s;
@end
@implementation CALayer
-(void)setContentsScale:(double)s{assert(s==3);}
-(void)setContentsRect:(CGRect)r{assert(depth && disabled);crop=r;cropped=1;}
-(CGRect)contentsRect{return crop;}
-(void)setContents:(id)v{assert(cropped && depth && disabled);picture=v;}
-(id)contents{return picture;}
-(double)convertTime:(double)t fromLayer:(id)v{return t;}
-(void)addAnimation:(CAKeyframeAnimation*)a forKey:(NSString*)s{assert(depth && cropped && disabled && a.fillMode);anim=a;}
-(void)removeAnimationForKey:(NSString*)s{anim=nil;}
@end
@interface Frames:NSObject {
@public NSArray *_values,*_times;id _sheet;double _seconds;unsigned _shortest;
}
-(id)layerImage;
@end
@implementation Frames
-(id)layerImage{return _sheet?:_values.firstObject;}
'''
prefix=prefix.replace('double secs,repeat,start;', 'double secs,repeat,start;CAFrameRateRange preferredFrameRateRange;')
suffix=r'''
@end
int main(void){
 int cases=0;
 for(low=0;low<=1;low++)for(int sheet=0;sheet<2;sheet++)for(maxHz=60;maxHz<=120;maxHz+=60)for(int duration=10;duration<=100;duration+=10){
  unsigned n=sheet?2000:120;
  uint32_t ms[2000]={0};
  for(unsigned j=0;j<n;j++)ms[j]=duration;
  CCGIFSchedule q;assert(CCGIFPlan(ms,n,&q));
  Frames *f=[Frames new];f->_sheet=sheet?[Cell new]:nil;
  f->_seconds=q.seconds;f->_shortest=q.shortest;
  f->_values=[NSMutableArray array];f->_times=[NSMutableArray array];
  for(unsigned j=0;j<n;j++){Cell *c=[Cell new];c->index=j;[f->_values addObject:c];}
  for(unsigned j=0;j<=n;j++)[f->_times addObject:[NSNumber numberWithFloat:q.time[j]]];
  CALayer *v=[CALayer new];
  now=927.317;
  [f display:v profile:CCGIFNormal epoch:9];
  CAKeyframeAnimation *a=v->anim;
  assert(a && a.keyTimes.count==n+1 && a.values.count==n);
  assert(a.duration==q.seconds && isinf(a.repeatCount));
  assert(fabs(now-a.beginTime-fmod(now-9,q.seconds))<1.e-8);
  assert(!strcmp(a->path.UTF8String,sheet?"contentsRect":"contents"));
  assert(!strcmp([a.calculationMode UTF8String],"discrete"));
  assert(!strcmp([a.timingFunction UTF8String],"linear"));
  assert(a.preferredFrameRateRange.max==(low?60:maxHz));
  assert(a.preferredFrameRateRange.pref==CCGIFPreferredHz(duration,low?60:maxHz));
  assert(v.contents==f.layerImage && v.contentsRect.size.width==(sheet?.04:1));
  assert(!depth);
  if(sheet)assert(fabs(v.contentsRect.x*3000-floor(fmod(now-9,q.seconds)*1000/duration))<1e-6);
  [f display:v profile:CCGIFStill epoch:9];
  assert(!depth && !v->anim && v.contents==f.layerImage && v.contentsRect.x==0);
  now+=3.33;
  [f display:v profile:CCGIFNormal epoch:9];
  assert(v->anim && fabs(now-v->anim.beginTime-fmod(now-9,q.seconds))<1.e-8);
  cases++;
 }
 printf("PASS %d display scenarios with the production method on 60/120 Hz mock screens, both storage formats, pause and resume.\n",cases);
}
'''
with TemporaryDirectory() as folder:
    root=Path(folder)
    (root/'src').symlink_to(Path.cwd())
    inc=os.getenv('OBJC_INCLUDE') or sp.check_output(['gcc','-print-file-name=include'],text=True).strip()
    lib=os.getenv('OBJC_LIB') or sp.check_output(['gcc','-print-file-name=libobjc.so'],text=True).strip()
    path=root/'layer.m'
    path.write_text(mock+prefix+body+suffix)
    exe=root/'check'
    sp.run([os.getenv('CC_OBJC','clang'),'--ld-path=/usr/bin/ld','-std=gnu11','-O1','-fobjc-runtime=gcc','-fconstant-string-class=NSString','-Werror','-Wno-shadow-ivar','-I'+str(root),'-I'+inc,str(path),'-o',str(exe),lib,'-Wl,-rpath,'+str(Path(lib).parent),'-lm'],check=True)
    sp.run([exe],check=True)
