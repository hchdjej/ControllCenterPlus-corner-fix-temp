// Exercise the shipped apply/restore/attach functions with a fake layer.
#include <objc/runtime.h>
#include <assert.h>
#include <stdio.h>
#include "../Common/ModuleBackground93.h"
__attribute__((objc_root_class))
@interface MockPlate {
    Class isa;
    @public MockPlate *record,*color,*bg,*stored,*contents,*sub;
    float alpha,number; unsigned count;
}
+(id)new;
+(id)colorWithCGColor:(id)c;
+(id)weakObjectsHashTable;
-(void)addObject:(id)v;
-(MockPlate *)CGColor;
@property(nonatomic,assign) MockPlate *backgroundColor,*color,*contents,*sublayers;
@property(nonatomic,assign) MockPlate *opacity;
@property(nonatomic) unsigned count;
@property(nonatomic) float floatValue;
@end
@implementation MockPlate
+(id)new{return class_createInstance(self,0);}
+(id)colorWithCGColor:(id)c{return c;}
+(id)weakObjectsHashTable{return [self new];}
-(void)addObject:(id)v{}
-(MockPlate *)CGColor{return self;}
@synthesize backgroundColor=bg,color,opacity=stored,sublayers=sub,contents,count,floatValue=number;
@end
@interface FakeLayer:MockPlate
@property(nonatomic) float value;
@end
@implementation FakeLayer
-(float)value{return alpha;}
-(void)setValue:(float)a{alpha=a;}
@end
typedef FakeLayer CALayer;
typedef MockPlate *CGColorRef;
#define CCPStockPlate93 MockPlate
#define UIColor MockPlate
#define NSHashTable MockPlate
#define objc_getAssociatedObject(l,k) ((l)->record)
#define objc_setAssociatedObject(l,k,v,o) ((l)->record=(v))
static MockPlate *edited,*blackColor,*activeColor;
static BOOL dark(CGColorRef c){return c==blackColor;}
static float CGColorGetAlpha(CGColorRef c){return c?1:0;}
static MockPlate *box(float x){MockPlate *v=[MockPlate new];v.floatValue=x;return v;}
#include "plates93.inc"
int main(void) {
    blackColor=[MockPlate new];activeColor=[MockPlate new];
    for(int i=0;i<4096;i++) {
        FakeLayer *v=[FakeLayer new];
        v.sublayers=[MockPlate new];
        float opacity=(i%100+1)*.01f;
        v.value=opacity;
        BOOL isDark=i&1, dedicated=i&2, children=i&4, art=i&8;
        v.sublayers.count=children?1:0;
        v.contents=art?activeColor:nil;
        v.backgroundColor=isDark?blackColor:activeColor;
        for(int j=0;j<3;j++)clearPlate(v,dedicated);
        assert(v.backgroundColor==(isDark?nil:activeColor));
        assert(v.value==((isDark && dedicated && !children && !art)?0:opacity));
        if(i&16) {
            CCPPrepareVideoHost93(v);
            v.sublayers.count=1;
            assert(v.value==opacity);
        }
        if(i&32) v.backgroundColor=activeColor;
        if(i&64) v.value=.23f;
        restore(v,v->record);
        assert(!v->record && v.value==((i&64)?.23f:opacity));
        assert(v.backgroundColor==((i&32)||!isDark?activeColor:blackColor));
        assert(v.contents==(art?activeColor:nil));
    }
    puts("PASS 4096 production plate apply/restore cases including new video hosts, layer reuse, foreground content and external colour/opacity changes.");
}
