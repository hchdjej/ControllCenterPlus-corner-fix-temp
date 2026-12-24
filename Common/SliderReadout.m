#import "SliderReadout.h"
#import "SliderThemePolicy.h"
#import <QuartzCore/QuartzCore.h>

// Each line has two mutually exclusive clips. A digit crossing the fill
// boundary stays readable without an extra edge from a second text pass.
static void clip(UIView *v,CGRect region) {
    CGRect part=CGRectIntersection(v.frame,region);
    v.layer.mask.frame=CGRectIsNull(part)?CGRectZero:
        CGRectOffset(part,-v.frame.origin.x,-v.frame.origin.y);
}
static void prepare(UIView *v,UIView *parent) {
    CALayer *mask=[CALayer layer];
    mask.backgroundColor=UIColor.blackColor.CGColor;
    v.layer.mask=mask;
    v.userInteractionEnabled=NO;
    [parent addSubview:v];
}
// Only the two text masks receive the moving spectrum. Two identical periods
// give identical endpoints, including at the end of the seven-second loop.
@interface CCPRainbowLine : UIView
- (void)displayText:(NSString *)text font:(UIFont *)font frame:(CGRect)frame;
- (void)stop;
@end
@implementation CCPRainbowLine {
    UIView *_ink;
    UILabel *_maskLabel;
    CAGradientLayer *_band;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.userInteractionEnabled=NO;
        self.layer.shadowColor=UIColor.blackColor.CGColor;
        self.layer.shadowOpacity=.78;
        self.layer.shadowRadius=.8;
        self.layer.shadowOffset=CGSizeMake(0,.4);
        _ink=[UIView new];
        [self addSubview:_ink];
        _maskLabel=[UILabel new];
        _maskLabel.opaque=NO;
        _maskLabel.backgroundColor=UIColor.clearColor;
        _maskLabel.textColor=UIColor.whiteColor;
        _maskLabel.textAlignment=NSTextAlignmentCenter;
        _maskLabel.adjustsFontSizeToFitWidth=YES;
        _maskLabel.minimumScaleFactor=.62;
        _maskLabel.lineBreakMode=NSLineBreakByTruncatingTail;
        _ink.maskView=_maskLabel;
        _band=[CAGradientLayer layer];
        NSMutableArray *colors=[NSMutableArray array];
        NSArray *spectrum=@[@"#FF405F",@"#FF932D",@"#FFDD38",@"#36DF89",
                            @"#19D9FF",@"#557AFF",@"#C863FF"];
        for (int i=0;i<=14;i++) [colors addObject:(id)CCColor(spectrum[i%7],nil).CGColor];
        _band.colors=colors;
        _band.startPoint=CGPointMake(0,.5);
        _band.endPoint=CGPointMake(1,.5);
        [_ink.layer addSublayer:_band];
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(motionChanged:)
            name:UIAccessibilityReduceMotionStatusDidChangeNotification object:nil];
    }
    return self;
}
- (void)syncMotion {
    if (self.hidden || !self.window || UIAccessibilityIsReduceMotionEnabled()) {
        [_band removeAnimationForKey:@"CCPSpectrum"];
        return;
    }
    if ([_band animationForKey:@"CCPSpectrum"]) return;
    CGFloat span=_band.bounds.size.width/2;
    if (span<=0) return;
    CABasicAnimation *run=[CABasicAnimation animationWithKeyPath:@"transform.translation.x"];
    run.fromValue=@(-span);
    run.toValue=@0;
    run.duration=7;
    run.repeatCount=HUGE_VALF;
    run.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
    CFTimeInterval now=CACurrentMediaTime();
    run.beginTime=[_band convertTime:now fromLayer:nil]-fmod(now,run.duration);
    [_band addAnimation:run forKey:@"CCPSpectrum"];
}
- (void)motionChanged:(NSNotification *)note { [self syncMotion]; }
- (void)didMoveToWindow { [super didMoveToWindow]; [self syncMotion]; }
- (void)stop {
    self.hidden=YES;
    [_band removeAnimationForKey:@"CCPSpectrum"];
}
- (void)displayText:(NSString *)text font:(UIFont *)font frame:(CGRect)frame {
    self.hidden=NO;
    if (!CGRectEqualToRect(self.frame,frame)) self.frame=frame;
    BOOL changed=![_maskLabel.text isEqual:text] || ![_maskLabel.font isEqual:font] ||
                 !CGRectEqualToRect(_maskLabel.frame,self.bounds);
    if (changed) {
        _ink.frame=self.bounds;
        _maskLabel.frame=self.bounds;
        _maskLabel.font=font;
        _maskLabel.text=text;
        CGFloat width=frame.size.width;
        CGFloat span=MIN(width,MAX(1,ceil(_maskLabel.intrinsicContentSize.width)));
        if (_band.bounds.size.width!=2*span) [_band removeAnimationForKey:@"CCPSpectrum"];
        // Draw the entire mask including any overhang. Outside the two
        // periods the mask is transparent, even for a very short caption.
        _band.frame=CGRectMake((width-span)/2,0,span*2,frame.size.height);
    }
    [self syncMotion];
}
@end

@implementation ControllCenterPlusSliderReadout {
    NSArray<CCPRainbowLine *> *_rainbow;
    NSArray<UILabel *> *_lines;
    NSArray<UIImageView *> *_symbols;
    NSString *_lastSymbol;
    BOOL _dragging;
    CGFloat _previousSize;
    int _lastPercent;
    NSString *_percentText;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.userInteractionEnabled=NO;
        self.accessibilityElementsHidden=YES;
        self.clipsToBounds=YES;
        self.opaque=NO;
        _lastPercent=-1;
        _lines=@[[UILabel new],[UILabel new],[UILabel new],[UILabel new]];
        for (UILabel *label in _lines) {
            label.textAlignment=NSTextAlignmentCenter;
            label.adjustsFontSizeToFitWidth=YES;
            label.minimumScaleFactor=.62;
            label.lineBreakMode=NSLineBreakByTruncatingTail;
            prepare(label,self);
        }
    }
    return self;
}
- (void)line:(NSUInteger)index text:(NSString *)text box:(CCRect)box font:(UIFont *)font
     rainbow:(BOOL)rainbow fill:(CGRect)fill clear:(CGRect)clear {
    BOOL visible=text.length && box.width>0 && box.height>0;
    if (visible && rainbow) {
        if (!_rainbow) {
            _rainbow=@[[CCPRainbowLine new],[CCPRainbowLine new]];
            for (UIView *line in _rainbow) [self addSubview:line];
        }
        [_rainbow[index] displayText:text font:font frame:CCSliderRect(box)];
    } else [_rainbow[index] stop];
    for (NSUInteger i=0;i<2;i++) {
        UILabel *label=_lines[2*index+i];
        label.hidden=!visible || rainbow;
        if (label.hidden) continue;
        if (![label.text isEqual:text]) label.text=text;
        if (![label.font isEqual:font]) label.font=font;
        CGRect frame=CCSliderRect(box);
        if (!CGRectEqualToRect(frame,label.frame)) label.frame=frame;
        if (_videoForeground) {
            label.textColor=UIColor.whiteColor;
            label.shadowColor=[UIColor colorWithWhite:0 alpha:.85];
            label.shadowOffset=CGSizeMake(0,.55);
        } else {
            label.shadowColor=nil;
            label.textColor=(i?[UIColor colorWithWhite:.16 alpha:.80]:UIColor.whiteColor);
        }
        clip(label,i?fill:clear);
    }
}
- (void)render:(NSDictionary *)p brightness:(BOOL)bright level:(double)level
    horizontal:(BOOL)horizontal dragging:(BOOL)dragging symbol:(BOOL)symbol
    scale:(CGFloat)scale fill:(CGRect)fill {
    BOOL percent=[p[@"ccbSliderPercentEnabled"] boolValue];
    NSString *caption=CCSliderCaption(p);
    CGFloat font=[p[@"ccbSliderTextScaleEnabled"] boolValue]?CCNumber(p[@"ccbSliderTextScale"],13,4,80):13;
    CGFloat shift=CCNumber(p[@"ccbSliderPercentOffset"],0,-200,200);
    CGFloat w=self.bounds.size.width,h=self.bounds.size.height;
    CCSliderLayout l=_square?CCPSquareContents(w,h,percent,caption.length>0,font,shift):
        CCSliderContents(w,h,horizontal,percent,caption.length>0,
                         font*scale*(dragging?1.18:1),shift*scale);
    int n=CCSliderPercent(level);
    if (_lastPercent!=n) {
        _lastPercent=n;
        _percentText=[NSString stringWithFormat:@"%d%%",n];
    }
    BOOL rainbow=[p[@"ccbSliderTextColorEnabled"] boolValue];
    CGRect clear=horizontal?CGRectMake(CGRectGetMaxX(fill),0,w-CGRectGetMaxX(fill),h):
        CGRectMake(0,0,w,CGRectGetMinY(fill));
    CGFloat size=l.fontSize ?: 13;
    CGFloat ratio=_previousSize/size;
    BOOL animate=!_square && _dragging!=dragging && self.window && _previousSize>0 &&
        fabs(ratio-1)>.01 && !UIAccessibilityIsReduceMotionEnabled();
    _dragging=dragging;
    _previousSize=size;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    [self line:0 text:percent?_percentText:nil box:l.number
          font:[UIFont monospacedDigitSystemFontOfSize:size weight:UIFontWeightSemibold]
         rainbow:rainbow fill:fill clear:clear];
    [self line:1 text:caption box:l.caption
          font:[UIFont systemFontOfSize:size*.85 weight:UIFontWeightMedium]
         rainbow:rainbow fill:fill clear:clear];

    // Animate the two copies identically. Changing the model transform would
    // also change the frame used to clip the next live value.
    if (animate) {
        CABasicAnimation *zoom=[CABasicAnimation animationWithKeyPath:@"transform.scale"];
        zoom.fromValue=@(CCSliderClamp(ratio,1/1.18,1.18));
        zoom.toValue=@1;
        zoom.duration=dragging?.14:.24;
        zoom.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
        for (UIView *v in (rainbow?(NSArray *)_rainbow:(NSArray *)_lines)) if (!v.hidden) [v.layer addAnimation:zoom forKey:@"ControllCenterPlusDrag"];
    }
    if (symbol && !_symbols) {
        _symbols=@[[UIImageView new],[UIImageView new]];
        for (UIImageView *v in _symbols) {
            v.contentMode=UIViewContentModeScaleAspectFit;
            prepare(v,self);
        }
    }
    if (symbol) {
        NSString *name=CCPLevelName(CCPLevelState(bright,n));
        if (![_lastSymbol isEqual:name]) {
            _lastSymbol=name;
            UIImage *image=[[UIImage systemImageNamed:name] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
            for (UIImageView *v in _symbols) v.image=image;
        }
        // Without a plate the reported fill can be transparent, even at
        // 100%. Keep one complete glyph independent of both fill masks.
        BOOL floatingSquare=_square && !_videoForeground && [p[@"ccbHideModuleBackground"] boolValue];
        for (NSUInteger i=0;i<2;i++) {
            UIImageView *v=_symbols[i];
            v.hidden=floatingSquare && i!=0;
            if (v.hidden) continue;
            v.frame=CCSliderRect(l.glyph);
            if (floatingSquare) {
                v.tintColor=UIColor.whiteColor;
                v.layer.shadowOpacity=.96f;
                v.layer.shadowRadius=1.2;
                v.layer.shadowOffset=CGSizeMake(0,.5);
                v.layer.mask.frame=CGRectInset(v.bounds,-5,-5);
                continue;
            }
            if (_videoForeground) {
                v.tintColor=UIColor.whiteColor;
                v.layer.shadowOpacity=.85f;v.layer.shadowRadius=1.65;
                v.layer.shadowOffset=CGSizeMake(0,.75);
            } else {
                v.layer.shadowOpacity=0;
                v.tintColor=(i?[UIColor colorWithWhite:.13 alpha:.86]:[UIColor colorWithWhite:1 alpha:.48]);
            }
            clip(v,i?fill:clear);
        }
    } else for (UIImageView *v in _symbols) v.hidden=YES;
    [CATransaction commit];
}
@end
