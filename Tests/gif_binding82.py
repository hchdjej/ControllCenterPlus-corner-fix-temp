"""Execute v82's Objective-C mount, conceal, reuse and teardown paths on GNU
libobjc with minimal layers. UIKit rendering, disk I/O and timing are excluded."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess as sp,os
s=Path('Runtime/ModuleGIFRuntime.m').read_text()
subject=s[s.index('@interface CCPGIFBinding'):s.index('static int radio(')]
# Legacy GNU runtime needs explicit instance variables and synthesis.
subject=subject.replace('@interface CCPGIFBinding : NSObject','''@interface CCPGIFBinding : NSObject {
    int _slot;
    CALayer *_single,*_clip,*_image;
    NSUInteger _originalCount,_childCount;
    NSMapTable<CALayer *,NSNumber *> *_hidden;
}''').replace('@implementation CCPGIFBinding','''@implementation CCPGIFBinding
@synthesize slot=_slot,single=_single,clip=_clip,image=_image,originalCount=_originalCount,childCount=_childCount,hidden=_hidden;''').replace('nonatomic,strong','nonatomic,assign').replace('nonatomic,weak','nonatomic,assign').replace('__bridge id','id')
mock=Path('Tests/Tint35/mocks.h').read_text().split('#define CLASS(')[0]
mock=mock.replace('double rad;', 'double rad,z;id payload;BOOL clips;').replace('@property float opacity;', '''@property float opacity;
@property(assign) id contents;
@property double zPosition;
@property(assign) id contentsGravity;
@property BOOL masksToBounds;
-(CALayer *)sublayers;
-(NSUInteger)count;
-(void)removeAllAnimations;''')
mock=mock.replace('@implementation CALayer','''@implementation CALayer
@synthesize zPosition=z,contents=payload;
@synthesize masksToBounds=clips;
@dynamic contentsGravity;
-(void)setContentsGravity:(id)x{}
-(CALayer*)sublayers{return self;}
-(NSUInteger)count{return children;}
-(void)removeAllAnimations{held=nil;}''')
stubs=r'''
#include "src/Common/ModuleGIFPlayback.h"
#define kCAGravityResizeAspect nil
#define OBJC_ASSOCIATION_RETAIN_NONATOMIC 0
#define objc_getAssociatedObject(v,k) ((v).owner)
#define objc_setAssociatedObject(v,k,item,mode) ((v).owner=(item))
@interface NSObject(New)
-(id)init;
@end
@implementation NSObject(New)
-(id)init{return self;}
@end
@interface NSNumber(Value)
-(float)floatValue;
@end
@implementation NSNumber(Value)
-(float)floatValue{return f;}
@end
@interface NSMutableArray(Array)
-(BOOL)containsObject:(id)obj;
-(id)firstObject;
-(NSMutableArray *)allObjects;
-(void)removeObject:(id)obj;
+(id)weakObjectsHashTable;
@end
@implementation NSMutableArray(Array)
-(BOOL)containsObject:(id)obj{ for(int i=0;i<size;i++)if(items[i]==obj)return YES;return NO;}
-(id)firstObject{return size?items[0]:nil;}
-(NSMutableArray*)allObjects{
    NSMutableArray *a=[NSMutableArray array];
    for(int i=0;i<size;i++)[a addObject:items[i]];return a;
}
-(void)removeObject:(id)obj{for(int i=0;i<size;i++)if(items[i]==obj){items[i]=items[--size];return;}}
+(id)weakObjectsHashTable{return [self new];}
@end
#define NSHashTable NSMutableArray
@interface NSMapTable<K,V>:NSObject {id keys[16],values[16];int n;}
+(id)weakToStrongObjectsMapTable;
-(NSMutableArray *)keyEnumerator;-(NSUInteger)count;
-(void)removeObjectForKey:(K)k;-(V)objectForKey:(K)k;-(void)setObject:(V)v forKey:(K)k;
@end
@implementation NSMapTable
+(id)weakToStrongObjectsMapTable{return [self new];}
-(NSMutableArray*)keyEnumerator{NSMutableArray *a=[NSMutableArray array];for(int i=0;i<n;i++)[a addObject:keys[i]];return a;}
-(NSUInteger)count{return n;}
-(void)removeObjectForKey:(id)k{for(int i=0;i<n;i++)if(keys[i]==k){keys[i]=keys[--n];values[i]=values[n];return;}}
-(id)objectForKey:(id)k{for(int i=0;i<n;i++)if(keys[i]==k)return values[i];return nil;}
-(void)setObject:(id)v forKey:(id)k{[self removeObjectForKey:k];assert(n<16);keys[n]=k;values[n++]=v;}
@end
static int transactions,depth,installs,discoveries;
@interface CATransaction:NSObject
+(void)begin;+(void)commit;+(void)setDisableActions:(BOOL)b;
@end
@implementation CATransaction
+(void)begin{transactions++;depth++;}
+(void)commit{assert(depth>0);depth--;}
+(void)setDisableActions:(BOOL)b{assert(b);}
@end
@interface Asset:NSObject
-(Asset *)poster;-(id)CGImage;-(id)layerImage;
-(void)display:(CALayer *)layer profile:(CCGIFProfile)p epoch:(double)start;
@end
@implementation Asset
-(id)layerImage{return self;}
-(Asset *)poster{return self;}
-(id)CGImage{return self;}
-(void)display:(CALayer *)layer profile:(CCGIFProfile)p epoch:(double)start{installs++;layer.contents=self;}
@end
static NSMutableArray *hosts;
static Asset *frames[9];
static CGFloat scales[9],offsetX[9],offsetY[9],epoch;
static CCGIFProfile profile=CCGIFNormal;
static unsigned ready;
#define CGRectGetMinX(r) ((r).x)
#define CGRectGetMinY(r) ((r).y)
static CGRect CCGIFRect(CGSize s,CGRect a,double scale,double x,double y){
 CCGIFBox t=CCGIFPlace(s.width,s.height,a.x+a.size.width/2,a.y+a.size.height/2,MIN(a.size.width,a.size.height),scale,x,y);
 return CGRectMake(t.x,t.y,t.side,t.side);
}
'''
tests=r'''
static NSMutableArray *discovered;
static NSArray *discoverGlyphs(UIView *v,GlyphSource s,CGRect r){discoveries++;return discovered;}
static UIView *makeHost(void){
 UIView *v=[UIView new];v.layer.bounds=CGRectMake(0,0,78,78);v.layer.cornerRadius=16;return v;
}
int main(void){
 CGRect r=CGRectMake(18,18,42,42);
 ready=511;
 for(int i=0;i<9;i++){frames[i]=[Asset new];scales[i]=100;}
 // New on GNU libobjc in these mocks does not call init by default.
 UIView *v=makeHost();CALayer *old=[CALayer layer];old.opacity=.6;[v.layer addSublayer:old];
 discovered=[NSMutableArray array];[discovered addObject:old];
 mount(v,2,r,nil,GIFRadio,NO);
 assert(old.opacity==0 && installs==1 && discoveries==1 && v.layer.count==2);
 int base=transactions;
 for(int i=0;i<100000;i++)mount(v,2,r,nil,GIFRadio,NO);
 assert(transactions==base && discoveries==1 && installs==1);
 old.opacity=.75;mount(v,2,r,nil,GIFRadio,YES);assert(old.opacity==0);
 CALayer *fresh=[CALayer layer];fresh.opacity=.9;[old removeFromSuperlayer];[v.layer addSublayer:fresh];
 [discovered removeAllObjects];[discovered addObject:fresh];
 mount(v,2,r,nil,GIFRadio,NO);
 assert(old.opacity==.75 && fresh.opacity==0 && installs==1 && discoveries==3);
 offsetX[2]=5;mount(v,2,r,nil,GIFRadio,NO);
 CCPGIFBinding *b=v.owner;
 assert(b.image.frame.x==23 && installs==1 && !b.clip.masksToBounds);
 scales[2]=400;mount(v,2,r,nil,GIFRadio,NO);assert(b.clip.masksToBounds && installs==1);
 scales[2]=100;mount(v,2,r,nil,GIFRadio,NO);assert(!b.clip.masksToBounds && installs==1);
 [b.clip removeFromSuperlayer];mount(v,2,r,nil,GIFRadio,NO);
 assert(b.clip.superlayer==v.layer && installs==2);
 v.window=nil;mount(v,2,r,nil,GIFRadio,NO);
 assert(fabs(fresh.opacity-.9)<.001 && !v.owner && v.layer.count==1 && !hosts);
 UIView *root=makeHost(),*slots[9];
 for(int i=0;i<9;i++){
  slots[i]=makeHost();[root add:slots[i]];mount(slots[i],i,r,nil,GIFExplicit,NO);
 }
 assert(hosts.count==9);
 int initial=installs;int before=transactions;
 for(int tick=0;tick<60000;tick++)for(int i=0;i<9;i++)mount(slots[i],i,r,nil,GIFExplicit,NO);
 assert(installs==initial && transactions==before);
 CCPGIFClearUnder(slots[3]);assert(hosts.count==8 && !slots[3].owner);
 CCPGIFClearUnder(root);assert(!hosts && !depth);
 for (int i=0;i<9;i++)assert(!slots[i].owner && !slots[i].layer.count);
 ready=0;
 for (int i=0;i<9;i++) mount(slots[i],i,r,nil,GIFExplicit,NO);
 assert(!hosts && !depth && installs==initial);
 puts("PASS actual mount and teardown with mock layers: 640000 stable calls, zero additional transactions or GIF installs, replacement, detach, offset and nine-slot cleanup.");
}
'''
subject=subject.replace('[CCPGIFBinding new]','[[CCPGIFBinding new] init]')
with TemporaryDirectory() as tmp:
    root=Path(tmp)
    (root/'src').symlink_to(Path.cwd())
    path=root/'binding.m'
    path.write_text(mock+stubs+subject+tests)
    exe=root/'binding'
    inc=os.getenv('OBJC_INCLUDE') or sp.check_output(['gcc','-print-file-name=include'],text=True).strip()
    lib=os.getenv('OBJC_LIB') or sp.check_output(['gcc','-print-file-name=libobjc.so'],text=True).strip()
    sp.run([os.getenv('CC_OBJC','clang'),'--ld-path=/usr/bin/ld','-std=gnu11','-O1','-fobjc-runtime=gcc','-fconstant-string-class=NSString','-Werror','-Wno-shadow-ivar','-I'+str(root),'-I'+inc,str(path),'-o',str(exe),lib,'-Wl,-rpath,'+str(Path(lib).parent),'-lm'],check=True)
    sp.run([exe],check=True)

# Optionally run the exact v81 mount routine under the same mock ABI.
# Count CATransaction begin calls, not elapsed time or on-device CPU.
import sys
if len(sys.argv)>1:
    v81=(Path(sys.argv[1])/'Runtime/ModuleGIFRuntime.m').read_text()
    start=v81.index('@interface CCPGIFBinding')
    legacy=v81[start:v81.index('static BOOL animate(void)')]+'''static BOOL animate(void){return YES;}\n'''+v81[v81.index('static void mount('):v81.index('static int radio(')]
    legacy=subject[:subject.index('- (void)conceal:')]+legacy[legacy.index('- (void)conceal:'):]
    legacy=legacy.replace('@implementation CCPGIFBinding','''@implementation CCPGIFBinding
@synthesize slot=_slot,single=_single,clip=_clip,image=_image,originalCount=_originalCount,childCount=_childCount,hidden=_hidden;''').replace('__bridge id','id').replace('[CCPGIFBinding new]','[[CCPGIFBinding new] init]')
    adapters=r'''
@interface CALayer(Keys)
-(NSMutableArray *)animationKeys;
@end
static NSMutableArray *one;
@implementation CALayer(Keys)
-(NSMutableArray *)animationKeys{return one;}
@end
@interface Asset(Legacy)
-(void)display:(CALayer*)layer animate:(BOOL)playing;
@end
@implementation Asset(Legacy)
-(void)display:(CALayer*)layer animate:(BOOL)playing{
 [self display:layer profile:profile epoch:epoch];
}
@end
'''
    exercise=r'''
int main(void) {
    one=[NSMutableArray array];[one addObject:[NSObject new]];
    CGRect r=CGRectMake(18,18,42,42);
    ready=511;
    for(int i=0;i<9;i++){frames[i]=[Asset new];scales[i]=100;}
    UIView *v=makeHost();CALayer *old=[CALayer layer];old.opacity=.6;[v.layer addSublayer:old];
    NSMutableArray *symbols=[NSMutableArray array];[symbols addObject:old];
    mount(v,2,r,symbols,YES);assert(old.opacity==0 && installs==1);
    int before=transactions;
    for(int i=0;i<100000;i++)mount(v,2,r,symbols,YES);
    assert(transactions-before==100000 && installs==1);
    CCPGIFClear(v);
    UIView *slots[9];
    for(int i=0;i<9;i++){
        slots[i]=makeHost();mount(slots[i],i,r,nil,NO);
    }
    int start=transactions;
    for(int tick=0;tick<60000;tick++)for(int i=0;i<9;i++)mount(slots[i],i,r,nil,NO);
    assert(transactions-start==540000 && installs==10 && !depth);
    puts("PASS v81 baseline: 640000 stable calls, 640000 extra transaction scopes, zero extra GIF installs. Same mock layers, no iOS CPU measurement.");
}
'''
    make=tests[tests.index('static UIView *makeHost('):tests.index('int main(void)')]
    with TemporaryDirectory() as tmp:
        root=Path(tmp)
        (root/'src').symlink_to(Path.cwd())
        path=root/'baseline.m'
        path.write_text(mock.replace('items[256]','items[16]').replace('size<256','size<16')+stubs+adapters+legacy+make+exercise)
        exe=root/'baseline'
        sp.run([os.getenv('CC_OBJC','clang'),'--ld-path=/usr/bin/ld','-std=gnu11','-O1','-fobjc-runtime=gcc','-fconstant-string-class=NSString','-Werror','-Wno-shadow-ivar','-I'+str(root),'-I'+inc,str(path),'-o',str(exe),lib,'-Wl,-rpath,'+str(Path(lib).parent),'-lm'],check=True)
        sp.run([exe],check=True)
