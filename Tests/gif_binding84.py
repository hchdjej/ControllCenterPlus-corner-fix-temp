"""Execute v84's Objective-C mount, cover, reuse and teardown paths on GNU
libobjc with minimal layers. UIKit rendering, disk I/O and timing are excluded."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess as sp,os
s=Path('Runtime/ModuleGIFRuntime.m').read_text()
subject=s[s.index('@interface CCPGIFCover'):s.index('static int radio(')]
# Legacy GNU runtime needs explicit instance variables and synthesis.
subject=subject.replace('@interface CCPGIFCover : CALayer','@interface CCPGIFCover : CALayer {CALayer *_prior;}').replace('@implementation CCPGIFCover','@implementation CCPGIFCover\n@synthesize prior=_prior;')
subject=subject.replace('@interface CCPGIFBinding : NSObject','''@interface CCPGIFBinding : NSObject {
    int _slot;
    CALayer *_clip,*_image;
    NSMapTable<CALayer *,CCPGIFCover *> *_covers;
}''').replace('@implementation CCPGIFBinding','''@implementation CCPGIFBinding
@synthesize slot=_slot,clip=_clip,image=_image,covers=_covers;''').replace('nonatomic,strong','nonatomic,assign').replace('nonatomic,weak','nonatomic,assign').replace('__bridge id','id')
mock=Path('Tests/Tint35/mocks.h').read_text().split('#define CLASS(')[0]
mock=mock.replace('double rad;', 'double rad,z;NSMutableArray *subs;id payload;BOOL clips;').replace('@property float opacity;', '''@property float opacity;
@property(assign) id contents;
@property double zPosition;
@property(assign) id contentsGravity;
@property BOOL masksToBounds;
-(NSMutableArray *)sublayers;
-(NSUInteger)count;
-(void)removeAllAnimations;''')
mock=mock.replace('@implementation CALayer','''@implementation CALayer
@synthesize zPosition=z,contents=payload;
@synthesize masksToBounds=clips;
@dynamic contentsGravity;
-(void)setContentsGravity:(id)x{}
-(NSMutableArray*)sublayers{return subs;}
-(NSUInteger)count{return children;}
-(void)removeAllAnimations{held=nil;}''')
mock=mock.replace('child.superlayer=self;leaf=child;children++;','if(!subs)subs=[NSMutableArray array];[subs addObject:child];child.superlayer=self;leaf=child;children++;').replace('parent->children--;','[parent->subs removeObject:self];parent->children--;').replace('-(void)removeAllObjects;', '-(void)removeAllObjects;').replace('@interface CALayer:NSObject','@interface NSMutableArray(Remove)\n-(void)removeObject:(id)x;\n@end\n@interface CALayer:NSObject')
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
static UIView *makeHost(void){
 UIView *v=[UIView new];v.layer.bounds=CGRectMake(0,0,78,78);v.layer.cornerRadius=16;return v;
}
int main(void){
 CGRect r=CGRectMake(18,18,42,42);
 ready=511;
 for(int i=0;i<9;i++){frames[i]=[Asset new];scales[i]=100;}
 // New on GNU libobjc in these mocks does not call init by default.
 UIView *v=makeHost();CALayer *old=[CALayer layer];old.opacity=.6;[v.layer addSublayer:old];
 CALayer *prior=[CALayer layer];old.mask=prior;
 mount(v,2,r,YES,NO);
 assert(old.mask && old.mask!=prior && installs==1 && v.layer.count==2);
 int base=transactions;
 for(int i=0;i<100000;i++)mount(v,2,r,YES,NO);
 assert(transactions==base && installs==1);
 old.opacity=.75;mount(v,2,r,YES,YES);assert(old.opacity==.75 && old.mask!=prior);
 CALayer *fresh=[CALayer layer];fresh.opacity=.9;[old removeFromSuperlayer];[v.layer addSublayer:fresh];
 
 mount(v,2,r,YES,NO);
 assert(old.mask==prior && old.opacity==.75 && fresh.mask && installs==1);
 offsetX[2]=5;mount(v,2,r,YES,NO);
 CCPGIFBinding *b=v.owner;
 assert(b.image.frame.x==23 && installs==1 && !b.clip.masksToBounds);
 scales[2]=400;mount(v,2,r,YES,NO);assert(b.clip.masksToBounds && installs==1);
 scales[2]=100;mount(v,2,r,YES,NO);assert(!b.clip.masksToBounds && installs==1);
 [b.clip removeFromSuperlayer];mount(v,2,r,YES,NO);
 assert(b.clip.superlayer==v.layer && installs==2);
 UIView *other=makeHost();CALayer *swap=[CALayer layer];
 swap.mask=prior;[v.layer addSublayer:swap];mount(v,2,r,YES,NO);
 assert(swap.mask && swap.mask!=prior);
 [swap removeFromSuperlayer];[other.layer addSublayer:swap];mount(other,2,r,YES,NO);
 mount(v,2,r,YES,NO);CCPGIFClear(other);assert(swap.mask==prior);
 CALayer *another=[CALayer layer];[v.layer addSublayer:another];mount(v,2,r,YES,NO);
 assert(another.mask && fresh.mask);
 another.mask=prior;
 [another removeFromSuperlayer];
 v.window=nil;mount(v,2,r,YES,NO);
 assert(another.mask==prior && !fresh.mask && fabs(fresh.opacity-.9)<.001 && !v.owner && v.layer.count==1 && !hosts);
 UIView *root=makeHost(),*slots[9];
 for(int i=0;i<9;i++){
  slots[i]=makeHost();[root add:slots[i]];mount(slots[i],i,r,NO,NO);
 }
 assert(hosts.count==9);
 int initial=installs;int before=transactions;
 for(int tick=0;tick<60000;tick++)for(int i=0;i<9;i++)mount(slots[i],i,r,NO,NO);
 assert(installs==initial && transactions==before);
 CCPGIFClearUnder(slots[3]);assert(hosts.count==8 && !slots[3].owner);
 CCPGIFClearUnder(root);assert(!hosts && !depth);
 for (int i=0;i<9;i++)assert(!slots[i].owner && !slots[i].layer.count);
 ready=0;
 for (int i=0;i<9;i++) mount(slots[i],i,r,NO,NO);
 assert(!hosts && !depth && installs==initial);
 puts("PASS actual mount and teardown with mock layers: 640000 stable calls, zero additional transactions or GIF installs, replacement, detach, offset and nine-slot cleanup.");
}
'''
subject=subject.replace('[CCPGIFCover layer]','(CCPGIFCover *)[CCPGIFCover layer]').replace('- (void)dealloc { [self coverHost:nil]; }','').replace('[CCPGIFBinding new]','[[CCPGIFBinding new] init]')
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

