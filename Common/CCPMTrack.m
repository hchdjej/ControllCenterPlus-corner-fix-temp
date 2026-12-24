#import "CCPrefs.h"
#import "CCPMMotion.h"
#import "Display93.h"
#import "CCPMVisibleBars80.h"
#import "CCPMAlbumLayout76.h"
#import "CCPMTrack.h"
#import "CCPMContinuity75.h"
#import "CCPMVisuals.h"

@interface CCPMMeteorCanvas : CALayer
@property(nonatomic) CGPoint emitterPosition;
@property(nonatomic) BOOL dragging;
@property(nonatomic) FMRGBA first;
@property(nonatomic) FMRGBA last;
- (void)tickAt:(CFTimeInterval)now;
- (void)translateTrail:(CGFloat)dx;
- (BOOL)recentAt:(CFTimeInterval)now;
- (void)reset;
@end

@implementation CCPMMeteorCanvas {
    FMMeteor _particles[48];
    NSUInteger _count;
    CGFloat _spawn;
    CFTimeInterval _time;
    CGRect _lastPaintArea;
}
- (void)reset {
    _time = _spawn = _count = 0;
    _lastPaintArea=CGRectNull;
    [self setNeedsDisplay];
}
- (void)translateTrail:(CGFloat)dx {
    if (!isfinite(dx) || !_count) return;
    for (NSUInteger i=0;i<_count;++i) _particles[i].x+=dx;
    _lastPaintArea=CGRectNull;
    [self setNeedsDisplay];
}
- (BOOL)recentAt:(CFTimeInterval)now { return CCPMBriefMove(_time,now); }
- (void)spawn {
    if (_count >= 48) return;
    FMMeteor *p = &_particles[_count++];
    p->x = _emitterPosition.x + 16 * (FMRandomUnit() - .5);
    p->y = _emitterPosition.y + 4 * FMRandomUnit();
    CGFloat direction = M_PI_2 + (FMRandomUnit() - .5) * M_PI * .7;
    CGFloat speed = .3 + FMRandomUnit();
    p->vx = cos(direction) * speed;
    p->vy = sin(direction) * speed;
    p->size = .8 + 1.2 * FMRandomUnit();
    p->life = 0;
    p->maxLife = 30 + 40 * FMRandomUnit();
    p->swayPhase = 2 * M_PI * FMRandomUnit();
    p->swaySpeed = .02 + .04 * FMRandomUnit();
}
- (void)tickAt:(CFTimeInterval)now {
    CGFloat ms = _time ? (now - _time) * 1000 : 16.66;
    _time = now;
    CGFloat dt = fmax(0, fmin(64, ms)) / 16.66;
    _spawn += (_dragging ? .40 : .10) * dt;
    while (_spawn >= 1) { [self spawn]; _spawn -= 1; }
    if (!_count) return;
    CGFloat friction = pow(.92, dt);
    for (NSUInteger i = 0; i < _count;) {
        FMMeteor *p = &_particles[i];
        FMAdvanceMeteor(p, dt, friction);
        if (p->life >= p->maxLife) *p = _particles[--_count];
        else ++i;
    }
    // Invalidate both old and new positions. The trail occupies only a
    // narrow strip around the knob, even on a 350 pt expanded sheet.
    CGRect next=CGRectNull;
    for (NSUInteger i=0;i<_count;i++) {
        FMMeteor p=_particles[i];
        CGFloat rx=ceil(3*p.size+2*fabs(p.vx)+2),ry=ceil(3*p.size+2*fabs(p.vy)+2);
        next=CGRectUnion(next,CGRectMake(p.x-rx,p.y-ry,2*rx,2*ry));
    }
    CGRect area=CGRectIntersection(self.bounds,CGRectUnion(_lastPaintArea,next));
    _lastPaintArea=next;
    if (!CGRectIsNull(area) && !CGRectIsEmpty(area)) [self setNeedsDisplayInRect:CGRectIntegral(area)];
}
- (void)drawInContext:(CGContextRef)context {
    if (!context || !_count) return;
    FMRGBA color = FMMix(_first, _last, .5 - .5 * cos(2 * M_PI * _time / 3.2));
    CGContextSaveGState(context);
    CGContextSetBlendMode(context, kCGBlendModeScreen);
    CGContextSetLineCap(context, kCGLineCapRound);
    for (NSUInteger i = 0; i < _count; ++i) {
        FMMeteor p = _particles[i];
        CGFloat life = CCPMUnit(p.life / p.maxLife);
        CGFloat alpha = life < .15 ? life / .15 : 1 - pow((life - .15) / .85, 1.5);
        if (alpha <= .01) continue;
        CGContextSetRGBStrokeColor(context, color.r, color.g, color.b, color.a * alpha);
        CGContextSetLineWidth(context, p.size * 2);
        CGContextBeginPath(context);
        CGContextMoveToPoint(context, p.x - p.vx * 1.8, p.y - p.vy * 1.8);
        CGContextAddLineToPoint(context, p.x, p.y);
        CGContextStrokePath(context);
        CGFloat r = p.size * 2.5;
        CGContextSetRGBFillColor(context, color.r, color.g, color.b, color.a * alpha * .4);
        CGContextFillEllipseInRect(context, CGRectMake(p.x-r, p.y-r, 2*r, 2*r));
    }
    CGContextRestoreGState(context);
}
@end

// One continuous outline per bar. The top uses two quarter-circle cubics,
// leaving the bottom corners square even on two-point-tall bars.
static void FMAppendBar(CGMutablePathRef path, CGFloat left, CGFloat height) {
    const CGFloat r = 1.5, k = 1.5 * .5522847498307936;
    CGFloat top = 32 - height;
    CGPathMoveToPoint(path, NULL, left, 32);
    CGPathAddLineToPoint(path, NULL, left, top + r);
    CGPathAddCurveToPoint(path, NULL, left, top+r-k, left+r-k, top, left+r, top);
    CGPathAddCurveToPoint(path, NULL, left+r+k, top, left+3, top+r-k, left+3, top+r);
    CGPathAddLineToPoint(path, NULL, left+3, 32);
    CGPathCloseSubpath(path);
}

// Changing a thumb size or opacity while a gradient is running must not
// rewind it. Replace animations only when the selected colour pair changes.
static CAAnimation *CCPMFlow(CAAnimation *existing,CAGradientLayer *layer,NSString *key,
                            UIColor *first,UIColor *last,BOOL progress) {
    NSArray *colors=layer.colors;
    if (existing && colors.count>=2 &&
        CGColorEqualToColor((__bridge CGColorRef)colors[0],first.CGColor) &&
        CGColorEqualToColor((__bridge CGColorRef)colors[1],last.CGColor)) return existing;
    return FMFlow(layer,key,first,last,progress);
}

#import "PulseDrawing105.h"
#import "Effect110.h"
@implementation CCPMTrack {
    CGFloat _bandWidth106,_bandOffset106;
    CCFX110 _fx110[2];
    int _effect105;
    BOOL _preset105;
    CCPulse105 _beat105;
    CCPMSeek _seek;
    CALayer *_rail,*_played,*_core,*_halo,*_spectrum;
    CAGradientLayer *_progressGradient,*_barGradient;
    CAShapeLayer *_bars,*_barMask;
    CCPMMeteorCanvas *_dust;
    CAAnimation *_progressFlow,*_barFlow;
    NSDictionary *_prefs;
    UIImage *_artwork;
    UIColor *_barTint,*_railTint;
    CGFloat _barAlpha;
    BOOL _present,_playing,_motion,_custom,_drawBars,_dirtyPath;
    unsigned _lastCount;
    CGFloat _spectrumHeight,_spectrumGap;
    double _heights[96],_drawn[96],_limits[96];
    CFTimeInterval _lastBarTime;
    BOOL _paced;
    float _glow;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self=[super initWithFrame:frame])) return nil;
    _rail=[CALayer layer]; _rail.masksToBounds=YES;
    _played=[CALayer layer]; _played.masksToBounds=YES;
    _rail.backgroundColor=[UIColor colorWithWhite:1 alpha:.25].CGColor;
    _played.backgroundColor=UIColor.whiteColor.CGColor;
    [self.layer addSublayer:_rail]; [_rail addSublayer:_played];
    self.isAccessibilityElement=YES; self.accessibilityTraits=UIAccessibilityTraitAdjustable;
    self.accessibilityLabel=(CCChinese84()?@"调整播放进度":@"Tua nhạc");
    _spectrumHeight=32; _spectrumGap=10;
    return self;
}
- (void)prepareSpectrum {
    if (_spectrum) return;
    _spectrum=[CALayer layer]; _spectrum.opacity=0;
    _bars=[CAShapeLayer layer]; _bars.shadowOffset=CGSizeZero;
    _barGradient=[CAGradientLayer layer]; _barMask=[CAShapeLayer layer];
    _barMask.fillColor=UIColor.blackColor.CGColor;
    _barGradient.mask=_barMask;
    [_spectrum addSublayer:_bars]; [_spectrum addSublayer:_barGradient];
    [self.layer insertSublayer:_spectrum below:_rail];
}
- (void)configure:(NSDictionary *)settings artwork:(UIImage *)art {
    NSDictionary *p=[settings[CCMaster] boolValue]?settings:@{};
    if (art==_artwork && [_prefs isEqual:p]) return;
    if (art!=_artwork) { _barTint=nil; _railTint=nil; }
    BOOL animate=_present && _prefs && self.window && !self.hidden && _motion;
    BOOL wasKnob=_thumbDiameter>0;
    BOOL wasColored=FMFlag(_prefs,@"ProgressColorEnabled",NO);
    _prefs=p;
    _artwork=art;
    _spectrumEnabled=FMFlag(p,@"SpectrumEnabled",NO);
    BOOL colored=FMFlag(p,@"ProgressColorEnabled",NO);
    BOOL knob=FMFlag(p,@"ProgressThumbEnabled",NO);
    _particlesEnabled=knob && FMFlag(p,@"ProgressThumbParticlesEnabled",NO);
    _custom=colored || knob || _spectrumEnabled;
    _thumbDiameter=knob?CCPMKnobSize(FMNumber(p,@"ProgressThumbSize",12,5,25)):0;
    int mode=(int)FMNumber(p,@"SpectrumMode",1,0,2);
    int effect=_spectrumEnabled?(int)FMNumber(p,@"SpectrumEffect",0,0,5):0;
    _fx110[0]=CCFXRead110(p,effect,NO);
    _fx110[1]=CCFXRead110(p,effect,YES);
    if (effect!=_effect105) {
        _effect105=effect;
        [self clearHeights];
        _bars.path=_bars.shadowPath=_barMask.path=nil;
    }
    _preset105=effect && FMFlag(p,@"SpectrumPreset",YES);
    if (_preset105) mode=2;
    int particleMode=(int)FMNumber(p,@"ProgressThumbParticleMode",1,0,2);
    BOOL gradient=colored && !FMNumber(p,@"ProgressColorMode",0,0,1);
    BOOL follow=knob && FMNumber(p,@"ProgressThumbMode",0,0,1);
    if (!_railTint && ((colored && !gradient) || follow || (_particlesEnabled && particleMode==2)))
        _railTint=FMArtworkColor(art,FMProgressTint);
    FMNoActions();
    if (!_spectrumEnabled || mode!=2) _barFlow=nil;
    if (_spectrumEnabled) {
        [self prepareSpectrum];
        _barAlpha=mode==1?FMNumber(p,@"SpectrumAlpha",1,.05,1):1;
        _bars.hidden=mode==2; _barGradient.hidden=mode!=2;
        if (_preset105) {
            static const unsigned colors[][3]={
                {0,0,0},{0xac79ff,0x32f8ff,0xac79ff},{0x5487ff,0xd1ffff,0x4387ff},
                {0xff68b7,0xffdf58,0xff68b7},{0x58e9ff,0xff64dc,0x58e9ff},
                {0xff6594,0xffdb90,0xff6594}};
            _barFlow=nil;
            NSMutableArray *inks=[NSMutableArray arrayWithCapacity:3];
            for(int i=0;i<3;i++) {
                unsigned rgb=colors[effect][i];
                UIColor *color=[UIColor colorWithRed:(rgb>>16)/255. green:((rgb>>8)&255)/255.
                    blue:(rgb&255)/255. alpha:1];
                [inks addObject:(__bridge id)color.CGColor];
            }
            _barGradient.colors=inks;
            _barGradient.locations=nil;
            _barGradient.startPoint=CGPointMake(0,.5);
            _barGradient.endPoint=CGPointMake(1,.5);
        } else if (mode==2) {
            _barFlow=CCPMFlow(_barFlow,_barGradient,@"ccpm.spectrum.flow",
                FMColor(p,@"SpectrumGradientStartColor",@"#FFFFFF"),
                FMColor(p,@"SpectrumGradientEndColor",@"#BFCDBA"),NO);
        } else {
            if (mode==1 && !_barTint) _barTint=FMArtworkColor(art,FMSpectrumTint);
            UIColor *ink=mode==1?_barTint:FMColor(p,@"SpectrumColor",@"#EBEBEB/30");
            _bars.fillColor=_bars.shadowColor=ink.CGColor;
            _glow=mode==1?.42:.32;
            _bars.shadowOpacity=_paced?0:_glow;
            _bars.shadowRadius=mode==1?3:2.5;
        }
        _dirtyPath=YES;
    }
    _rail.backgroundColor=[UIColor colorWithWhite:1 alpha:_custom?.22:.25].CGColor;
    if (!gradient) _progressFlow=nil;
    if (gradient) {
        if (!_progressGradient) {
            _progressGradient=[CAGradientLayer layer]; [_played addSublayer:_progressGradient];
        }
        _progressFlow=CCPMFlow(_progressFlow,_progressGradient,@"ccpm.seek.flow",
            FMColor(p,@"ProgressGradientStartColor",@"#FFFFFF"),
            FMColor(p,@"ProgressGradientEndColor",@"#BFCDBA"),YES);
        _played.backgroundColor=UIColor.clearColor.CGColor;
    } else {
        _played.backgroundColor=colored?[_railTint colorWithAlphaComponent:.95].CGColor:
            [UIColor colorWithWhite:1 alpha:_custom?.86:1].CGColor;
    }
    _progressGradient.hidden=!gradient;
    if (knob) {
        if (!_core) {
            _core=[CALayer layer]; _halo=[CALayer layer];
            [self.layer addSublayer:_halo]; [self.layer addSublayer:_core];
        }
        UIColor *c=follow?_railTint:FMColor(p,@"ProgressThumbColor",@"#FFFFFF");
        _core.backgroundColor=c.CGColor;
        _halo.backgroundColor=[c colorWithAlphaComponent:.3*CGColorGetAlpha(c.CGColor)].CGColor;
    }
    if (animate && wasColored!=colored) {
        CATransition *fade=[CATransition animation]; fade.type=kCATransitionFade;
        fade.duration=.22; [_played addAnimation:fade forKey:@"ccpm.ink"];
    }
    if (wasKnob!=knob) {
        _core.opacity=_halo.opacity=knob?1:0;
        if (animate) {
            CABasicAnimation *fade=[CABasicAnimation animationWithKeyPath:@"opacity"];
            fade.fromValue=@(wasKnob?1:0); fade.toValue=@(knob?1:0); fade.duration=.22;
            [_core addAnimation:fade forKey:@"ccpm.knob"];
            [_halo addAnimation:fade forKey:@"ccpm.knob"];
        }
    }
    if (_particlesEnabled) {
        if (!_dust) {
            _dust=[CCPMMeteorCanvas layer];
            CGFloat scale=UIScreen.mainScreen.scale;
            _dust.contentsScale=_paced?fmin(2.,scale):scale;
            [self.layer insertSublayer:_dust below:_halo];
        }
        if (particleMode==0) {
            _dust.first=FMComponents(FMColor(p,@"ProgressThumbParticleGradientStartColor",@"#FFFFFF"));
            _dust.last=FMComponents(FMColor(p,@"ProgressThumbParticleGradientEndColor",@"#BFCDBA"));
        } else {
            UIColor *c=particleMode==2?_railTint:FMColor(p,@"ProgressThumbParticleColor",@"#FFFFFF");
            _dust.first=_dust.last=FMComponents(c);
        }
    } else if (_dust) {
        [_dust removeFromSuperlayer]; _dust=nil;
    }
    [CATransaction commit];
    [self syncEffects];
    [self setNeedsLayout];
}
- (void)clearHeights {
    _beat105=(CCPulse105){0};
    memset(_heights,0,sizeof(_heights));
    _dirtyPath=YES; _lastCount=0; _lastBarTime=0;
}
- (void)resetSong {
    [self abortScrub];
    [self clearHeights];
    FMNoActions();
    _bars.path=_bars.shadowPath=_barMask.path=nil;
    [_dust reset];
    [CATransaction commit];
}
- (void)syncEffects {
    BOOL visible=_present && self.window && !self.hidden;
    BOOL active=visible && _playing && _motion;
    BOOL show=active && _spectrumEnabled;
    FMNoActions();
    FMSyncFlow(_barGradient,@"ccpm.spectrum.flow",_barFlow,show);
    FMSyncFlow(_progressGradient,@"ccpm.seek.flow",_progressFlow,active);
    if (_dust && _dust.hidden==active) {
        _dust.hidden=!active;
        if (!_playing || !_motion || ![_dust recentAt:CACurrentMediaTime()]) [_dust reset];
    }
    if (_spectrum) {
        float end=show?_barAlpha:0;
        if (show!=_drawBars) {
            [_spectrum removeAnimationForKey:@"ccpm.fade"];
            BOOL continuing=_playing && _motion && _spectrumEnabled &&
                CCPMBriefMove(_lastBarTime,CACurrentMediaTime());
            if (visible && _motion && !continuing) {
                CABasicAnimation *fade=[CABasicAnimation animationWithKeyPath:@"opacity"];
                fade.fromValue=@(_spectrum.opacity); fade.toValue=@(end);
                fade.duration=show?.23:.28;
                [_spectrum addAnimation:fade forKey:@"ccpm.fade"];
            }
            // Never inherit a different song or a paused session. A
            // temporary UIKit reparent may keep the last real envelope.
            if (!continuing) [self clearHeights];
        }
        _spectrum.opacity=end;
        if (!visible) [_spectrum removeAnimationForKey:@"ccpm.fade"];
    }
    _drawBars=show;
    [CATransaction commit];
}
- (void)checkVisibleFlows {
    if (!_present || !_playing || !_motion || !self.window || self.hidden) return;
    BOOL gradient=_preset105 || !!_barFlow;
    if (_spectrumEnabled && _spectrum &&
        (_bars.hidden!=gradient || _barGradient.hidden==gradient || _barMask.hidden ||
         _spectrum.superlayer!=self.layer || _spectrum.hidden || _bars.superlayer!=_spectrum ||
         _barGradient.superlayer!=_spectrum || _barGradient.mask!=_barMask ||
         (gradient ? !_barMask.path : !_bars.path))) {
        FMNoActions();
        if (_spectrum.superlayer!=self.layer) [self.layer insertSublayer:_spectrum atIndex:0];
        if (_bars.superlayer!=_spectrum) [_spectrum addSublayer:_bars];
        if (_barGradient.superlayer!=_spectrum) [_spectrum addSublayer:_barGradient];
        if (_barGradient.mask!=_barMask) _barGradient.mask=_barMask;
        _bars.hidden=gradient;_barGradient.hidden=!gradient;_barMask.hidden=NO;
        _spectrum.hidden=NO;_dirtyPath=YES;
        [CATransaction commit];
        [self setNeedsLayout];
    }
    if ((_spectrumEnabled && (!_drawBars || _spectrum.opacity<=0)) ||
        (_barFlow && _drawBars && ![_barGradient animationForKey:@"ccpm.spectrum.flow"]) ||
        (_progressFlow && ![_progressGradient animationForKey:@"ccpm.seek.flow"])) [self syncEffects];
}
- (void)restoreVisibleEffects {
    if (!CCPMBriefMove(_lastBarTime,CACurrentMediaTime())) _lastBarTime=0;
    _dirtyPath=YES;
    [self syncEffects];
}
- (void)setPresented:(BOOL)present playing:(BOOL)playing motion:(BOOL)motion {
    if (_present==present && _playing==playing && _motion==motion) return;
    _present=present; _playing=playing; _motion=motion;
    [self syncEffects];
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (!self.window) [self abortScrub];
    [self syncEffects];
}
- (void)setHidden:(BOOL)hidden {
    if (self.hidden==hidden) return;
    [super setHidden:hidden];
    if (hidden) [self abortScrub];
    [self syncEffects];
}
- (void)setPaced:(BOOL)paced {
    if (_paced==paced) return;
    _paced=paced;
    FMNoActions();
    if (_dust) {
        CGFloat scale=self.window.screen.scale ?: UIScreen.mainScreen.scale;
        _dust.contentsScale=paced?fmin(2.,scale):scale;
        [_dust setNeedsDisplay];
    }
    _bars.shadowOpacity=paced?0:_glow;
    _bars.shadowPath=paced?nil:_bars.path;
    [CATransaction commit];
}
- (void)reserveRing:(CCPMExclusion)ex center:(CGFloat)x length:(CGFloat)length badgeSide:(CGFloat)side {
    unsigned n=_spectrumEnabled?CCPMSpectrumCount(length):0;
    for (unsigned i=0;i<n;++i) {
        double cap=CCPMAlbumColumn76(ex,x-(n-1)*3.+6.*i,_spectrumHeight,side);
        if (cap!=_limits[i]) { _limits[i]=cap; _dirtyPath=YES; }
    }
}
- (BOOL)customSpectrum106 { return _spectrumEnabled && _effect105!=0; }
- (void)setBandWidth106:(CGFloat)width offset:(CGFloat)offset {
    if (_bandWidth106==width && _bandOffset106==offset) return;
    _bandWidth106=width; _bandOffset106=offset; _dirtyPath=YES;
    [self setNeedsLayout];
}
- (NSUInteger)barCount { return _spectrumEnabled?CCPMSpectrumCount(_bandWidth106?:self.bounds.size.width):0; }
- (void)stepAt:(CFTimeInterval)time levels:(const CGFloat *)levels count:(NSUInteger)count {
    _spectrumSubmitted=NO;
    if (_dust && !_dust.hidden) [_dust tickAt:time];
    unsigned n=(unsigned)self.barCount;
    if (!_drawBars || !n) return;
    if (n!=_lastCount) {
        if (CCPMBriefMove(_lastBarTime,time)) CCPMResizeEnvelope(_heights,_lastCount,n);
        else [self clearHeights];
        _lastCount=n;_dirtyPath=YES;
    }
    double dt=_lastBarTime?time-_lastBarTime:0;
    CCFX110 fx=_effect105?_fx110[_enlarged?1:0]:CCFXDefault110();
    CCPMInterval93 interval=CCPMIntervalFor93(dt*fx.speed);
    _lastBarTime=time;
    for (unsigned i=0;i<n;++i) {
        NSUInteger j=count==n?i:n>1 && count>1?i*(count-1)/(n-1):0;
        _heights[i]=CCPMBar93(_heights[i],levels && count?levels[j]:0,i,n,interval);
    }
    if (_effect105) {
        double input[96];
        for(unsigned i=0;i<n;i++) input[i]=levels && count?levels[n>1?i*(count-1)/(n-1):0]:0;
        CCBeatTimed110(&_beat105,input,n,dt,fx.speed);
    }
    if ((!_effect105 || (_effect105==5 && _beat105.kick<.01 && _beat105.snap<.01)) && !_dirtyPath && !CCPMVisibleBarsChanged80(_heights,_drawn,_limits,n,_paced?1./16:1./32)) return;
    CGMutablePathRef path=CGPathCreateMutable();
    if (!path) return;
    double width=_bandWidth106?:self.bounds.size.width;
    double x=(width-(6*n-3))*.5;
    if (_effect105 && fx.gain!=1) {
        // Only amplify the drawn copy. The next frame starts from raw levels.
        CCPulse105 beat=_beat105;
        double bars[96];
        CCAmplify110(&beat,bars,_heights,n,fx.gain);
        CCPath105(path,_effect105,&beat,bars,_limits,n,width,_paced);
    } else if (_effect105) CCPath105(path,_effect105,&_beat105,_heights,_limits,n,width,_paced);
    else for (unsigned i=0;i<n;i++) FMAppendBar(path,x+6*i,fmin(_heights[i],_limits[i]?:32));
    FMNoActions();
    if (fx.gain>1) {
        double h=CCPMLimit(_spectrumHeight,1,46)*fx.height/32.;
        _spectrum.affineTransform=CGAffineTransformMakeScale(fx.width,h*CCBeatHeight110(fx.gain,&_beat105));
    }
    if (_barGradient.hidden) {
        _bars.path=path;
        if (!_paced) _bars.shadowPath=path;
    }
    else _barMask.path=path;
    [CATransaction commit];
    CGPathRelease(path);
    _spectrumSubmitted=_barAlpha>0;
    memcpy(_drawn,_heights,n*sizeof(double));
    _dirtyPath=NO;
}
- (BOOL)dragging { return _seek.dragging; }
- (CGFloat)progress { return CCPMSeekPosition(&_seek); }
- (void)placeProgress {
    CGFloat end=self.progress*_rail.bounds.size.width;
    _played.frame=CGRectMake(0,0,end,_rail.bounds.size.height);
    _core.position=_halo.position=CGPointMake(end,_rail.position.y);
    _dust.emitterPosition=CGPointMake(end+FMMeteorInsetX,FMMeteorInsetY);
}
- (void)setProgress:(CGFloat)progress {
    double value=CCPMUnit(progress);
    if (_seek.current==value) return;
    _seek.current=value;
    FMNoActions(); [self placeProgress]; [CATransaction commit];
}
- (void)setSpectrumHeight:(CGFloat)height gap:(CGFloat)gap {
    if (_spectrumHeight==height && _spectrumGap==gap) return;
    _spectrumHeight=height; _spectrumGap=gap; [self setNeedsLayout];
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w=self.bounds.size.width, y=self.bounds.size.height*.5;
    CGFloat h=self.dragging?(_enlarged?12:10):(_enlarged?7:6);
    FMNoActions();
    _rail.bounds=CGRectMake(0,0,w,h);
    _rail.position=CGPointMake(w*.5,y);
    _rail.cornerRadius=h*.5;
    // The played container clips the full-width gradient, keeping the phase
    // independent of the position of the user's finger.
    _progressGradient.frame=_rail.bounds;
    if (_thumbDiameter) {
        CGFloat size=_thumbDiameter+(self.dragging?1:0);
        _core.bounds=CGRectMake(0,0,size,size);
        _halo.bounds=CGRectMake(0,0,size+4,size+4);
        _core.cornerRadius=size*.5; _halo.cornerRadius=size*.5+2;
    }
    if (_dust) {
        CGFloat oldWidth=_dust.bounds.size.width-2*FMMeteorInsetX;
        if (oldWidth>0 && w>0 && w!=oldWidth) [_dust translateTrail:(w-oldWidth)*self.progress];
        else if (oldWidth<=0 || w<=0) [_dust reset];
        _dust.frame=CGRectMake(-FMMeteorInsetX,y-FMMeteorInsetY,w+2*FMMeteorInsetX,FMMeteorHeight);
        _dust.dragging=self.dragging;
    }
    if (_spectrumEnabled) {
        double height=CCPMLimit(_spectrumHeight,1,46);
        _spectrum.bounds=CGRectMake(0,0,_bandWidth106?:w,32);
        CCFX110 fx=_effect105?_fx110[_enlarged?1:0]:CCFXDefault110();
        _spectrum.position=CGPointMake(w*.5+_bandOffset106+fx.x,y-_spectrumGap-height*.5+fx.y);
        _spectrum.affineTransform=CGAffineTransformMakeScale(fx.width,height*fx.height/32.*CCBeatHeight110(fx.gain,&_beat105));
        _bars.frame=_barGradient.frame=_barMask.frame=_spectrum.bounds;
        _dirtyPath=YES;
    }
    [self placeProgress];
    [CATransaction commit];
}
- (BOOL)pointInside:(CGPoint)p withEvent:(UIEvent *)e {
    if ([super pointInside:p withEvent:e]) return YES;
    if (!_thumbDiameter || self.hidden || !self.enabled) return NO;
    return hypot(p.x-_core.position.x,p.y-_core.position.y)<=_thumbDiameter*.5+1;
}
- (void)readTouch:(UITouch *)touch {
    BOOL moving=self.dragging;
    CGFloat last=self.progress;
    CCPMSeekMove(&_seek,[touch locationInView:self].x,self.bounds.size.width);
    FMNoActions();
    if (!moving) [_rail removeAnimationForKey:@"ccpm.elastic"];
    if (_custom && _motion && moving) {
        FMDragScale s=FMStretch(self.progress,last);
        _rail.transform=CATransform3DMakeScale(s.x,s.y,1);
    }
    [self placeProgress];
    [CATransaction commit];
    if (!moving) [self setNeedsLayout];
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}
- (void)releaseRail:(BOOL)animate {
    FMNoActions();
    CATransform3D start=(_rail.presentationLayer?:_rail).transform;
    _rail.transform=CATransform3DIdentity;
    [_rail removeAnimationForKey:@"ccpm.elastic"];
    if (_custom && animate && _motion && self.window) {
        // Include the height change in the spring. The model geometry is
        // already back at rest when the next gesture begins.
        start.m22*=(_enlarged?12./7.:10./6.);
        CASpringAnimation *spring=[CASpringAnimation animationWithKeyPath:@"transform"];
        spring.fromValue=[NSValue valueWithCATransform3D:start];
        spring.toValue=[NSValue valueWithCATransform3D:CATransform3DIdentity];
        spring.mass=.7; spring.stiffness=220; spring.damping=18;
        spring.duration=fmin(.42,spring.settlingDuration);
        [_rail addAnimation:spring forKey:@"ccpm.elastic"];
    }
    _dust.dragging=NO;
    [self placeProgress];
    [CATransaction commit];
    [self setNeedsLayout];
}
- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    if (!self.enabled) return NO;
    [self readTouch:touch]; return YES;
}
- (BOOL)continueTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    if (!self.dragging) return NO;
    [self readTouch:touch]; return YES;
}
- (void)endTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    if (!self.dragging) return;
    if (!self.enabled || !touch) { [self abortScrub]; return; }
    [self readTouch:touch];
    if (!CCPMSeekFinish(&_seek,true)) return;
    [self releaseRail:YES];
    [self sendActionsForControlEvents:UIControlEventEditingDidEnd];
}
- (void)abortScrub {
    if (!self.dragging) return;
    CCPMSeekFinish(&_seek,false);
    [self releaseRail:NO];
    // Refresh both labels immediately even when playback is paused.
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}
- (void)cancelTrackingWithEvent:(UIEvent *)event {
    [self abortScrub];
    [super cancelTrackingWithEvent:event];
}
- (void)adjust:(CGFloat)step {
    if (!self.enabled || self.dragging) return;
    self.progress+=step;
    [self sendActionsForControlEvents:UIControlEventEditingDidEnd];
}
- (void)accessibilityIncrement { [self adjust:.05]; }
- (void)accessibilityDecrement { [self adjust:-.05]; }
@end

