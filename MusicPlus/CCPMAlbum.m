#import "CCPMHealth78.h"
#import "CCPMVisualHealth77.h"
#import "CCPMHandoff77.h"
#import "AlbumInk103.h"
#import "CCPMSparkFit79.h"
// Album-only adaptation of the supplied FlexMusic R6 visualizer.
#import "CCPMAlbum.h"
#import <AVFoundation/AVFoundation.h>
#import "CCPMMeter.h"
#import "CCPMBarCanvas.h"
#import "AlbumSignal.h"
#import "CCPMPlayback.h"
#import "AlbumMath.h"
#import "CCPMMotion.h"
#import "Display93.h"
#import "CCPMRecovery74.h"
#import "CCPMContinuity.h"
#import "CCPMContinuity75.h"
#import "FMArtworkMath.h"
#import "AlbumMask.h"
#import <QuartzCore/QuartzCore.h>
#import "CCPMVisuals.h"
#import "CCPMTrack.h"
#import "Effect110.h"
static CALayer *FMArtworkMask(NSDictionary *p, CGRect bounds, UIImage *custom,CALayer *prior) {
    if (!FMFlag(p, @"ArtworkMaskEnabled", NO) ||
        (FMFlag(p,@"ArtworkMaskMode",NO) && CCPMArtToken(p[CCPMCover94]))) return nil;
    BOOL bitmap=FMNumber(p, @"ArtworkMaskMode", 0, 0, 1)==1 && custom.CGImage;
    BOOL reuse=prior && (bitmap?prior.contents!=nil:prior.sublayers.count==5);
    CALayer *mask=reuse?prior:[CALayer layer];
    if (reuse && CGRectEqualToRect(mask.frame,bounds) &&
        (!bitmap || mask.contents==(__bridge id)custom.CGImage)) return mask;
    mask.frame=bounds;
    if (bitmap) {
        mask.contents=(__bridge id)custom.CGImage;
        mask.contentsGravity=kCAGravityResize;
        mask.contentsScale=UIScreen.mainScreen.scale;
        return mask;
    }
    // 0x1b9bc: the first disc is filled, four translucent circles surround it.
    static const CGFloat rings[5][3] = {
        {.583, 0, 1}, {.6375, .0556, .8}, {.7525, .0602, .6},
        {.8733, .0623, .4}, {1, .0648, .2}
    };
    CGFloat radius = MIN(bounds.size.width, bounds.size.height) * .5;
    CGPoint center = CGPointMake(CGRectGetMidX(bounds), CGRectGetMidY(bounds));
    NSArray *parts=reuse ? mask.sublayers:nil;
    for (int i = 0; i < 5; ++i) {
        CAShapeLayer *part = reuse ? parts[i] : [CAShapeLayer layer];
        part.frame = bounds;
        part.path = [UIBezierPath bezierPathWithArcCenter:center radius:radius * rings[i][0]
                startAngle:0 endAngle:2 * M_PI clockwise:YES].CGPath;
        part.lineWidth = bounds.size.width * rings[i][1];
        if (!reuse) {
            UIColor *ink = [UIColor colorWithWhite:0 alpha:rings[i][2]];
            part.fillColor = i ? UIColor.clearColor.CGColor : ink.CGColor;
            part.strokeColor = i ? ink.CGColor : NULL;
            [mask addSublayer:part];
        }
    }
    return mask;
}
// Resolve the particle budget once per preference change. Both renderers
// must agree on which particles belong to the ring and which to the motif.
typedef struct { unsigned mode,outer,inner; } CCPMParticlePlan103;
static CCPMParticlePlan103 particlePlan103(NSDictionary *p,BOOL ring) {
    unsigned total=FMFlag(p,@"RhythmParticlesEnabled",NO)?
        (unsigned)lrint(FMNumber(p, @"RhythmParticleCount", 20, 0, 50)):0;
    unsigned mode=total?MBStyle(FMNumber(p,@"RhythmBarStyle",0,0,MBStoredMax+1)):MBNone;
    unsigned outer=CCPMOuterSparks(total,ring,mode!=MBNone);
    return (CCPMParticlePlan103){mode,outer,total-outer};
}

@interface CCPMSpokes : UIView
@property(nonatomic) CGRect artworkFrame;
@property(nonatomic) CGFloat normalizedCorner;
@property(nonatomic) CGFloat badgeSide;
@property(nonatomic) double barLevel;
@property(nonatomic) double sparkZoom110;
- (void)fitInk:(CCPMAlbumInk103)ink;
@property(nonatomic,readonly) unsigned submitted;
@property(nonatomic) CCPMSparkArea area;
- (void)setPaced:(BOOL)paced;
- (void)syncFlows;
- (void)checkActiveLayers;
- (void)applyParticleInk:(CCPMBarCanvas *)canvas;
- (void)configure:(NSDictionary *)prefs tint:(UIColor *)tint particles:(CCPMParticlePlan103)plan;
- (void)setPlaybackActive:(BOOL)active settle:(BOOL)settle artwork:(UIView *)artwork;
- (CGFloat)beat:(CGFloat)beat ringLevels:(const CGFloat *)ringLevels time:(CFTimeInterval)frameTime;
@end
#pragma mark - Album particles

static void FMPrepareParticle(FMRingParticle *p,CAShapeLayer *layer,BOOL paced) {
    // 0x33e58: triangle, diamond, circle, and four-point star.
    static const CGPoint points[][8] = {
        {{0,-3.8},{3.3,2.8},{-3.3,2.8}},
        {{0,-4},{3.1,0},{0,4},{-3.1,0}},
        {{0,0}},
        {{0,-4.6},{1.15,-1.15},{4.6,0},{1.15,1.15},
         {0,4.6},{-1.15,1.15},{-4.6,0},{-1.15,-1.15}}
    };
    static const unsigned lengths[] = {3,4,0,8};
    static const CGFloat strokes[] = {1.15,1.1,.7,.95};
    static UIBezierPath *paths[4];
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        for (unsigned s=0;s<4;++s) {
            if (s==2) paths[s]=[UIBezierPath bezierPathWithOvalInRect:CGRectMake(-2,-2,4,4)];
            else {
                paths[s]=[UIBezierPath bezierPath];
                [paths[s] moveToPoint:points[s][0]];
                for (unsigned j=1;j<lengths[s];++j) [paths[s] addLineToPoint:points[s][j]];
                [paths[s] closePath];
            }
        }
    });
    layer.lineWidth=strokes[p->style];
    layer.path=paths[p->style].CGPath;
    layer.shadowPath=layer.path;
    layer.shadowOpacity=paced?0:.34;
}

static UIColor *FMVisualColor(FMRGBA c) {
    return [UIColor colorWithRed:c.r green:c.g blue:c.b alpha:c.a];
}

static CAShapeLayer *FMNewStroke(CALayer *parent, CGFloat width) {
    CAShapeLayer *layer = [CAShapeLayer layer];
    layer.lineCap = kCALineCapRound;
    layer.lineWidth = width;
    layer.fillColor = nil;
    [parent addSublayer:layer];
    return layer;
}

static void FMFadeTo(CALayer *layer, float opacity, BOOL animated) {
    float initial = (layer.presentationLayer ?: layer).opacity;
    layer.opacity = opacity;
    [layer removeAnimationForKey:@"fm.fade"];
    if (!animated || initial == opacity) return;
    CABasicAnimation *fade = [CABasicAnimation animationWithKeyPath:@"opacity"];
    fade.fromValue = @(initial);
    fade.toValue = @(opacity);
    fade.duration = .22; // 0x2f3a8
    fade.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [layer addAnimation:fade forKey:@"fm.fade"];
}

static void FMPlayRelease(CALayer *layer, NSString *property, NSArray *values, unsigned stride) {
    if (values.count < 2) return;
    CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:property];
    a.values = values;
    a.duration = (values.count - 1) * stride / 60.;
    a.calculationMode = kCAAnimationLinear;
    [layer addAnimation:a forKey:[@"fm.release." stringByAppendingString:property]];
}

// Compare against the last *drawn* geometry, never the last sample. Slowly
// accumulating changes still reach the screen. The smoothing state is exact.
static const double FMRingThreshold = 1./4096.;

static int FMPathChanged(const double *values, const double *drawn, unsigned count, double threshold) {
    for (unsigned i = 0; i < count; ++i)
        if (fabs(values[i] - drawn[i]) >= threshold) return 1;
    return 0;
}
@implementation CCPMSpokes {
    CALayer *_album;
    CAGradientLayer *_ringFlowGradient;
    CAShapeLayer *_outerGlowLayer, *_softGlowLayer, *_coreLayer, *_ringFlowMask;
    NSMutableArray<CAShapeLayer *> *_particleLayers;
    FMRingParticle _particles[50];
    unsigned _sparkSerial;
    BOOL _paced;
    FMRGBA _sparkStart, _sparkEnd;
    CGFloat _spokeStart, _particleExtra, _previousLevel;
    double _radialReach, _peakScale;
    CFTimeInterval _lastSpark,_lastTint;
    BOOL _showRing, _showParticles, _scaleBeat, _modern, _showMusicBars;
    CAKeyframeAnimation *_ringFlow;
    BOOL _ringPathDirty, _sparkDirty, _paused;
    double _drawnRing[72], _drawnEnergy;
    NSInteger _particleMode;
    CGFloat _particleAlpha, _ringAlpha, _strength, _beatStrength;
    double _currentLevels[72];
    CFTimeInterval _lastFrame;
    FMBeatState _beat;
}

- (instancetype)init { return [self initWithFrame:CGRectZero]; }
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.userInteractionEnabled = NO;
        self.backgroundColor = UIColor.clearColor;
        self.clipsToBounds = NO;
        _modern = NSProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 17;
        _beat.scale = 1;
        _album = [CALayer layer];
        _album.bounds = CGRectMake(0,0,72,72);
        [self.layer addSublayer:_album];
        _outerGlowLayer = FMNewStroke(_album, 4.4);
        _outerGlowLayer.shadowOffset = CGSizeZero;
        _outerGlowLayer.shadowOpacity = .54;
        _outerGlowLayer.shadowRadius = 3.5;
        _softGlowLayer = FMNewStroke(_album, 2.);
        _coreLayer = FMNewStroke(_album, .85);
        _ringFlowGradient = [CAGradientLayer layer];
        _ringFlowGradient.frame = CGRectInset(_album.bounds, -36, -36);
        _ringFlowMask = FMNewStroke(nil, 2.3);
        _ringFlowMask.strokeColor = UIColor.blackColor.CGColor;
        _ringFlowMask.frame = CGRectOffset(_album.bounds, 36, 36);
        _ringFlowGradient.mask = _ringFlowMask;
        [_album addSublayer:_ringFlowGradient];
        _particleLayers = [NSMutableArray array];
        [self configure:@{} tint:UIColor.whiteColor particles:(CCPMParticlePlan103){0}];
        self.hidden = YES;
    }
    return self;
}

- (void)configure:(NSDictionary *)p tint:(UIColor *)tint particles:(CCPMParticlePlan103)plan {
    _ringPathDirty = YES;
    _showRing = FMFlag(p, @"RhythmRingEnabled", NO);
    _scaleBeat = FMFlag(p, @"AlbumBeatScaleEnabled", NO);
    _showMusicBars=plan.mode!=MBNone;
    unsigned limit=plan.outer;
    _showParticles=limit>0;
    _strength = FMNumber(p, @"RhythmRingStrength", 1, .3, 2.5);
    _beatStrength = FMNumber(p, @"AlbumBeatScaleStrength", 1, .3, 2.5);
    FMNoActions();
    NSInteger ring = lrint(1 + FMNumber(p, @"RhythmRingMode", 0, 0, 1));
    _ringAlpha = FMNumber(p, @"RhythmRingFollowAlpha", .88, .05, 1);
    _ringFlowGradient.opacity = _ringAlpha;
    _outerGlowLayer.hidden = _softGlowLayer.hidden = _coreLayer.hidden = !_showRing || ring == 2;
    _ringFlowGradient.hidden = !_showRing || ring != 2;
    if (_showRing && ring == 2) {
        _ringFlow = FMFlow(_ringFlowGradient, @"fm.album.flow",
               FMColor(p, @"RhythmRingGradientStartColor", @"#FFFFFF"),
               FMColor(p, @"RhythmRingGradientEndColor", @"#BFCDBA"), NO);
        // Span the 72 pt disc, keeping the extending bars inside the layer.
        _ringFlowGradient.startPoint = CGPointMake(36./144., .5);
        _ringFlowGradient.endPoint = CGPointMake(108./144., .5);
    } else {
        _ringFlow = nil;
        UIColor *base = ring == 1 && tint ? tint : CCColor(@"#BFCDBA",nil);
        UIColor *core = ring == 1 ? FMVisualColor(FMMix(FMComponents(base), FMComponents(UIColor.whiteColor), .58))
                                  : UIColor.whiteColor;
        _outerGlowLayer.strokeColor = [base colorWithAlphaComponent:.24].CGColor;
        _outerGlowLayer.shadowColor = base.CGColor;
        _softGlowLayer.strokeColor = [base colorWithAlphaComponent:.56].CGColor;
        _coreLayer.strokeColor = [core colorWithAlphaComponent:.92].CGColor;
    }

    _sparkDirty = YES;
    _particleMode = lrint(1 + FMNumber(p, @"RhythmParticleMode", 0, 0, 1));
    _particleAlpha = FMNumber(p, @"RhythmParticleAlpha", .82, .05, 1);
    if (_particleMode == 2) {
        _sparkStart = FMComponents(FMColor(p, @"RhythmParticleGradientStartColor", @"#FFFFFF"));
        _sparkEnd = FMComponents(FMColor(p, @"RhythmParticleGradientEndColor", @"#BFCDBA"));
    } else {
        UIColor *base = _particleMode && tint ? tint : CCColor(@"#BFCDBA",nil);
        _sparkStart = _sparkEnd = FMComponents(base);
    }
    if (!limit) _lastSpark=_previousLevel=0;
    while (_particleLayers.count > limit) {
        [_particleLayers.lastObject removeFromSuperlayer];
        [_particleLayers removeLastObject];
    }
    while (_particleLayers.count < limit) {
        CAShapeLayer *layer = FMNewStroke(_album, 1);
        layer.bounds=CGRectMake(-5,-5,10,10);
        layer.shadowOffset = CGSizeZero;
        layer.shadowRadius = 2.2;
        layer.shadowOpacity = _paced?0:.34;
        layer.opacity = 0;
        _particles[_particleLayers.count].life = 0;
        [_particleLayers addObject:layer];
    }
    [self layoutEffects];
    [CATransaction commit];
}

- (void)setPaced:(BOOL)paced {
    if (_paced==paced) return;
    _paced=paced;_sparkDirty=YES;
    FMNoActions();
    _outerGlowLayer.shadowOpacity=paced?0:.54;
    for (CALayer *layer in _particleLayers) layer.shadowOpacity=paced?0:.34;
    [CATransaction commit];
}
- (void)applyParticleInk:(CCPMBarCanvas *)canvas {
    FMRGBA rgb=_particleMode==2?FMMix(_sparkStart,_sparkEnd,.5+.5*sin(1.1*canvas->scene.time+.76*M_PI)):_sparkStart;
    canvas->particleInk=(MBColor){rgb.r,rgb.g,rgb.b};
    canvas->particleAlpha=_particleAlpha*rgb.a;
}
// Run only on the existing visible health tick. Reattach only layers we
// own. Never recreate the particle pool, or replace an intact animation.
- (void)checkActiveLayers {
    if (!self.window || self.hidden || _paused || (!_showRing && !_showParticles) ||
        CGRectIsEmpty(_artworkFrame)) return;
    // Use the configured ink, never a possibly stale layer.hidden flag,
    // to decide which paths and masks actually have to be visible.
    BOOL gradient=!!_ringFlow;
    BOOL repair=_album.superlayer!=self.layer || _album.hidden ||
        (_showRing && (_coreLayer.superlayer!=_album || _softGlowLayer.superlayer!=_album ||
            _outerGlowLayer.superlayer!=_album || _ringFlowGradient.superlayer!=_album ||
            _ringFlowGradient.mask!=_ringFlowMask ||
            _ringFlowGradient.hidden==gradient || _coreLayer.hidden!=gradient ||
            _softGlowLayer.hidden!=gradient || _outerGlowLayer.hidden!=gradient ||
            (gradient ? (!_ringFlowMask.path || _ringFlowMask.hidden) :
             (!_coreLayer.path || !_softGlowLayer.path || !_outerGlowLayer.path))));
    if (!repair) for (CALayer *layer in _particleLayers)
        if (layer.superlayer!=_album || layer.hidden) { repair=YES;break; }
    if (!repair) return;
    FMNoActions();
    if (_album.superlayer!=self.layer) [self.layer addSublayer:_album];
    for (CALayer *layer in @[_outerGlowLayer,_softGlowLayer,_coreLayer,_ringFlowGradient])
        if (layer.superlayer!=_album) [_album addSublayer:layer];
    if (_ringFlowGradient.mask!=_ringFlowMask) _ringFlowGradient.mask=_ringFlowMask;
    if (_showRing) {
        _outerGlowLayer.hidden=_softGlowLayer.hidden=_coreLayer.hidden=gradient;
        _ringFlowGradient.hidden=!gradient;
        _ringFlowMask.hidden=NO;
    }
    for (CALayer *layer in _particleLayers) {
        if (layer.superlayer!=_album) [_album addSublayer:layer];
        if (layer.hidden) layer.hidden=NO;
    }
    _ringPathDirty=YES;
    [self layoutEffects];
    [CATransaction commit];
}
- (void)syncFlows {
    BOOL active = !_paused && !self.hidden && self.window;
    FMSyncFlow(_ringFlowGradient, @"fm.album.flow", _ringFlow, active && !_album.hidden);
}
- (void)didMoveToWindow { [super didMoveToWindow]; [self syncFlows]; }
- (void)setHidden:(BOOL)hidden {
    if (self.hidden == hidden) return;
    [super setHidden:hidden];
    [self syncFlows];
    if (!hidden) return;
    _ringPathDirty = YES;
    // Never resume a paused display link with the previous track's beat.
    _beat = (FMBeatState){0,0,1};
    _lastFrame = _lastSpark = _previousLevel = 0;
    memset(_currentLevels, 0, sizeof(_currentLevels));
    memset(_particles, 0, sizeof(_particles));
    FMNoActions();
    for (CAShapeLayer *particle in _particleLayers) particle.opacity = 0;
    _outerGlowLayer.path = _softGlowLayer.path = _coreLayer.path = _ringFlowMask.path = nil;
    [CATransaction commit];
}
- (void)fitInk:(CCPMAlbumInk103)ink {
    if (_spokeStart!=ink.start || _radialReach!=ink.reach) _ringPathDirty=YES;
    _spokeStart=ink.start;
    _radialReach=ink.reach;
    _particleExtra=fmax(0,ink.progressOuter-32);
    _peakScale=ink.peak;
    if (!_scaleBeat) _beat=(FMBeatState){0,0,1};
    else _beat.scale=fmin(_beat.scale,_peakScale);
}
- (void)setArtworkFrame:(CGRect)frame {
    if (CGRectEqualToRect(_artworkFrame, frame)) return;
    _artworkFrame = frame;
    [self setNeedsLayout];
}
- (void)layoutSubviews {
    [super layoutSubviews];
    FMNoActions();
    [self layoutEffects];
    [CATransaction commit];
}
- (void)layoutEffects {
    _album.hidden = (!_showRing && !_showParticles) || CGRectIsEmpty(_artworkFrame);
    _album.position = CGPointMake(CGRectGetMidX(_artworkFrame), CGRectGetMidY(_artworkFrame));
    if (!CGRectIsEmpty(_artworkFrame)) {
        CGFloat base = _artworkFrame.size.width / 64. * (_paused || !_scaleBeat ? 1 : _beat.scale);
        _album.affineTransform = CGAffineTransformMakeScale(base, base);
    }
    _outerGlowLayer.frame = _softGlowLayer.frame = _coreLayer.frame = _album.bounds;
    [self syncFlows];
}
- (CGPathRef)newRingPath:(const double *)response CF_RETURNS_RETAINED {
    CGMutablePathRef path = CGPathCreateMutable();
    if (!path) return NULL;
    static CGPoint directions[72];
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        for (unsigned i = 0; i < 72; ++i) {
            CGFloat angle = i / 72. * 2 * M_PI - M_PI_2;
            directions[i] = CGPointMake(cos(angle), sin(angle));
        }
    });
    for (unsigned i = 0; i < 72; ++i) {
        CGFloat x = directions[i].x, y = directions[i].y;
        CGFloat end = CCPMTip76(_spokeStart,response[i],_strength,_radialReach);
        CGPathMoveToPoint(path, NULL, 36 + _spokeStart * x, 36 + _spokeStart * y);
        CGPathAddLineToPoint(path, NULL, 36 + end * x, 36 + end * y);
    }
    return path;
}

- (void)renderRing:(const double *)response energy:(CGFloat)energy {
    // Keep the envelope exact. Do not rebuild 72 spokes and three paths
    // for a change in glow alone. Compare with the last submitted path.
    double pixels=fmax(1.,_artworkFrame.size.width/64.*self.contentScaleFactor*
                      8.5*_strength*_radialReach*_beat.scale);
    double threshold=fmax(FMRingThreshold,(_paced?.16:.08)/pixels);
    BOOL shape=_ringPathDirty || FMPathChanged(response,_drawnRing,72,threshold);
    BOOL solid=_ringFlowGradient.hidden;
    if (shape) {
        CGPathRef path=[self newRingPath:response];
        if (!path) return;
        if (solid) _outerGlowLayer.path=_softGlowLayer.path=_coreLayer.path=path;
        else _ringFlowMask.path=path;
        CGPathRelease(path);
        memcpy(_drawnRing,response,sizeof(_drawnRing));
    }
    BOOL glowChanged=_ringPathDirty || fabs(energy-_drawnEnergy)>=1./512. || (!energy && _drawnEnergy);
    if (solid && glowChanged) {
        FMGlow glow=FMRingGlow(energy,_ringAlpha);
        if (_outerGlowLayer.opacity!=glow.outer) _outerGlowLayer.opacity=glow.outer;
        if (_softGlowLayer.opacity!=glow.soft) _softGlowLayer.opacity=glow.soft;
        if (_coreLayer.opacity!=glow.core) _coreLayer.opacity=glow.core;
    }
    if (_ringAlpha>0 && shape) _submitted|=CCPMPaintRing;
    if (!solid || glowChanged) _drawnEnergy=energy;
    _ringPathDirty=NO;
}

// Compute only the short tail at the moment playback stops. Core Animation
// runs it once, leaving a static ring. No display link or callbacks after pause.
- (void)releasePulse:(UIView *)artwork {
    NSArray<CAShapeLayer *> *strokes = _ringFlowGradient.hidden ?
        @[_outerGlowLayer, _softGlowLayer, _coreLayer] : @[_ringFlowMask];
    CGPathRef current = strokes.firstObject.path;
    BOOL ring = _showRing && current && _drawnEnergy > .0025;
    BOOL pulse = _scaleBeat && !FMAtRest(0, _beat.scale);
    if (!ring && !pulse) return;
    NSMutableArray *paths = ring ? [NSMutableArray arrayWithObject:(__bridge id)current] : nil;
    BOOL glow = ring && _ringFlowGradient.hidden;
    NSMutableArray *outer = glow ? [NSMutableArray arrayWithObject:@(_outerGlowLayer.opacity)] : nil;
    NSMutableArray *soft = glow ? [NSMutableArray arrayWithObject:@(_softGlowLayer.opacity)] : nil;
    NSMutableArray *core = glow ? [NSMutableArray arrayWithObject:@(_coreLayer.opacity)] : nil;
    NSMutableArray *scales = pulse ? [NSMutableArray arrayWithObject:
        [NSValue valueWithCATransform3D:CATransform3DMakeScale(_beat.scale, _beat.scale, 1)]] : nil;
    static const double silence[72] = {0};
    double response[72];
    unsigned stride=_paced?4:2;
    for (unsigned i = 0; i < FMReleaseFrameLimit; ++i) {
        double energy = ring ? FMRingEnvelope(_currentLevels, silence, response) : 0;
        double scale = pulse ? FMReleaseBeat(&_beat) : 1;
        if ((i+1)%stride && !FMAtRest(energy,scale)) continue;
        if (ring) {
            CGPathRef path = [self newRingPath:response];
            if (path) [paths addObject:CFBridgingRelease(path)];
        }
        if (glow) {
            FMGlow g = FMRingGlow(energy, _ringAlpha);
            [outer addObject:@(g.outer)];
            [soft addObject:@(g.soft)];
            [core addObject:@(g.core)];
        }
        if (pulse) [scales addObject:[NSValue valueWithCATransform3D:CATransform3DMakeScale(scale,scale,1)]];
        if (FMAtRest(energy, scale)) break;
    }
    if (ring) for (CAShapeLayer *stroke in strokes) FMPlayRelease(stroke, @"path", paths,stride);
    if (glow) {
        FMPlayRelease(_outerGlowLayer, @"opacity", outer,stride);
        FMPlayRelease(_softGlowLayer, @"opacity", soft,stride);
        FMPlayRelease(_coreLayer, @"opacity", core,stride);
    }
    if (pulse) {
        // The spinning artwork layer has speed zero on pause. Its stationary
        // parent can finish the pulse without advancing the rotation phase.
        FMPlayRelease(artwork.superview.layer, @"sublayerTransform", scales,stride);
        // The parent animation already scales its entire subtree, including the ring.
    }
}

- (void)setPlaybackActive:(BOOL)active settle:(BOOL)settle artwork:(UIView *)artwork {
    BOOL paused = !active && settle;
    BOOL hide = !active && !paused;
    if (self.hidden == hide && _paused == paused && !(!hide && _showRing && _ringPathDirty)) return;
    BOOL animated = self.window && !hide && !UIAccessibilityIsReduceMotionEnabled();
    BOOL finish = paused && !_paused && !self.hidden && animated;
    FMNoActions();
    if (_paused) {
        [artwork.superview.layer removeAnimationForKey:@"fm.release.sublayerTransform"];
        [_album removeAnimationForKey:@"fm.release.sublayerTransform"];
        for (CALayer *layer in @[_ringFlowMask, _outerGlowLayer, _softGlowLayer, _coreLayer]) {
            [layer removeAnimationForKey:@"fm.release.path"];
            [layer removeAnimationForKey:@"fm.release.opacity"];
        }
        for (CALayer *layer in _particleLayers) [layer removeAnimationForKey:@"fm.fade"];
    }
    _paused = paused;
    self.hidden = hide;
    [self layoutEffects];
    // Layout may change radial reach or ink on several consecutive
    // passes. Keep the live path until the next display tick consumes
    // the dirty flag, instead of inserting a zero pulse on each pass.
    if (active && _showRing && _ringPathDirty && !CCPMBriefMove(_lastFrame,CACurrentMediaTime())) {
        static const double initial[72]={0};
        [self renderRing:initial energy:0];
    }
    if (paused) {
        if (finish) [self releasePulse:artwork];
        for (CALayer *layer in _particleLayers)
            if (layer.opacity > 0) FMFadeTo(layer, 0, finish);
        _beat = (FMBeatState){0,0,1};
        _lastFrame = _lastSpark = _previousLevel = 0;
        memset(_currentLevels, 0, sizeof(_currentLevels));
        memset(_particles, 0, sizeof(_particles));
        if (_showRing) {
            static const double resting[72] = {0};
            [self renderRing:resting energy:0];
        }
        _ringPathDirty = NO;
        [self layoutEffects];
    }
    [CATransaction commit];
}

- (void)renderParticles:(CGFloat)energy delta:(CGFloat)dt time:(CFTimeInterval)now {
    unsigned spawn=CCPMSparkBudget((unsigned)_particleLayers.count,energy,_previousLevel,
                                    now-_lastSpark,!_lastSpark);
    _previousLevel=energy;
    BOOL tint=CCPMParticleTint78(_sparkDirty,_particleMode==2,_paced,_lastTint,now);
    if (tint) _lastTint=now;
    UIColor *spark = nil, *stroke = nil, *dot = nil;
    NSUInteger limit = _particleLayers.count;
    double unit=_artworkFrame.size.width/64.*_beat.scale;
    for (NSUInteger i = 0; i < limit; ++i) {
        FMRingParticle *p = &_particles[i];
        BOOL wasLive=p->life>0;
        if (!wasLive && !spawn) continue;
        double fade=wasLive?CCPMStepFit79(p,dt,_area,unit,_badgeSide):0;
        if (!spawn && wasLive && fade<=0 && CCPMRefill80(_particles,(unsigned)limit,energy,now-_lastSpark))
            spawn=1;
        BOOL fresh=fade<=0 && spawn;
        if (fresh) {
            CCPMNewSpark(p,++_sparkSerial,energy,FMRandomUnit(),FMRandomUnit(),FMRandomUnit(),arc4random_uniform(4));
            fade=CCPMStartFit79(p,dt,_area,unit,_badgeSide,_normalizedCorner,_particleExtra,
                               _showRing?_drawnRing:NULL,_spokeStart,_strength,_radialReach,limit==1);
            --spawn;
            _lastSpark=now;
        }
        if (fade<=0) {
            if (wasLive) _particleLayers[i].opacity=0;
            continue;
        }
        CAShapeLayer *layer = _particleLayers[i];
        if (fresh) FMPrepareParticle(p,layer,_paced);
        CGFloat scale=(.79+.31*(1-p->life/p->maxLife))*_sparkZoom110;
        float opacity=(float)(_particleAlpha*fade);
        if (layer.opacity!=opacity) layer.opacity=opacity;
        if (_particleAlpha>0) _submitted|=CCPMPaintSpark;
        if (fresh || tint) {
            if (!spark) {
                CGFloat t = _particleMode == 2 ? .5 + .5 * sin(1.1 * now + 2 * M_PI * .38) : 0;
                spark = FMVisualColor(FMMix(_sparkStart, _sparkEnd, t));
                CGFloat alpha = CGColorGetAlpha(spark.CGColor);
                stroke = [spark colorWithAlphaComponent:.9 * alpha];
                dot = [spark colorWithAlphaComponent:.82 * alpha];
            }
            layer.strokeColor = stroke.CGColor;
            layer.fillColor = p->style == 2 ? dot.CGColor : nil;
            if (!_paced) layer.shadowColor = spark.CGColor;
        }
        layer.position = CGPointMake(36 + p->dx * p->radius, 36 + p->dy * p->radius);
        layer.affineTransform = CGAffineTransformScale(CGAffineTransformMakeRotation(p->rotation), scale, scale);
    }
    _sparkDirty = NO;
}

- (CGFloat)beat:(CGFloat)beat ringLevels:(const CGFloat *)ringLevels time:(CFTimeInterval)frameTime {
    _submitted=0;
    if (_paused || self.hidden || !self.window) { _lastFrame = 0; return 1; }
    CFTimeInterval now = frameTime;
    CGFloat dt = _lastFrame ? fmin(.064, fmax(0, now - _lastFrame)) : 1. / 60.;
    _lastFrame = now;
    FMNoActions();
    double response[72], energy = 0;
    CCPMInterval93 interval=CCPMIntervalFor93(dt);
    unsigned steps=interval.count;
    double fraction=interval.fraction;
    _barLevel=0;
    if (ringLevels && !CGRectIsEmpty(_artworkFrame) && (_showRing || _showParticles || _showMusicBars || (_scaleBeat && !_modern))) {
        if (fraction<1) {
            for (unsigned i=1;i<steps;i++) {
                energy=FMAdvanceRing84(_currentLevels,ringLevels,NULL,fraction);
                if (_scaleBeat && !_modern) FMBeatStep84(&_beat,energy,_beatStrength,fraction);
            }
            energy=_showRing?FMRingEnvelope84(_currentLevels,ringLevels,response,fraction):
                             FMAdvanceRing84(_currentLevels,ringLevels,NULL,fraction);
            if (_scaleBeat && !_modern) FMBeatStep84(&_beat,energy,_beatStrength,fraction);
        } else energy=FMRenderRing80(_currentLevels,ringLevels,_showRing?response:NULL,steps,
                              (_scaleBeat && !_modern)?&_beat:NULL,_beatStrength);
        if (_showRing) [self renderRing:response energy:energy];
        if (_showMusicBars || _showParticles) {
            double level=CCPMParticleLevel(energy,CCPMPeak(ringLevels,72));
            if (_showMusicBars) _barLevel=level;
            if (_showParticles) [self renderParticles:level delta:dt time:now];
        }
    }
    if (!_scaleBeat) _beat=(FMBeatState){0,0,1};
    else if (_modern) for (unsigned k=0;k<steps;++k) FMBeatStep84(&_beat,beat,_beatStrength,fraction);
    _beat.scale=fmin(_beat.scale,_peakScale);
    CGFloat albumScale = _artworkFrame.size.width / 64. * _beat.scale;
    if (albumScale > 0 && (_showRing || _showParticles) && _album.affineTransform.a != albumScale)
        _album.affineTransform = CGAffineTransformMakeScale(albumScale, albumScale);
    [CATransaction commit];
    return _beat.scale;
}
@end

// A weak display-link target lets the CC host discard a panel without dismissal.
@interface CCPMAlbumClock : NSObject
@property(nonatomic,weak) CCPMAlbum *owner;
- (void)step:(CADisplayLink *)link;
@end
static NSUInteger listeners;
@implementation CCPMAlbum {
    CCPMSpokes *_effects;
    CCPMBarCanvas *_barFront,*_barRear;
    CAGradientLayer *_barHalo;
    CCPMParticlePlan103 _plan;
    double _orbitRate94,_orbitPhase94,_twinPhase100,_mysticGain101;
    CGFloat _barUnit,_lastRoom;
    CAShapeLayer *_back,*_front;
    NSDictionary *_prefs;
    UIImage *_custom;
    NSString *_token;
    BOOL _loadingMask;
    NSUInteger _maskGeneration;
    __weak UIImage *_lastImage;
    CADisplayLink *_link;
    CGFloat _angle,_speed,_width,_strength,_zoomStrength;
    CFTimeInterval _spinStart;
    double _spinSpeed;
    unsigned _spinRate,_spinMinimum114;
    BOOL _ring,_progress,_zoom,_particles,_spin,_listening,_dirty,_large,_visible,_playing;
    CFTimeInterval _lastTick,_linkStart,_lastPaint,_lastRear;
    BOOL _deferRear;
    BOOL _pacedDrawing,_movingWindow,_resizingPanel,_recording,_warmSheet;
    CFTimeInterval _detachedAt;
    NSUInteger _windowRevision;
    double _lastListenerCheck;
    unsigned _targetRate;
    CCPMRenderBudget _budget;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self=[super initWithFrame:frame])) return nil;
    _effects=[CCPMSpokes new];
    _effects.userInteractionEnabled=NO;
    [self addSubview:_effects];
    _imageView=[UIImageView new];
    [self addSubview:_imageView];
    _back=FMNewStroke(self.layer,1); _front=FMNewStroke(self.layer,1);
    _front.strokeEnd=0; _back.hidden=_front.hidden=YES;
    _dirty=YES;
    NSNotificationCenter *nc=NSNotificationCenter.defaultCenter;
    for (NSString *key in @[NSProcessInfoPowerStateDidChangeNotification,NSProcessInfoThermalStateDidChangeNotification,UIScreenCapturedDidChangeNotification,UIApplicationDidBecomeActiveNotification,UIAccessibilityReduceMotionStatusDidChangeNotification,AVAudioSessionRouteChangeNotification,AVAudioSessionMediaServicesWereResetNotification])
        [nc addObserver:self selector:@selector(powerChanged:) name:key object:nil];
    return self;
}
- (void)powerChanged:(NSNotification *)note {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self powerChanged:note]; });
        return;
    }
    BOOL capture=[note.name isEqual:UIScreenCapturedDidChangeNotification];
    BOOL reset=[note.name isEqual:AVAudioSessionMediaServicesWereResetNotification];
    BOOL route=[note.name isEqual:AVAudioSessionRouteChangeNotification];
    [self synchronize];
    if (_visible && self.window && !self.hidden) {
        if (capture && _listening) {
            __weak typeof(self) weakSelf=self;
            CADisplayLink *current=_link;
            CFTimeInterval start=CACurrentMediaTime();
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,300*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
                typeof(self) v=weakSelf;
                if (!v || !v->_visible || !v.window || !v->_listening || v.hidden || v->_link!=current) return;
                if (v->_lastTick<start) {
                    [current invalidate]; v->_link=nil;v->_lastTick=v->_lastPaint=0;
                    [v synchronize];
                    [v.track restoreVisibleEffects];
                    [[CCPMMeter shared] recheckSource:NO];
                }
            });
        }
        if (_listening && (capture || reset || route || [note.name isEqual:UIApplicationDidBecomeActiveNotification]))
            [[CCPMMeter shared] recheckSource:reset];
        [self checkVisibleClock];
        [_effects syncFlows];
        [self.track restoreVisibleEffects];
    }
}
- (BOOL)roundArtwork {return _spin || _ring || _plan.mode!=MBNone;}
- (double)rimMargin {
    double zoom=fmin(.22,.095*_zoomStrength);
    return zoom+(_progress?(_width+.75)*(1+zoom)/32.:0);
}
- (void)configure:(NSDictionary *)settings {
    NSDictionary *p=[settings[CCMaster] boolValue]?settings:@{};
    if ([_prefs isEqual:p] && (!_token || _custom || _loadingMask)) return;
    _prefs=p; _dirty=YES;
    _ring=FMFlag(p,@"RhythmRingEnabled",NO);
    _progress=FMFlag(p,@"ArtworkProgressRingEnabled",NO);
    _zoom=FMFlag(p,@"AlbumBeatScaleEnabled",NO);
    _zoomStrength=_zoom?FMNumber(p,@"AlbumBeatScaleStrength",1,.3,2.5):0;
    _plan=particlePlan103(p,_ring);
    _particles=_plan.outer || _plan.inner;
    _orbitRate94=(FMFlag(p,@"OrbitReverse",NO)?-MBTau:MBTau)/FMNumber(p,@"OrbitSeconds",30,10,120);
    if (_plan.mode==MBMystic) _mysticGain101=FMNumber(p,@"MysticGain101",125,50,200)*.01;
    _spin=FMFlag(p,@"RotateArtwork",NO);
    _width=FMNumber(p,@"ArtworkRingWidth", 3, .05, 10);
    _strength=FMNumber(p,@"RhythmRingStrength",1,.3,2.5);
    _speed=FMNumber(p,@"RotationSpeed",1,.2,5);
    NSString *token=!CCPMArtToken(p[CCPMCover94]) && FMFlag(p,@"ArtworkMaskEnabled",NO) && FMFlag(p,@"ArtworkMaskMode",NO)?
        CCPMArtToken(p[@"ccbMusicArtworkMaskMaterial"]):nil;
    // A file can be temporarily unreadable, e.g. during an unlock.
    // Retry on the next presentation, never on a display-link tick.
    BOOL changed=(_token!=token && ![_token isEqual:token]);
    if (changed || (token && !_custom && !_loadingMask)) {
        NSUInteger generation=++_maskGeneration;
        _loadingMask=token!=nil;
        _token=token; _custom=nil;
        if (token) {
            __weak typeof(self) weakSelf=self;
            dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY,0),^{
                NSData *data=[NSData dataWithContentsOfURL:CCPMMaskURL(token)];
                UIImage *image=data.length?[UIImage imageWithData:data]:nil;
                dispatch_async(dispatch_get_main_queue(),^{
                    CCPMAlbum *owner=weakSelf;
                    if (!owner || owner->_maskGeneration!=generation || ![owner->_token isEqual:token]) return;
                    owner->_loadingMask=NO;
                    owner->_custom=image.CGImage ? image : nil;
                    if (!owner->_custom || !owner->_visible) { owner->_dirty=YES; return; }
                    FMNoActions();
                    owner->_imageView.layer.mask=FMArtworkMask(owner->_prefs,owner->_imageView.bounds,image,owner->_imageView.layer.mask);
                    [CATransaction commit];
                });
            });
        }
    }
}
- (void)clearBars {
    if (!_barFront) return;
    _barFront.hidden=YES; _barRear.hidden=YES;
    FMNoActions();_barHalo.opacity=0;[CATransaction commit];
    _barFront->opacity=0;
    MBReset(&_barFront->scene,_plan.mode,_plan.inner);
    _barFront->scene.compact=_ring;
}
- (void)layoutBars:(CGFloat)size {
    CCFXRange110 r=CCZoomRange110;
    double zoom=CCNumber(_prefs[CCZoomKey110(MBStored(_plan.mode),_large)],r.base,r.low,r.high)/100.;
    // In particles-only mode, resize the glyphs without changing trajectories.
    _effects.sparkZoom110=_plan.mode?1:zoom;
    if (!_plan.mode) {
        [_barFront removeFromSuperview];_barFront=nil;
        [_barRear removeFromSuperview];_barRear=nil;
        [_barHalo removeFromSuperlayer];_barHalo=nil;
        _barUnit=0;
        return;
    }
    if (!_barFront) {
        _barHalo=[CAGradientLayer layer];
        _barHalo.type=kCAGradientLayerRadial;
        _barHalo.startPoint=CGPointMake(.5,.5);
        _barHalo.endPoint=CGPointMake(1,1);
        _barHalo.locations=@[@0,@.55,@1];
        _barHalo.opacity=0;
        [self.layer insertSublayer:_barHalo atIndex:0];
        _barFront=[[CCPMBarCanvas alloc] initWithFrame:CGRectZero];
        [self insertSubview:_barFront aboveSubview:_imageView];
    }
    if (MBUsesOrbit(_plan.mode) && !_barRear) {
        _barRear=[[CCPMBarCanvas alloc] initWithFrame:CGRectZero];
        _barRear.front=_barFront;
        [self insertSubview:_barRear belowSubview:_imageView];
    } else if (!MBUsesOrbit(_plan.mode) && _barRear) {
        [_barRear removeFromSuperview];_barRear=nil;
    }
    // The motif can extend over the rim on a tight tile. Its canvas
    // and its bass pulse never resize the underlying image.
    double motif=MBDisc(size,size,fmax(1,_lastRoom-1),_plan.mode,_zoom);
    CCZoom110 z=CCZoomFit110(zoom,_lastRoom);
    _barUnit=motif*z.canvas/(2*MBRadius(_plan.mode));
    MBColor tint=MBPalette(_plan.mode,.5);
    UIColor *halo=[UIColor colorWithRed:tint.r green:tint.g blue:tint.b alpha:1];
    _barHalo.colors=@[(__bridge id)halo.CGColor,(__bridge id)[halo colorWithAlphaComponent:.48].CGColor,
                      (__bridge id)[halo colorWithAlphaComponent:0].CGColor];
    // The artwork and the effect have independent bounds. Reserve a margin
    // for the outermost stroke, including while a beat animates the cover.
    CGFloat side=ceil(2*_lastRoom*z.canvas);
    _barFront->room=fmax(1,_lastRoom-1)*z.canvas;
    CGAffineTransform transform=CGAffineTransformMakeScale(z.transform,z.transform);
    _barFront.transform=transform;
    _barRear.transform=transform;
    _barHalo.affineTransform=transform;
    _barHalo.bounds=CGRectMake(0,0,side,side);
    _barHalo.position=_imageView.center;
    _barFront.bounds=CGRectMake(0,0,side,side);
    _barFront.center=_imageView.center;
    _barRear.bounds=_barFront.bounds;
    _barRear.center=_imageView.center;
    if (_barFront->scene.compact!=_ring || _barFront->scene.mode!=_plan.mode || _barFront->scene.limit!=_plan.inner)
        [self clearBars];
}
- (void)updateBars:(double)dt pulse:(CGFloat)pulse meter:(CCPMMeter *)meter {
    if (!_barFront || !_plan.mode || _barFront->scene.mode!=_plan.mode) return;
    // This request also keeps the measured 48-band feed subscribed.
    MBInput input;
    [meter copyBarInput:&input];
    double level=_effects.barLevel;
    if (level<=0 && _barFront.hidden) return;
    _barFront->opacity=level>0?1:fmax(0,_barFront->opacity-6*dt);
    if (!_barFront->opacity) { [self clearBars];return; }
    if (_plan.mode==MBMystic) {
        _barFront->scene.mystic.gain=_mysticGain101;
        MBMysticMove101(&_barFront->scene,_orbitRate94,dt,UIAccessibilityIsReduceMotionEnabled());
    }
    MBUpdate(&_barFront->scene,&input,dt,level);
    if (_plan.mode==MBOrbit || _plan.mode==MBTwinOrbit) {
        double *phase=_plan.mode==MBTwinOrbit?&_twinPhase100:&_orbitPhase94;
        if (!UIAccessibilityIsReduceMotionEnabled()) *phase=MBOrbitAdvance94(*phase,_orbitRate94,dt);
        _barFront->scene.phase=*phase;
        _barFront->scene.reverse100=_orbitRate94<0;
    }
    _barFront->scene.light=_pacedDrawing || _warmSheet || ceil(2*_lastRoom)<120;
    [_effects applyParticleInk:_barFront];
    double barPulse=(!_zoom && !_ring)?1.+.056*_barFront->scene.bass:pulse;
    _barFront->magnification=_barUnit*barPulse;
    FMNoActions();
    _barHalo.opacity=_barFront->opacity*(.18+.31*_barFront->scene.energy);
    [CATransaction commit];
    _barFront.hidden=NO;
    _barRear.hidden=NO;
    [_barFront setNeedsDisplay];
    if (!_deferRear) [_barRear setNeedsDisplay];
}
- (void)displayAt:(CGPoint)center side:(CGFloat)side room:(CGFloat)room
         expanded:(BOOL)large visible:(BOOL)visible playing:(BOOL)playing {
    _visible=visible; _playing=playing;
    if (!visible || side<=0) { [self stop];return; }
    _effects.area=_sparkArea;
    _effects.badgeSide=large?side:0;
    self.center=center;
    self.bounds=CGRectMake(0,0,side,side);
    if (_lastImage!=_imageView.image) {
        // A new thumbnail for the current song only refreshes its colors.
        _lastImage=_imageView.image; _dirty=YES;
    }
    if (_dirty || _lastRoom!=room || large!=_large || _imageView.bounds.size.width!=side) {
        FMNoActions();
        NSDictionary *p=_prefs;
        _large=large; _lastRoom=room;
        _imageView.bounds=self.bounds;
        _imageView.center=CGPointMake(side/2,side/2);
        [self layoutBars:side];
        _effects.frame=self.bounds;
        _effects.artworkFrame=self.bounds;
        if (_dirty) {
            BOOL follow=(_ring && !FMFlag(p,@"RhythmRingMode",NO)) ||
                        (_particles && !FMFlag(p,@"RhythmParticleMode",NO));
            [_effects configure:p tint:follow?FMArtworkColor(_lastImage,FMSpectrumTint):nil particles:_plan];
            _dirty=NO;
        }
        CCPMAlbumInk103 ink=CCPMFitInk103(side,room,_ring,_progress,_width,_strength,_zoomStrength);
        [_effects fitInk:ink];
        _effects.layer.zPosition=(_ring && ink.start<32)?1:0;
        if (!_zoom) [self.layer removeAnimationForKey:@"fm.release.sublayerTransform"];
        CGFloat radius=large?side*.18:fmin(14,side*.225);
        if (p[@"ccbMusicArtworkCornerEnabled"] || p[@"ccbMusicArtworkCornerRadius"])
            radius=FMFlag(p,@"ArtworkCornerEnabled",YES)?FMNumber(p,@"ArtworkCornerRadius",14,0,30):0;
        BOOL circle=self.roundArtwork;
        radius=circle?side/2:fmin(side/2,radius);
        _imageView.layer.cornerRadius=radius;
        _effects.normalizedCorner=radius*64./side;
        CALayer *mask=FMArtworkMask(p,_imageView.bounds,_custom,_imageView.layer.mask);
        if (mask!=_imageView.layer.mask) _imageView.layer.mask=mask;
        if (!_progress) {
            _front.hidden=_back.hidden=YES;
        } else {
            UIColor *color=FMColor(p,@"ArtworkRingColor",@"#BFCDBA");
            _front.strokeColor=color.CGColor;
            _back.strokeColor=[color colorWithAlphaComponent:.22*CGColorGetAlpha(color.CGColor)].CGColor;
            CGFloat width=_width*side/64;
            CGFloat r=ink.progressOuter*side/64-width/2;
            CGRect rect=CGRectInset(self.bounds,side/2-r,side/2-r);
            UIBezierPath *path=circle || radius>=side/2?
                [UIBezierPath bezierPathWithArcCenter:_imageView.center radius:r startAngle:-M_PI_2 endAngle:3*M_PI_2 clockwise:YES]:
                [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:CCPMLimit(radius+r-side/2,0,r)];
            for (CAShapeLayer *stroke in @[_front,_back]) {
                stroke.bounds=self.bounds;stroke.position=_imageView.center;
                stroke.lineWidth=width;stroke.hidden=NO;stroke.path=path.CGPath;
            }
        }
        [CATransaction commit];
    }
    [self synchronize];
}
// The compositor rotates the cover even when a display callback is late.
// The model holds the phase at the start of this run. Beat scaling stays
// independent because the animation adds only a rotation component.
- (void)syncSpin:(BOOL)run rate:(unsigned)rate {
    CALayer *layer=_imageView.layer;
    NSString *key=@"ccpm.cover.rotation93";
    if (run && _spinRate && _spinRate==rate && _spinSpeed==_speed &&
        _spinMinimum114==CCPMinimum114(rate,_recording) &&
        [layer animationForKey:key]) return;
    if (!run && !_spinRate && !_angle && _imageView.transform.b==0 && _imageView.transform.a>=0) return;
    double local=[layer convertTime:CACurrentMediaTime() fromLayer:nil];
    if (_spinRate) _angle=CCPMSpinPhase93(_angle,local-_spinStart,_spinSpeed);
    _spinRate=0;
    if (!_spin || UIAccessibilityIsReduceMotionEnabled()) _angle=0;
    FMNoActions();
    [layer removeAnimationForKey:key];
    CGAffineTransform t=_imageView.transform;
    CGFloat scale=hypot(t.a,t.b);
    _imageView.transform=CGAffineTransformScale(CGAffineTransformMakeRotation(_angle),scale,scale);
    if (run && rate) {
        _spinStart=local; _spinSpeed=_speed; _spinRate=rate;
        CABasicAnimation *turn=[CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
        turn.additive=YES;
        turn.fromValue=@0;turn.toValue=@(2*M_PI);
        turn.beginTime=local;turn.duration=18./fmax(.2,_speed);
        turn.repeatCount=HUGE_VALF;
        turn.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
        _spinMinimum114=CCPMinimum114(rate,_recording);
        turn.preferredFrameRateRange=CAFrameRateRangeMake(_spinMinimum114,rate,rate);
        [layer addAnimation:turn forKey:key];
    }
    [CATransaction commit];
}
- (void)resetSong {
    // Use the same song identity as the seek bar, even for shared artwork.
    [self syncSpin:NO rate:0];
    _angle=0;
    [self syncSpin:_spin && _playing && _visible && self.window && !self.hidden &&
         !UIAccessibilityIsReduceMotionEnabled() rate:_targetRate];
    _effects.hidden=YES;
    if (_barFront) [self clearBars];
}
- (void)progress:(double)value {
    if (!_progress || _front.strokeEnd==FMUnit(value)) return;
    FMNoActions();_front.strokeEnd=FMUnit(value);[CATransaction commit];
}
- (void)listen:(BOOL)active {
    if (_listening==active) return;
    _listening=active;
    if (active) { if (++listeners==1) [[CCPMMeter shared] setActive:YES]; }
    else if (listeners && --listeners==0) [[CCPMMeter shared] setActive:NO];
}
- (void)applyScale:(CGFloat)scale {
    CGAffineTransform cover=CGAffineTransformScale(CGAffineTransformMakeRotation(_angle),scale,scale);
    if (!CGAffineTransformEqualToTransform(_imageView.transform,cover)) _imageView.transform=cover;
    if (_progress) {
        CGAffineTransform ring=CGAffineTransformMakeScale(scale,scale);
        if (!CGAffineTransformEqualToTransform(_front.affineTransform,ring)) _front.affineTransform=ring;
        if (!CGAffineTransformEqualToTransform(_back.affineTransform,ring)) _back.affineTransform=ring;
    }
}
- (void)synchronize {
    BOOL motion=!UIAccessibilityIsReduceMotionEnabled();
    BOOL present=_visible && self.window && !self.hidden;
    BOOL active=present && _playing && motion;
    CCPMTrack *track=self.track;
    [track setPresented:present playing:_playing motion:motion];
    BOOL albumAudio=_ring || _particles || _zoom;
    BOOL audio=albumAudio || track.spectrumEnabled;
    NSProcessInfo *info=NSProcessInfo.processInfo;
    if (self.window) _recording=self.window.screen.isCaptured;
    unsigned fps=CCPDisplay84((int)self.window.screen.maximumFramesPerSecond,info.lowPowerModeEnabled,
                                info.thermalState>=NSProcessInfoThermalStateSerious);
    _warmSheet=_recording && _large && info.thermalState>=NSProcessInfoThermalStateFair;
    if (_targetRate!=fps || !active) _budget=(CCPMRenderBudget){0};
    _targetRate=fps;
    BOOL paced=_recording || info.lowPowerModeEnabled || fps<60;
    BOOL lightweight=paced || _budget.reduced;
    _pacedDrawing=paced;
    [_effects setPaced:lightweight];
    [track setPaced:lightweight];
    if (active && audio) {
        [[CCPMMeter shared] setCaptured:_recording];
        [[CCPMMeter shared] setPaced:info.lowPowerModeEnabled || fps<60];
    }
    if (_barFront && present) {
        CGFloat scale=self.window.screen.scale;
        if (paced) scale=fmin(2.,scale);
        if (_barFront.contentScaleFactor!=scale) _barFront.contentScaleFactor=scale;
        if (_barRear && _barRear.contentScaleFactor!=scale) _barRear.contentScaleFactor=scale;
    }
    // Leave the existing lease intact during a brief UIKit window move.
    // The display link is still stopped immediately and a real close wins.
    BOOL hold=_movingWindow && _listening && _visible && !self.window && !self.hidden &&
              _playing && motion && audio;
    [self listen:(active && audio) || hold];
    // setHidden: clears every particle and the 72-bin envelope. Keep the
    // model across a brief window handoff while the display link is off.
    if (!hold)
        [_effects setPlaybackActive:active && albumAudio settle:present && _ring && !active artwork:_imageView];
    if (!_listening && _barFront && !_barFront.hidden) [self clearBars];
    [self syncSpin:active && _spin rate:fps];
    if (!hold && (!active || !_zoom)) {
        FMNoActions(); [self applyScale:1];[CATransaction commit];
    }
    if (active && (audio || track.particlesEnabled)) {
        if (!_link) {
            CCPMAlbumClock *clock=[CCPMAlbumClock new];clock.owner=self;
            _linkStart=CACurrentMediaTime();
            _link=[CADisplayLink displayLinkWithTarget:clock selector:@selector(step:)];
            [_link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
        }
        CAFrameRateRange range=CAFrameRateRangeMake(CCPMinimum114(fps,_recording),fps,fps);
        if (!CAFrameRateRangeIsEqualToRange(_link.preferredFrameRateRange,range))
            _link.preferredFrameRateRange=range;
    } else { [_link invalidate]; _link=nil;_lastTick=_linkStart=_lastPaint=_lastRear=0; }
}
- (void)beginPanelResize {
    _resizingPanel=YES;
}
- (void)endPanelResize {
    _resizingPanel=NO;
    if (!_visible || !self.window || self.hidden || !_playing) return;
    [self checkVisibleClock];
    if (_listening) {
        [_effects checkActiveLayers];
        [[CCPMMeter shared] recheckSource:NO];
    }
    [self.track restoreVisibleEffects];
    [self.track checkVisibleFlows];
}
- (void)checkVisibleClock {
    if (!_visible || !self.window || self.hidden) return;
    if ((self.player && _playing!=self.player.playing) || _recording!=self.window.screen.isCaptured) {
        if (self.player) _playing=self.player.playing;
        [self synchronize];
    }
    if (!_playing || UIAccessibilityIsReduceMotionEnabled()) return;
    if ((_ring || _particles || _zoom || self.track.spectrumEnabled) && !_listening)
        [self synchronize];
    // Reuse the playback poll, never run a permanent hidden watchdog.
    if (_spin && ![_imageView.layer animationForKey:@"ccpm.cover.rotation93"])
        [self syncSpin:YES rate:_targetRate];
    if (CCPMMissedClock(_link!=nil,_lastTick?:_linkStart,CACurrentMediaTime())) {
        [_link invalidate]; _link=nil; _lastTick=_lastPaint=0;
    }
    CCPMTrack *track=self.track;
    if ((!_link || _link.paused) && (_listening || track.particlesEnabled ||
                                      _ring || _particles || _zoom || track.spectrumEnabled)) {
        [_link invalidate]; _link=nil;
        [self synchronize];
        [track restoreVisibleEffects];
        if (_listening) [[CCPMMeter shared] recheckSource:NO];
    }
    if (!_link || CACurrentMediaTime()-_lastListenerCheck>.75) {
        [_effects syncFlows];
        [track checkVisibleFlows];
    }
}
- (void)step:(CADisplayLink *)link {
    if (!self.window || !_visible || self.hidden) { [self synchronize];return; }
    double now=CACurrentMediaTime();
    if (link!=_link) return;
    double frame=CCPMDisplayTime(link.targetTimestamp,link.timestamp,now,_lastPaint);
    double dt=CCPMDisplayDelta(frame,_lastPaint);
    _lastTick=now;
    if (_lastPaint && frame<=_lastPaint && _lastPaint-frame<.2) return;
    _lastPaint=frame;
    BOOL priorTight=_budget.reduced;
    BOOL tight=CCPMTightFrame(&_budget,dt,_targetRate,link.targetTimestamp-now);
    // On sustained missed deadlines drop shadows and reduce overdraw.
    // Restore only after the existing hysteresis window is healthy again.
    if (priorTight!=tight && !_pacedDrawing) {
        [_effects setPaced:tight];
        [self.track setPaced:tight];
    }
    _deferRear=_barRear && !_barRear.hidden &&
        (CCPMDeferPaint(_pacedDrawing,now,link.targetTimestamp,_lastRear) ||
         ((_warmSheet || tight) && _lastRear>0 && now>=_lastRear && now-_lastRear<.060));
    if (!_deferRear) _lastRear=now;
    // Heal detached flow layers even on hosts where the playback
    // notification path went quiet. Use the one existing visible link.
    if (frame-_lastListenerCheck>=.75) {
        _lastListenerCheck=frame;
        if (_listening && (_ring || _particles || _zoom)) {
            if (_effects.hidden) [_effects setPlaybackActive:YES settle:NO artwork:_imageView];
            [_effects checkActiveLayers];
        }
        [_effects syncFlows];[self.track checkVisibleFlows];
    }
    CGFloat pulse=1;
    CCPMTrack *track=self.track;
    NSUInteger count=track.barCount;
    CGFloat levels[96]={0};
    CCPMMeter *meter=nil;
    if (_listening) {
        CGFloat samples[72]={0};
        meter=[CCPMMeter shared];
        CGFloat beat=[meter copyRingLevels:samples count:72];
        if (_ring || _particles || _zoom) pulse=[_effects beat:beat ringLevels:samples time:frame];
        if (_plan.mode) [self updateBars:dt pulse:pulse meter:meter];
        if (count) {
            [meter copySpectrum:levels count:count albumBars:_plan.mode!=0];
        }
    }
    if (count || track.particlesEnabled) [track stepAt:frame levels:levels count:count];
    if (meter) {
        unsigned expected=(_ring?CCPMPaintRing:0)|(_particles?CCPMPaintSpark:0)|
                          (track.spectrumEnabled?CCPMPaintSpectrum:0);
        unsigned painted=(_ring || _particles)?_effects.submitted:0;
        if (_plan.mode && _barFront && !_barFront.hidden && _effects.barLevel>0)
            painted|=CCPMPaintSpark;
        if (count && track.spectrumSubmitted) painted|=CCPMPaintSpectrum;
        [meter noteDrawing:painted expected:expected expanded:_large];
    }
    if (_zoom) { FMNoActions();[self applyScale:pulse];[CATransaction commit]; }
}
- (void)setHidden:(BOOL)hidden {
    if (self.hidden==hidden) return;
    [super setHidden:hidden];
    if (_visible) [self synchronize];
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    BOOL returning=_movingWindow && self.window!=nil;
    if (returning && !CCPMBriefMove(_detachedAt,CACurrentMediaTime())) {
        _effects.hidden=YES;
        if (_barFront && !_barFront.hidden) [self clearBars];
    }
    if (!_movingWindow && !self.window) _detachedAt=CACurrentMediaTime();
    NSUInteger ticket=++_windowRevision;
    _movingWindow=!self.window && _visible && _listening && _playing && !self.hidden;
    if (_movingWindow) {
        __weak typeof(self) weakSelf=self;
        unsigned grace=CCPMMoveGraceMS(_recording,_resizingPanel);
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)grace*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
            CCPMAlbum *v=weakSelf;
            if (v && ticket==v->_windowRevision && !v.window) {
                v->_movingWindow=NO;[v synchronize];
            }
        });
    }
    [self synchronize];
    if (returning && _listening) {
        [_effects checkActiveLayers];
        [self.track checkVisibleFlows];
        [[CCPMMeter shared] recheckSource:NO];
    }
}
- (void)stop {
    ++_windowRevision;_movingWindow=_resizingPanel=NO;_visible=NO;
    [self synchronize];
}
- (void)dealloc { [_link invalidate]; [self listen:NO]; }
@end
@implementation CCPMAlbumClock
- (void)step:(CADisplayLink *)link { [self.owner step:link]; }
@end
