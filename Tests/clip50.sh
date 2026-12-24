#!/usr/bin/env bash
# Real fast path, attach/teardown and opacity code. Mock layer hierarchy
# and the effect painter so this test does not need Core Animation on Linux.
set -euo pipefail
cd "$(dirname "$0")"/..
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
ln -s "$PWD" "$tmp/src"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
python3 - "$tmp" <<'PY'
import sys
from pathlib import Path
t=Path('Runtime/Glow.m').read_text()
body=t[t.index('void CCGSetPresentation('):]
begin=body.index('    if (style!=CCGWhite)')
end=body.index('    objc_setAssociatedObject(view,&glowKey,item,',begin)
body=body[:begin]+"    mockPaint(surface,path,style,scale,start,key);\n"+body[end:]
Path(sys.argv[1],'clip.inc').write_text(body.replace('b.origin.','b.').replace('previous.origin.','previous.'))
PY
cat > "$tmp/main.m" <<'OBJC'
#import "src/Tests/Tint35/mocks.h"
#import "src/Common/GlowGeometry.h"
#import "src/Common/GlowCell56.h"
typedef double CFTimeInterval;
#define kCACornerCurveCircular nil
#define OBJC_ASSOCIATION_RETAIN_NONATOMIC 0
#define CACurrentMediaTime() 301.5
#define MAX(a,b) ((a)>(b)?(a):(b))
static int layers,keys,builds,depth;
static BOOL CGRectContainsRect(CGRect a,CGRect b){
    return a.x<=b.x && a.y<=b.y && a.x+a.size.width>=b.x+b.size.width && a.y+a.size.height>=b.y+b.size.height;
}
static CGRect CGRectInset(CGRect b,double dx,double dy){
    return CGRectMake(b.x+dx,b.y+dy,b.size.width-2*dx,b.size.height-2*dy);
}
@interface NSNumber (Values)
+(id)numberWithDouble:(double)v;
@end
@implementation NSNumber (Values)
+(id)numberWithDouble:(double)v{return [self numberWithFloat:v];}
@end
@interface NSString (Format)
+(id)stringWithFormat:(NSString*)format,...;
@end
@implementation NSString (Format)
+(id)stringWithFormat:(NSString*)format,...{keys++;return format;}
@end
@interface NSThread:NSObject
+(BOOL)isMainThread;
@end
@implementation NSThread
+(BOOL)isMainThread{return YES;}
@end
@interface CATransaction:NSObject
+(void)begin;+(void)commit;+(void)setDisableActions:(BOOL)value;
@end
@implementation CATransaction
+(void)begin{depth++;}
+(void)commit{assert(depth>0);depth--;}
+(void)setDisableActions:(BOOL)value{assert(depth && value);}
@end
@interface UIView (Screen)
-(UIView*)screen;
-(CGFloat)scale;
@end
@implementation UIView (Screen)
-(UIView*)screen{return self;}
-(CGFloat)scale{return 3;}
@end
@interface FakeLayer:CALayer {BOOL h,maskBounds;double contentScale,z,density,clockRate,offset;}
+(FakeLayer *)layer;
-(FakeLayer *)presentationLayer;
@property BOOL hidden,masksToBounds;
@property double contentsScale,zPosition,rasterizationScale,speed,timeOffset;
-(double)convertTime:(double)t fromLayer:(id)other;
@end
@implementation FakeLayer
-(FakeLayer *)presentationLayer{return nil;}
@synthesize hidden=h,masksToBounds=maskBounds,contentsScale=contentScale,zPosition=z,rasterizationScale=density,speed=clockRate,timeOffset=offset;
+(FakeLayer*)layer{layers++;return [self new];}
-(double)convertTime:(double)t fromLayer:(id)other{return t;}
-(void)addAnimation:(CABasicAnimation*)a forKey:(id)key{held=a;}
@end
#define CALayer FakeLayer
@interface CCPInnerGlow:NSObject {FakeLayer *clip,*gradient;BOOL fading,single,stopped;CCGShapeID g;}
@property(assign) FakeLayer *crop,*wheel;
@property BOOL hasFade,compact,paused;
@property CCGShapeID geometry;
@end
@implementation CCPInnerGlow
@synthesize crop=clip,wheel=gradient,hasFade=fading,compact=single,geometry=g,paused=stopped;
@end
static char glowKey;
static CCPInnerGlow *installed;
static FakeLayer *painted;
static id objc_getAssociatedObject(id v,void *key){assert(key==&glowKey);return installed;}
static void objc_setAssociatedObject(id v,void *key,id o,int flags){assert(key==&glowKey);installed=o;}
static void CCGResolveContour(CCGTrack *p,CCGArc *a){}
static void mockPaint(FakeLayer *surface,CCGTrack shape,int style,double scale,double start,id key){
    assert(depth && shape.samples && scale==3 && isfinite(start) && key);
    assert(surface.masksToBounds && surface.superlayer && surface.cornerRadius==shape.radius);
    builds++;painted=surface;
}
#include "clip.inc"
static void apply(UIView *view,double target,double duration) {
    [CATransaction begin];[CATransaction setDisableActions:YES];
    CCGSetPresentation(view,target,duration);
    [CATransaction commit];
}
int main(void) {
    UIView *v=[UIView new];
    v.layer.bounds=CGRectMake(0,0,82,82);
    CGRect rect=CGRectMake(1,1,80,80);
    int idle=0;
    for(int style=0;style<7;style++) for(int level=1;level<=5;level++) {
        int n=layers;
        BOOL first=CCGAttach(v,rect,rect.size,0,19,level,.25,YES,style);
        assert(first && painted==installed.crop && layers==n+1);
        assert(painted.hidden && !painted.opacity && v.layer->children==1);
        apply(v,1,.14);
        assert(installed.hasFade && !painted.hidden);
        apply(v,.5,0);
        assert(!installed.hasFade && painted.opacity==.5);
        CCGSetThermal(v,YES,45.);
        assert(painted.speed==0 && installed.paused && painted.timeOffset==45.);
        CCGSetThermal(v,YES,78.);
        assert(painted.timeOffset==45.);
        apply(v,0,.08);assert(painted.hidden && !painted.opacity && !installed.hasFade);
        apply(v,1,.08);assert(!painted.hidden && painted.opacity==1 && !installed.hasFade);
        CCGSetThermal(v,NO,88.);
        assert(painted.speed==1 && !installed.paused && !painted.timeOffset);
        apply(v,.5,0);
        int last=keys,previous=builds;
        if (style==CCGAudi || style==CCGAurora) {
            FakeLayer *gradient=[FakeLayer new];gradient.bounds=CGRectMake(0,0,115.2,115.2);
            installed.wheel=gradient;
            for(int change=0;change<100;change++) {
                CCGCaptureChanged(v,change%2);
                assert(gradient.rasterizationScale==(change%2?1.25:1.5));
                assert(installed.crop==painted && !painted.hidden && painted.opacity==.5);
            }
        } else CCGCaptureChanged(v,YES);
        FakeLayer *initial=painted;
        for(int j=0;j<500;j++){
            CGRect next=rect;next.x=(j%5)*.25;
            assert(!CCGAttach(v,next,next.size,0,19,level,.25,YES,style));
            assert(initial.frame.x==next.x && initial.opacity==.5 && installed.crop==initial && !depth);
            CGRect noise=next;noise.size.height+=(j%2?1.:-1.)*.0001;
            assert(!CCGAttach(v,noise,noise.size,0,19.0001,level,.25,YES,style));
            assert(painted==initial && installed.crop==initial && !depth);
            idle++;
        }
        assert(keys==last && builds==previous && layers==n+1);
        assert(!CCGAttach(v,rect,rect.size,0,19,level,.25,YES,style));
        assert(!painted.hidden && painted.opacity==.5);
        apply(v,0,0);
        assert(painted.hidden && !painted.opacity);
        apply(v,1,0);assert(painted.opacity==1 && !painted.hidden);
        assert(CCGAttach(v,rect,rect.size,0,17,level,.25,YES,style));
        assert(initial!=painted && !initial.superlayer && v.layer->children==1 && layers==n+2);
        CGRect outside=rect;outside.x=5;
        assert(!CCGAttach(v,outside,rect.size,0,19,level,.25,YES,style));
        assert(!installed && !v.layer->children && !depth);
    }
    for(int st=0;st<7;st++)for(int lv=1;lv<=5;lv++) {
        for(int i=0;i<64;i++) {
            int u=48+(i%17)*5;
            int h=i%2?u:2*u+12;
            CGRect bounds=CGRectMake(0,0,u,h);
            v.layer.bounds=bounds;
            BOOL one=CCGSingleCell(u,h,u,u);
            int before=layers;
            FakeLayer *prior=painted;
            assert(CCGAttach(v,bounds,bounds.size,0,38,lv,.11,YES,st));
            assert(painted!=prior && !prior.superlayer && v.layer->children==1 && layers==before+1);
            assert(painted.cornerRadius==MIN(u*.5,38) && CGRectEqualToRect(painted.frame,bounds));
            assert(one==(i%2==1) && painted.hidden && !painted.opacity);
            apply(v,.25,0);
            assert(painted.opacity==.25 && !painted.hidden);
        }
        CCGRemove(v);assert(!installed && !v.layer->children);
    }
    puts("PASS 35 thermal pause, repeat, immediate hide/restore and resume checks");
    puts("PASS 17500 extra subpixel updates and 1000 in-place wheel budget checks");
    puts("PASS 2240 actual size changes, one clip each, live single/large switching, clamped radii");
    v.layer.bounds=CGRectMake(0,0,172,88);
    for(int row=0;row<3;row++){
        int n=layers;
        assert(CCGAttach(v,v.bounds,(CGSize){172,264},row*88,19,3,.34,YES,6));
        assert(installed.crop!=painted && painted.superlayer==installed.crop && layers==n+2);
        assert(painted.frame.y==-row*88 && painted.frame.size.height==264 && installed.crop.masksToBounds);
        CCGRemove(v);CCGRemove(v);
        assert(!installed && !v.layer->children && !depth);
    }
    printf("PASS %d unchanged/translation layouts, zero key formatting or rebuilding, 7 x 5 single clips, 3 group slices, full detach\n",idle);
}
OBJC
flags=()
if [[ "${1:-}" == --sanitize ]]; then
  flags+=(-fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer -no-pie)
  export ASAN_OPTIONS=detect_leaks=0
  # Use the host GCC runtimes when a standalone clang package lacks compiler-rt.
  if ! find "$("${CC_OBJC:-clang}" -print-resource-dir)" -name 'libclang_rt.asan*.a' -print -quit | grep -q '.'; then
    flags+=(-fno-sanitize-link-runtime -Wl,--no-as-needed -lasan -lubsan)
  fi
fi
"${CC_OBJC:-clang}" "${flags[@]}" --ld-path=/usr/bin/ld -std=gnu11 -O1 -fblocks -fobjc-runtime=gcc -fconstant-string-class=NSString -Werror -I"$tmp" -idirafter "$inc" "$tmp/main.m" -o "$tmp/check" "$lib" -L"$(dirname "$lib")" -lBlocksRuntime -Wl,-rpath,"$(dirname "$lib")" -lm
"$tmp/check"
