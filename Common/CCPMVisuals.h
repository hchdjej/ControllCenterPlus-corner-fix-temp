#pragma once
// Shared R6 artwork sampling, flow and colour helpers for the album, track and settings preview.
#import "CCPrefs.h"
#import "AnimationRate93.h"
#import "../MusicPlus/FMArtworkMath.h"
#import <QuartzCore/QuartzCore.h>
#define FMFlag(p,k,d) ((p)[@"ccbMusic" k] ? [(p)[@"ccbMusic" k] boolValue] : (d))
#define FMNumber(p,k,d,l,h) CCNumber((p)[@"ccbMusic" k],d,l,h)
#define FMColor(p,k,d) CCColor(CCStoredColor(p,@"ccbMusic" k,d),nil)
static inline UIColor *FMArtworkColor(UIImage *image, FMTintKind kind) {
    UIColor *fallback = kind == FMSpectrumTint ? CCColor(@"#BFCDBA",nil) : UIColor.whiteColor;
    if (!image.CGImage) return fallback;
    uint8_t pixels[24 * 24][4] = {0};
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef c = CGBitmapContextCreate(pixels, kind, kind, 8, kind * 4, cs,
                       kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(cs);
    if (!c) return fallback;
    CGContextSetInterpolationQuality(c, kind == FMTextTint ? kCGInterpolationLow : kCGInterpolationMedium);
    CGContextDrawImage(c, CGRectMake(0, 0, kind, kind), image.CGImage);
    CGContextRelease(c);
    FMWeightedRGB rgb = FMArtworkSum(pixels, kind);
    if (rgb.weight < (kind == FMTextTint ? .001 : .0001)) return fallback;
    UIColor *color = [UIColor colorWithRed:rgb.r / rgb.weight green:rgb.g / rgb.weight
                                      blue:rgb.b / rgb.weight alpha:1];
    CGFloat h, s, v;
    if (![color getHue:&h saturation:&s brightness:&v alpha:NULL]) return color;
    FMBoostTint(kind, &s, &v);
    return [UIColor colorWithHue:h saturation:s brightness:v alpha:1];
}

static inline CGFloat FMRandomUnit(void) {
    return arc4random_uniform(10000) / 10000.;
}

static inline void FMNoActions(void) {
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
}

static inline CAKeyframeAnimation *FMFlow(CAGradientLayer *layer, NSString *key, UIColor *first, UIColor *last, BOOL progress) {
    id a = (__bridge id)first.CGColor, b = (__bridge id)last.CGColor;
    [layer removeAnimationForKey:key];
    layer.startPoint = CGPointMake(0, .5);
    layer.endPoint = CGPointMake(1, .5);
    layer.colors = progress ? @[a,b,a,b] : @[a,b,a];
    layer.locations = progress ? @[@0, @.34, @.67, @1] : @[@0, @.18, @.52];
    CAKeyframeAnimation *flow = [CAKeyframeAnimation animationWithKeyPath:progress ? @"colors" : @"locations"];
    flow.values = progress ? @[layer.colors, @[b,a,b,a], layer.colors]
                           : @[layer.locations, @[@.48,@.82,@1], layer.locations];
    flow.duration = progress ? 3.6 : 4.8;
    flow.calculationMode = kCAAnimationLinear;
    flow.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
    flow.repeatCount = HUGE_VALF;
    flow.removedOnCompletion = NO;
    return flow;
}

static inline void FMSyncFlow(CAGradientLayer *layer, NSString *key, CAAnimation *flow, BOOL visible) {
    BOOL active = [layer animationForKey:key] != nil;
    if (flow && visible) {
        if (!active) { CCPMAnimationRate93(flow); [layer addAnimation:flow forKey:key]; }
    } else if (active) {
        [layer removeAnimationForKey:key];
    }
}

typedef struct { CGFloat r, g, b, a; } FMRGBA;

static inline FMRGBA FMComponents(UIColor *color) {
    FMRGBA components = {1, 1, 1, 1};
    if (![color getRed:&components.r green:&components.g blue:&components.b alpha:&components.a]) {
        [color getWhite:&components.r alpha:&components.a];
        components.g = components.b = components.r;
    }
    return components;
}

static inline FMRGBA FMMix(FMRGBA x, FMRGBA y, CGFloat t) {
    return (FMRGBA){x.r + t*(y.r-x.r), x.g + t*(y.g-x.g),
                    x.b + t*(y.b-x.b), x.a + t*(y.a-x.a)};
}

