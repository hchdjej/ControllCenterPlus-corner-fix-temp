#import "AnimationRate93.h"
#import "CCPMIdleView.h"
#import "CCPMIdlePaths.h"
#import <QuartzCore/QuartzCore.h>

static CAShapeLayer *CCPMShape(NSString *name, UIBezierPath *path, float opacity, CALayer *parent) {
    CAShapeLayer *s = [CAShapeLayer layer];
    s.name = name;
    s.frame = parent.bounds;
    s.fillRule = kCAFillRuleEvenOdd;
    s.path = path.CGPath;
    s.fillColor = UIColor.whiteColor.CGColor;
    s.opacity = opacity;
    s.allowsEdgeAntialiasing = YES;
    [parent addSublayer:s];
    return s;
}

static void CCPMPulse(CALayer *layer, NSString *key, NSString *keyPath, NSArray *values, CFTimeInterval start) {
    if ([layer animationForKey:key]) return;
    CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:keyPath];
    CCPMAnimationRate93(a);
    a.beginTime = [layer convertTime:start fromLayer:nil];
    a.keyTimes = @[@0, @.5, @1];
    a.values = values;
    a.duration = CCPM_IDLE_PERIOD;
    a.repeatCount = HUGE_VALF;
    a.removedOnCompletion = NO;
    a.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [layer addAnimation:a forKey:key];
}

// Original 40 pt symbol over a 22 pt row, separated by 10 pt.
@implementation CCPMIdleView {
    CALayer *_outer, *_inner, *_symbol;
    UIView *_content,*_symbolView;
    BOOL _requested;
    CFTimeInterval _start;
    NSArray<UILabel *> *_characters;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        _content = [UIView new];
        _content.userInteractionEnabled = NO;
        [self addSubview:_content];
        UIView *symbol = [[UIView alloc] initWithFrame:CGRectMake(0,0,CCPMIdleSide,CCPMIdleSide)];
        [_content addSubview:symbol];
        _outer = CCPMShape(@"ccpm.idle.outer", CCPMIdleOuterPath(), 1, symbol.layer);
        _inner = [CALayer layer];
        _inner.name = @"ccpm.idle.inner.group";
        _inner.frame = symbol.bounds;
        [symbol.layer addSublayer:_inner];
        CCPMShape(@"ccpm.idle.inner.circle", CCPMIdleCenterPath(), .4, _inner);
        _symbol = CCPMShape(@"ccpm.idle.symbol", CCPMIdleSymbolPath(), .22, _inner);
        _symbolView=symbol;
        [self showCaption:@CCPM_IDLE_CAPTION];
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(motionChanged:)
            name:UIAccessibilityReduceMotionStatusDidChangeNotification object:nil];
    }
    return self;
}

- (void)showCaption:(NSString *)caption {
    if ([self.accessibilityLabel isEqual:caption]) return;
    BOOL resume=_requested;
    [self setAnimating:NO];
    for (UILabel *v in _characters) [v removeFromSuperview];
    self.accessibilityLabel=caption;
        NSMutableArray *labels = [NSMutableArray array];
        UIFont *font = [UIFont systemFontOfSize:18 weight:UIFontWeightSemibold];
        CGFloat x = 0;
        for (NSUInteger i = 0; i < caption.length; ) {
            NSRange part = [caption rangeOfComposedCharacterSequenceAtIndex:i];
            UILabel *label = [UILabel new];
            label.font = font;
            label.text = [caption substringWithRange:part];
            label.textAlignment = NSTextAlignmentCenter;
            label.textColor = UIColor.whiteColor;
            label.isAccessibilityElement = NO;
            CGFloat width = label.intrinsicContentSize.width;
            if (i) x += .15;
            label.frame = CGRectMake(x,CCPMIdleSide+CCPMIdleGap,width,CCPMIdleLine);
            [_content addSubview:label];
            [labels addObject:label];
            x += width;
            i = NSMaxRange(part);
        }
        _characters = [labels copy];
        _content.bounds = CGRectMake(0,0,MAX(x,CCPMIdleSide),CCPMIdleHeight);
        _symbolView.center = CGPointMake(CGRectGetMidX(_content.bounds),CCPMIdleSide*.5);
    [self setAnimating:resume];
}
- (void)fitWidth:(CGFloat)width height:(CGFloat)height aboveButtons:(CGFloat)top {
    CGFloat natural = CGRectGetWidth(_content.bounds);
    CCPMIdleFit fit = CCPMFitPrompt(width,height,top,natural);
    self.frame = CGRectMake(fit.x,fit.y,natural*fit.scale,CCPMIdleHeight*fit.scale);
    _content.center = CGPointMake(CGRectGetMidX(self.bounds),CGRectGetMidY(self.bounds));
    _content.transform = CGAffineTransformMakeScale(fit.scale,fit.scale);
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    [self setAnimating:_requested];
}
- (void)motionChanged:(NSNotification *)notification {
    [self setAnimating:_requested];
}
- (void)setAnimating:(BOOL)animating {
    _requested = animating;
    if (!animating || self.hidden || !self.window || UIAccessibilityIsReduceMotionEnabled()) {
        if (!_start) return;
        _start = 0;
        [_outer removeAnimationForKey:@"ccpm.idle.opacity"];
        [_outer removeAnimationForKey:@"ccpm.idle.scale"];
        [_inner removeAnimationForKey:@"ccpm.idle.scale"];
        [_symbol removeAnimationForKey:@"ccpm.idle.opacity"];
        for (UILabel *label in _characters) [label.layer removeAnimationForKey:@"ccpm.idle.char.jump"];
        return;
    }
    // Each animation can disappear separately
    // during a host transition. Keep intact layers at their existing phase.
    if (!_start) _start = CACurrentMediaTime();
    CCPMPulse(_outer, @"ccpm.idle.opacity", @"opacity", @[@1, @.22, @1], _start);
    CCPMPulse(_outer, @"ccpm.idle.scale", @"transform.scale", @[@1, @.94, @1], _start);
    CCPMPulse(_symbol, @"ccpm.idle.opacity", @"opacity", @[@.22, @1, @.22], _start);
    CCPMPulse(_inner, @"ccpm.idle.scale", @"transform.scale", @[@.94, @1.04, @.94], _start);
    CAMediaTimingFunction *f = nil;
    NSUInteger index = 0;
    for (UILabel *label in _characters) {
        CFTimeInterval delay = CCPM_IDLE_STAGGER * index++;
        if ([label.layer animationForKey:@"ccpm.idle.char.jump"]) continue;
        if (!f) f = [CAMediaTimingFunction functionWithControlPoints:.22 :.75 :.32 :1];
        CAKeyframeAnimation *jump = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.y"];
        CCPMAnimationRate93(jump);
        jump.values = @[@0, @(-3), @.6, @0, @0, @0];
        jump.keyTimes = @[@0, @.05, @.09, @.12, @.14, @1];
        jump.timingFunctions = @[f, f, f, f, f];
        jump.repeatCount = HUGE_VALF;
        jump.duration = CCPM_IDLE_PERIOD;
        jump.beginTime = [label.layer convertTime:_start fromLayer:nil] + delay;
        jump.removedOnCompletion = NO;
        [label.layer addAnimation:jump forKey:@"ccpm.idle.char.jump"];
    }
}
@end
