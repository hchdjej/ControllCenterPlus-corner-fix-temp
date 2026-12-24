"""Execute v91's Objective-C mount, conceal, reuse and teardown paths on GNU
libobjc with minimal layers. UIKit rendering, disk I/O and timing are excluded."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess as sp,os
s=Path('Runtime/ModuleGIFRuntime.m').read_text()
subject=s[s.index('@interface CCPGIFBinding'):s.index('static int radio(')]
# Legacy GNU runtime needs explicit instance variables and synthesis.
subject=subject.replace('@interface CCPGIFBinding : NSObject','''@interface CCPGIFBinding : NSObject {
    int _slot;
    CALayer *_single,*_clip,*_image,*_badge;
    NSUInteger _originalCount,_childCount;
    NSMapTable<CALayer *,NSNumber *> *_hidden;
    NSMapTable<CALayer *,CALayer *> *_shields;
}''').replace('@implementation CCPGIFBinding','''@implementation CCPGIFBinding
@synthesize slot=_slot,single=_single,clip=_clip,image=_image,badge=_badge,originalCount=_originalCount,childCount=_childCount,hidden=_hidden,shields=_shields;''').replace('nonatomic,strong','nonatomic,assign').replace('nonatomic,weak','nonatomic,assign').replace('__bridge id','id')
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
#include "src/Common/ConnectionGrid.h"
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
static Asset *frames[64];
static CGFloat scales[64],offsetX[64],offsetY[64],epoch;
static CCGIFProfile profile=CCGIFNormal;
static CCGIFMask ready,badgeReady;
typedef struct {double scale,x,y;} CCPBadgeLayout;
static CCPBadgeLayout badgeLayout[64];
static Asset *badgeFrames[64];
#define CGRectGetMinX(r) ((r).x)
#define CGRectGetMinY(r) ((r).y)
static CGRect CCGIFRect(CGSize s,CGRect a,double scale,double x,double y){
 CCGIFBox t=CCGIFPlace(s.width,s.height,a.x+a.size.width/2,a.y+a.size.height/2,MIN(a.size.width,a.size.height),scale,x,y);
 return CGRectMake(t.x,t.y,t.side,t.side);
}
'''
mock=mock.replace('+(CALayer*)layer','+(instancetype)layer').replace('BOOL clips;','BOOL clips;id layerOwner;NSMutableArray *testTree;').replace('@property(assign) id contents;', '@property(assign) id contents,delegate;\n@property(assign) NSMutableArray *children87;').replace('zPosition=z,contents=payload;', 'zPosition=z,contents=payload,delegate=layerOwner,children87=testTree;')
mock=mock.replace('-(CGRect)convertRect:(CGRect)r toLayer:(CALayer*)l{return r;}', '''-(CGRect)convertRect:(CGRect)r toLayer:(CALayer*)l{
 for(CALayer *u=self;u;u=u.superlayer){r.x+=u.frame.x-u.bounds.x;r.y+=u.frame.y-u.bounds.y;}
 for(CALayer *u=l;u;u=u.superlayer){r.x-=u.frame.x-u.bounds.x;r.y-=u.frame.y-u.bounds.y;}
 return r;
}''')
stubs+=Path('Tests/left87_mock.h').read_text()
left=Path('Runtime/LeftGlyph.m').read_text()
left=left[left.index('static CCGIFArea area('):].replace('@interface CCPLeftCutout : CAShapeLayer','@interface CCPLeftCutout : CAShapeLayer {CGRect _cut,_secondCut;}').replace('@implementation CCPLeftCutout','@implementation CCPLeftCutout\n@synthesize cut=_cut,secondCut=_secondCut;')
left=left.replace('for (CALayer *child in layer.sublayers)', 'for (CALayer *child in layer.children87)')
left=left.replace('l.sublayers.count','l.children87.count').replace('child.sublayers.count','child.children87.count')
stubs+=left+'\n#define CCPLeftGlyphs(h,b,k,c,a) CCPWideGlyphs(h,b,k,c,a,nil,NULL,NO)\n'
tests=r'''
static NSMutableArray *discovered;
static NSArray *discoverGlyphs(UIView *v,GlyphSource s,CGRect r){discoveries++;return discovered;}
static UIView *makeHost(void){
 UIView *v=[UIView new];v.layer.bounds=CGRectMake(0,0,78,78);v.layer.cornerRadius=16;return v;
}
int main(void){
 CGRect r=CGRectMake(18,18,42,42);
 ready=UINT64_MAX;
 for(int i=0;i<64;i++){frames[i]=[Asset new];scales[i]=100;}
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
 UIView *qr=makeHost();
 CALayer *video=[CALayer layer],*disc=[CALayer layer],*icon=[CALayer layer],*label=[CALayer layer];
 video.opacity=.5;disc.opacity=.625;icon.opacity=.875;label.opacity=1;
 [qr.layer addSublayer:video];[qr.layer addSublayer:disc];[qr.layer addSublayer:icon];[qr.layer addSublayer:label];
 [discovered removeAllObjects];[discovered addObject:icon];
 mount(qr,CCGIFQR,r,nil,GIFButton,NO);
 assert(video.opacity==.5 && disc.opacity==.625 && label.opacity==1 && icon.opacity==0);
 assert(((CCPGIFBinding *)qr.owner).slot==CCGIFQR);
 CCPGIFClear(qr);
 assert(video.opacity==.5 && disc.opacity==.625 && label.opacity==1 && icon.opacity==.875 && !hosts);
 for (int slot=CCPData;slot<=CCPDrop;slot+=CCPDrop-CCPData) {
    CALayer *normal=[CALayer layer],*selected=[CALayer layer];
    [disc addSublayer:selected]; [qr.layer addSublayer:normal];
    [discovered removeAllObjects];[discovered addObject:normal];[discovered addObject:selected];
    mount(qr,slot,r,nil,GIFRadio,YES);
    assert(normal.mask && selected.mask && !disc.mask && !video.mask && !label.mask);
    for (int i=0;i<500;i++) {
        selected.opacity=(i%2);normal.opacity=1-selected.opacity;
        mount(qr,slot,r,nil,GIFRadio,YES);
        assert(normal.mask && selected.mask && !disc.mask);
        assert(selected.opacity==i%2 && normal.opacity==1-i%2);
    }
    CALayer *other=[CALayer layer];selected.mask=other;
    CCPGIFClear(qr);
    assert(!normal.mask && selected.mask==other && !disc.mask && disc.opacity==.625);
    assert(!video.mask && video.opacity==.5 && label.opacity==1 && !hosts);
 }
 puts("PASS 1000 animated opacity changes under individual Cellular and AirDrop masks, system mask ownership and teardown.");
 UIView *root=makeHost(),*slots[64];
 for(int i=0;i<64;i++){
  slots[i]=makeHost();[root add:slots[i]];mount(slots[i],i,r,nil,GIFExplicit,NO);
 }
 assert(hosts.count==64);
 int initial=installs;int before=transactions;
 for(int tick=0;tick<60000;tick++)for(int i=0;i<64;i++)mount(slots[i],i,r,nil,GIFExplicit,NO);
 assert(installs==initial && transactions==before);
 CCPGIFClearUnder(slots[3]);assert(hosts.count==63 && !slots[3].owner);
 CCPGIFClearUnder(root);assert(!hosts && !depth);
 for (int i=0;i<64;i++)assert(!slots[i].owner && !slots[i].layer.count);
 ready=0;
 for (int i=0;i<64;i++) mount(slots[i],i,r,nil,GIFExplicit,NO);
 assert(!hosts && !depth && installs==initial);
 puts("PASS actual mount and teardown with mock layers: 3940000 stable calls, zero additional transactions or GIF installs, replacement, detach, offset and 64-slot cleanup.");
}
'''
tests=tests.replace('int main(void){',Path('Tests/left87_cases.h').read_text()+Path('Tests/right88_cases.h').read_text()+Path('Tests/package91_cases.h').read_text()+'\nint main(void){').replace(' ready=0;', ' testLeft87();testRight88();testPackage91();initial=installs;\n ready=0;')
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

