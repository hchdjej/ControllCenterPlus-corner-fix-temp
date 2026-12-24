#!/usr/bin/env bash
# Host test for the actual clip alpha setter, including model/presentation divergence.
set -eu
cd "$(dirname "$0")"/..
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
ln -s "$PWD" "$tmp/src"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
sed -n '/^void CCGSetPresentation(/,/^}/p' Runtime/Glow.m > "$tmp/fade.inc"
cat > "$tmp/test.m" <<'OBJC'
#import "src/Tests/Tint35/mocks.h"
@interface NSNumber (GateValues)
+ (id)numberWithDouble:(double)v;
- (float)floatValue;
@end
@implementation NSNumber (GateValues)
+ (id)numberWithDouble:(double)v {return [self numberWithFloat:(float)v];}
- (float)floatValue {return f;}
@end
static CALayer *seen;
static int added,removed;
@interface CALayer (Visibility)
@property BOOL hidden;
@end
@interface Clip:CALayer { BOOL invisible; }
@end
@implementation Clip
- (BOOL)hidden {return invisible;}
- (void)setHidden:(BOOL)value {invisible=value;}
- (CALayer *)presentationLayer {return seen;}
- (void)removeAnimationForKey:(id)key {
    assert(!strcmp([key UTF8String],"CCPVisibility"));removed++;held=nil;
}
- (void)addAnimation:(CABasicAnimation *)a forKey:(id)key {
    assert(!strcmp([key UTF8String],"CCPVisibility") && !held);added++;held=a;
}
@end
@interface CCPInnerGlow:NSObject { CALayer *clip; BOOL active,small,frozen; }
@property(assign) CALayer *crop;
@property BOOL hasFade,compact,paused;
@end
@implementation CCPInnerGlow
@synthesize crop=clip,hasFade=active,compact=small,paused=frozen;
@end
static char glowKey;
static CCPInnerGlow *item;
static id objc_getAssociatedObject(id v,void *key) {assert(key==&glowKey);return item;}
#include "fade.inc"
int main(void) {
    UIView *v=[UIView new];
    CCGSetPresentation(v,1,0);
    item=[CCPInnerGlow new];item.crop=[Clip layer];item.crop.opacity=0;
    item.crop.hidden=YES;
    CCGSetPresentation(v,1,.18);
    CABasicAnimation *a=[item.crop animationForKey:@"CCPVisibility"];
    assert(a.duration==.18 && ![a.fromValue floatValue] && [a.toValue floatValue]==1 && item.crop.opacity==1);
    CCGSetPresentation(v,1,.18);assert(added==1 && !removed);
    seen=[CALayer layer];seen.opacity=.36;
    // The current setter reserves zero for immediate dismissal. Exercise
    // the exact downward fade and its mid-flight reversal at nonzero alpha.
    CCGSetPresentation(v,.125,.14);
    a=[item.crop animationForKey:@"CCPVisibility"];
    assert(added==2 && removed==1 && a.duration==.14 && [a.fromValue floatValue]==seen.opacity && [a.toValue floatValue]==.125f);
    assert(!item.crop.hidden && item.crop.opacity==.125f && item.hasFade);
    seen.opacity=.17;CCGSetPresentation(v,1,.09);
    a=[item.crop animationForKey:@"CCPVisibility"];
    assert([a.fromValue floatValue]==seen.opacity && [a.toValue floatValue]==1);
    for(int i=0;i<=10000;i++) {
        double p=i/10000.;
        CCGSetPresentation(v,p,0);
        assert(item.crop.opacity==(float)p && !item.hasFade && item.crop.hidden==(i==0));
    }
    assert(![item.crop animationForKey:@"CCPVisibility"] && added==3 && removed==3);
    seen.opacity=.25;
    CCGSetPresentation(v,.125,.115);assert(item.hasFade);
    CCGSetPresentation(v,0,0);assert(!item.hasFade && item.crop.hidden);
    CCGSetPresentation(v,1,0);assert(!item.crop.hidden && item.crop.opacity==1);
    assert(added==4 && removed==4);
    // A positive duration may accompany the zero target. The layer must
    // hide immediately even when cancelling a fallback fade in progress.
    CCGSetPresentation(v,.125,.115);assert(item.hasFade);
    CCGSetPresentation(v,0,.14);
    assert(!item.hasFade && !item.crop.opacity && item.crop.hidden);
    assert(![item.crop animationForKey:@"CCPVisibility"] && added==5 && removed==5);
    CCGSetPresentation(v,1,0);
    CCGSetPresentation(v,0,.115);
    assert(!item.hasFade && !item.crop.opacity && item.crop.hidden);
    item.paused=YES;
    CCGSetPresentation(v,1,.18);
    assert(!item.hasFade && item.crop.opacity==1 && !item.crop.hidden);
    assert(![item.crop animationForKey:@"CCPVisibility"] && added==5 && removed==5);
    item.paused=NO;
    CCGSetPresentation(v,.125,.115);
    assert(item.hasFade && added==6);
    CCGSetPresentation(v,0,0);
    assert(!item.hasFade && item.crop.hidden && removed==6);
    puts("PASS native zero endpoint cancels fallback, reverses immediately without extra fading, same gate for all sizes");
    puts("PASS production opacity setter, mid-fade reversal from presentation value, 10001 direct changes, no extra animations");
}
OBJC
"${CC_OBJC:-clang}" --ld-path=/usr/bin/ld -std=gnu11 -O1 -fblocks -fobjc-runtime=gcc -fconstant-string-class=NSString -Werror -I"$tmp" -idirafter "$inc" "$tmp/test.m" -o "$tmp/check" "$lib" -L"$(dirname "$lib")" -lBlocksRuntime -Wl,-rpath,"$(dirname "$lib")" -lm
"$tmp/check"
