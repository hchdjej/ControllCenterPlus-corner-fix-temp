// Adapted from FMTextLine in the supplied R6 sources. Keep the moving
// gradient attached to the glyphs. The enclosing viewport clips the line.
#import "CCPMInfoLine.h"
#import "CCPMVisuals.h"
#import "CCPMLyricPolicy.h"

static NSString *const motion=@"ccpm.info.marquee";
static NSString *const flow=@"ccpm.info.flow";
@implementation CCPMInfoLine {
    UILabel *_label;
    CALayer *_content;
    CAGradientLayer *_gradient;
    CAAnimation *_flow,*_scroll;
    BOOL _presented,_marquee,_reduced,_dirty;
    CGSize _lastSize;
    UIColor *_first,*_last;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self=[super initWithFrame:frame])) return nil;
    self.userInteractionEnabled=NO;
    self.isAccessibilityElement=YES;
    self.accessibilityTraits=UIAccessibilityTraitStaticText;
    self.clipsToBounds=YES;
    _content=[CALayer layer];
    [self.layer addSublayer:_content];
    _label=[UILabel new];
    _label.numberOfLines=1;
    _label.textColor=UIColor.whiteColor;
    _label.backgroundColor=UIColor.clearColor;
    _label.opaque=NO;
    _label.contentScaleFactor=UIScreen.mainScreen.scale;
    [_content addSublayer:_label.layer];
    _reduced=UIAccessibilityIsReduceMotionEnabled();
    _dirty=YES;
    return self;
}
- (void)invalidate {
    _dirty=YES;
    [self setNeedsLayout];
}
- (void)setText:(NSString *)text {
    if (_text==text || [_text isEqual:text]) return;
    _text=[text copy];
    self.accessibilityLabel=_text;
    // Bound layout work even if a player sends the whole booklet in one string.
    NSString *line=_text;
    if (line.length>4096) line=[line substringToIndex:[line rangeOfComposedCharacterSequenceAtIndex:4095].location];
    _label.text=[[line componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet] componentsJoinedByString:@"  "];
    [self invalidate];
}
- (void)setFont:(UIFont *)font {
    if ([_font isEqual:font]) return;
    _font=font;
    _label.font=font;
    [self invalidate];
}
- (void)setTextAlignment:(NSTextAlignment)alignment {
    if (_textAlignment==alignment) return;
    _textAlignment=alignment;
    [self invalidate];
}
- (void)configure:(NSDictionary *)p tint:(UIColor *)tint {
    BOOL marquee=FMFlag(p,@"SongInfoMarqueeEnabled",NO);
    BOOL custom=FMFlag(p,@"LyricsTextColorEnabled",NO);
    BOOL follow=FMNumber(p,@"LyricsTextColorMode",0,0,1)==1;
    if (_marquee!=marquee) {_marquee=marquee;[self invalidate];}
    FMNoActions();
    if (custom && !follow) {
        UIColor *a=FMColor(p,@"LyricsGradientStartColor",@"#FFFFDA");
        UIColor *b=FMColor(p,@"LyricsGradientEndColor",@"#C6A9DC");
        if (!_gradient) {
            _gradient=[CAGradientLayer layer];
            _label.textColor=UIColor.whiteColor;
            [_label.layer removeFromSuperlayer];
            _gradient.mask=_label.layer;
            _gradient.frame=_content.bounds;
            [_content addSublayer:_gradient];
        }
        if (![a isEqual:_first] || ![b isEqual:_last]) {
            _first=a;_last=b;
            _flow=FMFlow(_gradient,flow,a,b,NO);
        }
    } else {
        if (_gradient) {
            [_gradient removeAnimationForKey:flow];
            _gradient.mask=nil;
            [_gradient removeFromSuperlayer];
            _gradient=nil;_flow=nil;_first=nil;_last=nil;
            [_content addSublayer:_label.layer];
        }
        _label.textColor=custom && follow && tint?tint:UIColor.whiteColor;
    }
    [CATransaction commit];
    [self checkMotion];
}
- (void)sync {
    BOOL active=_presented && !self.hidden && self.window && !_reduced && _text.length>0;
    if (_gradient) FMSyncFlow(_gradient,flow,_flow,active);
    BOOL scrolling=[_content animationForKey:motion]!=nil;
    if (active && _scroll && !_dirty) {
        if (!scrolling) { CCPMAnimationRate93(_scroll); [_content addAnimation:_scroll forKey:motion]; }
    } else if (scrolling) [_content removeAnimationForKey:motion];
}
- (void)checkMotion {
    BOOL reduced=UIAccessibilityIsReduceMotionEnabled();
    if (_reduced!=reduced) { _reduced=reduced;[self invalidate]; }
    [self sync];
}
- (void)present:(BOOL)visible { _presented=visible;[self checkMotion]; }
- (void)didMoveToWindow { [super didMoveToWindow];[self checkMotion]; }
- (void)setHidden:(BOOL)value {
    if (value==self.hidden) return;
    [super setHidden:value];[self sync];
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGSize size=self.bounds.size;
    if (!(_dirty || !CGSizeEqualToSize(_lastSize,size)) || !_font || size.width<=0 || size.height<=0) return;
    _dirty=NO; _lastSize=size;
    CGFloat measured=_marquee && !_reduced && _label.text.length?
        [_label.text sizeWithAttributes:@{NSFontAttributeName:_font}].width:0;
    CGFloat travel=CCPMMarqueeTravel(measured,size.width,self.contentScaleFactor);
    FMNoActions();
    [_content removeAnimationForKey:motion];
    _scroll=nil;
    _content.frame=CGRectMake(0,0,size.width+travel,size.height);
    _gradient.frame=_content.bounds;
    _label.frame=_content.bounds;
    _label.textAlignment=travel>0?NSTextAlignmentLeft:_textAlignment;
    _label.lineBreakMode=travel>0?NSLineBreakByClipping:NSLineBreakByTruncatingTail;
    if (travel>0) {
        CAKeyframeAnimation *scroll=[CAKeyframeAnimation animationWithKeyPath:@"transform.translation.x"];
        scroll.values=@[@0,@(-travel),@(-travel),@0,@0];
        scroll.keyTimes=@[@0,@.34,@.54,@.88,@1];
        scroll.duration=MAX(10.,8.5+travel/14.);
        scroll.repeatCount=HUGE_VALF;
        scroll.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        _scroll=scroll;
    }
    [self sync];
    [CATransaction commit];
}
@end
