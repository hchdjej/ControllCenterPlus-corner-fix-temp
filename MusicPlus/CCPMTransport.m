#import "CCPMTransport.h"
#import "CCPMMountedIcons.h"
#import <QuartzCore/QuartzCore.h>

@protocol CCPMPackageDrawing <NSObject>
- (void)setPackageDescription:(id)description;
- (void)setStateName:(NSString *)name;
@end

static BOOL acceptsObject(Class c,SEL sel) {
    NSMethodSignature *sig=[c instanceMethodSignatureForSelector:sel];
    return sig.numberOfArguments==3 && sig.methodReturnType[0]=='v' &&
        [sig getArgumentTypeAtIndex:2][0]=='@';
}

@implementation CCPMTransport {
    UIImageView *_glyph;
    CCPMButtonArt *_personal;
    BOOL _artMoving;
    CGFloat _artScale,_artX;
    UIView<CCPMPackageDrawing> *_animated;
    NSString *_symbol;
    NSUInteger _revision;
    BOOL _expanded,_custom;
    Class _source;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self=[super initWithFrame:frame])) return nil;
    _glyph=[[UIImageView alloc] initWithFrame:CGRectZero];
    _glyph.tintColor=UIColor.whiteColor;
    _glyph.contentMode=UIViewContentModeScaleAspectFit;
    _glyph.userInteractionEnabled=NO;
    [self addSubview:_glyph];
    self.isAccessibilityElement=YES;
    self.accessibilityTraits=UIAccessibilityTraitButton;
    return self;
}
- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.alpha=highlighted?.55:1;
}
- (void)discardAnimation {
    [_animated removeFromSuperview]; _animated=nil;
}
- (BOOL)applyPackage:(Class<CCPMThemeProvider>)provider playing:(BOOL)playing {
    @try {
        if (!_animated) {
            if (![provider respondsToSelector:@selector(musicPackage:)]) return NO;
            id desc=[provider musicPackage:self.tag==1?@"PlayPauseStop":@"ForwardBackward"];
            if (!desc) return NO;
            Class cls=NSClassFromString(@"CCUICAPackageView");
            if (![cls isSubclassOfClass:UIView.class] ||
                !acceptsObject(cls,@selector(setPackageDescription:)) ||
                !acceptsObject(cls,@selector(setStateName:))) return NO;
            UIView<CCPMPackageDrawing> *drawing=[[cls alloc] initWithFrame:CGRectMake(0,0,40,40)];
            if (!drawing) return NO;
            drawing.userInteractionEnabled=NO;
            drawing.accessibilityElementsHidden=YES;
            drawing.contentMode=UIViewContentModeScaleAspectFit;
            [drawing setPackageDescription:desc];
            if ([drawing respondsToSelector:NSSelectorFromString(@"packageDescription")] &&
                ![drawing valueForKey:@"packageDescription"]) return NO;
            _animated=drawing;[self addSubview:drawing];
        }
        if (self.tag==1) [_animated setStateName:playing?@"pause":@"play"];
        return YES;
    } @catch (__unused NSException *e) { [self discardAnimation]; return NO; }
}
- (void)setPersonalArt:(CCPMButtonArt *)art animate:(BOOL)animate {
    BOOL moving=art && animate;
    if (art==_personal && moving==_artMoving) return;
    if (_personal!=art) {
        [CCPMButtonArt stopOn:_glyph];
        [self discardAnimation];
        _personal=art;
        _symbol=nil;
        _glyph.hidden=NO;
        _glyph.image=nil;
        _custom=art!=nil;
        [self setNeedsLayout];
    }
    _artMoving=moving;
    [art applyTo:_glyph animate:moving];
}
- (void)restorePersonalAnimation {
    // UIKit may discard layer animations while keeping both the image and
    // _artMoving. applyTo checks the actual animation before adding it.
    if (_artMoving && _personal) [_personal applyTo:_glyph animate:YES];
}
- (void)showPlaying:(BOOL)playing expanded:(BOOL)expanded {
    if (_personal) {
        if (_expanded!=expanded) {
            _expanded=expanded;
            [self setNeedsLayout];
        }
        return;
    }
    NSString *key=self.tag==1?(playing?@"pause.fill":@"play.fill"):
                                (self.tag==0?@"backward.fill":@"forward.fill");
    Class<CCPMThemeProvider> provider=(Class<CCPMThemeProvider>)NSClassFromString(@"CCPMusicThemeProvider");
    NSUInteger revision=[provider respondsToSelector:@selector(musicGeneration)]?[provider musicGeneration]:0;
    BOOL changed=_source!=provider || revision!=_revision;
    if (!changed && _expanded==expanded && [_symbol isEqual:key]) return;
    if (changed) [self discardAnimation];
    _symbol=key; _source=provider; _revision=revision; _expanded=expanded;
    UIImage *icon=[provider respondsToSelector:@selector(musicImage:)]?[provider musicImage:key]:nil;
    _custom=icon!=nil;
    if (_custom) [self discardAnimation];
    BOOL animated=!_custom && [self applyPackage:provider playing:playing];
    if (!icon && !animated) {
        icon=CCPMMountedIconForSlot((NSUInteger)self.tag);
        if (!icon) {
            CGFloat pts=self.tag==1?(expanded?34:23):(expanded?24:18);
            icon=[UIImage systemImageNamed:key withConfiguration:
                [UIImageSymbolConfiguration configurationWithPointSize:pts weight:UIImageSymbolWeightMedium]];
        }
    }
    _glyph.hidden=animated;_glyph.image=icon;
    [self setNeedsLayout];
}
- (void)refreshMountedIcon {
    // Only a button without custom artwork, theme image or package animation
    // may borrow a glyph from the mounted Control Center modules.
    if (_personal || _custom || _animated) return;
    UIImage *icon=CCPMMountedIconForSlot((NSUInteger)self.tag);
    if (!icon) {
        if (!_symbol) return;
        CGFloat pts=self.tag==1?(_expanded?34:23):(_expanded?24:18);
        icon=[UIImage systemImageNamed:_symbol withConfiguration:
            [UIImageSymbolConfiguration configurationWithPointSize:pts weight:UIImageSymbolWeightMedium]];
    }
    _glyph.image=icon;
    [self setNeedsLayout];
}
- (void)artworkScale:(CGFloat)scale offset:(CGFloat)x {
    if (_artScale==scale && _artX==x) return;
    _artScale=scale; _artX=x; [self setNeedsLayout];
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGPoint center=CGPointMake(CGRectGetMidX(self.bounds),CGRectGetMidY(self.bounds));
    CGFloat edge=fmin(self.bounds.size.width,self.bounds.size.height);
    CGFloat extent=fmin(edge-2,_expanded?40:28);
    if (_animated && extent>0) {
        CGFloat scale=extent/50;
        _animated.bounds=CGRectMake(0,0,40,40);
        _animated.center=center;
        _animated.transform=CGAffineTransformMakeScale(self.tag==0?-scale:scale,scale);
    }
    CGSize size=_custom?CGSizeMake(extent,extent):_glyph.image.size;
    if (size.width<=0 || size.height<=0 || edge<2) return;
    CGFloat fit=fmin(1,(edge-1)/fmax(size.width,size.height));
    if (_personal) {
        fit*=_artScale>0?_artScale:1;
        center.x+=_artX;
    }
    _glyph.bounds=CGRectMake(0,0,size.width*fit,size.height*fit);_glyph.center=center;
}
@end
