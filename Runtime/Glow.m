#import "GlowPatterns.h"
#import "GlowCell56.h"
#import <objc/runtime.h>

@interface CCPGlowTrack : NSObject
@property(nonatomic,strong) NSArray *points,*edges,*trails;
@property(nonatomic,strong) UIImage *spark;
@property(nonatomic) CFTimeInterval period;
@end
@implementation CCPGlowTrack
@end

@interface CCPInnerGlow : NSObject
@property(nonatomic,strong) CALayer *crop;
@property(nonatomic,weak) CALayer *wheel;
@property(nonatomic) CCGShapeID geometry;
@property(nonatomic) BOOL hasFade,paused;
@end
@implementation CCPInnerGlow
@end
static char glowKey;

// The white comet is rasterized once per geometry.
static UIImage *sparkImage(double radius,CGFloat scale) {
    CGFloat side=ceil((radius+11)*2);
    UIGraphicsImageRendererFormat *format=[UIGraphicsImageRendererFormat preferredFormat];
    format.opaque=NO; format.scale=scale;
    UIGraphicsImageRenderer *r=[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(side,side) format:format];
    return [r imageWithActions:^(UIGraphicsImageRendererContext *ctx){
        CGContextRef c=ctx.CGContext;
        CGPoint o=CGPointMake(side*.5,side*.5);
        CGFloat colors[]={1,1,1,1, 1,1,1,1, .40,.68,1,.76, .78,.88,1,.23, .94,.97,1,0};
        CGFloat stops[]={0,2*(radius-.23)/side,2*(radius+.48)/side,.60,1};
        CGColorSpaceRef space=CGColorSpaceCreateDeviceRGB();
        CGGradientRef gradient=CGGradientCreateWithColorComponents(space,colors,stops,5);
        if (gradient) {
            CGContextDrawRadialGradient(c,gradient,o,0,o,side*.5,0);
            CGGradientRelease(gradient);
        }
        CGColorSpaceRelease(space);
        // A soft pearl core has no opaque contour on a light slider.
    }];
}
// Fixed path topology lets Core Animation interpolate even across the
// loop seam. A tapered translucent wake runs underneath a fine white core.
static id ribbon(CCGTrack p,double phase,BOOL glow) {
    int steps=CCGTailSteps(p,CCGTrail(p));
    CGPoint poly[2*(CCGMaxTail+1)];
    for (int j=0;j<=steps;j++) {
        double f=(double)j/steps;
        CCGPoint a=CCGAt(p,phase-f*CCGTrail(p)*(glow?1.:.89));
        double half=CCGTailWidth(p,f,glow);
        poly[j]=CGPointMake(a.x+a.nx*half,a.y+a.ny*half);
        poly[2*steps+1-j]=CGPointMake(a.x-a.nx*half,a.y-a.ny*half);
    }
    CGMutablePathRef path=CGPathCreateMutable();
    CGPathAddLines(path,NULL,poly,2*(steps+1));
    CGPathCloseSubpath(path);
    return CFBridgingRelease(path);
}
static NSCache *whiteTracks;
void CCPGlowDropCaches(void) {
    if (!NSThread.isMainThread) return;
    [whiteTracks removeAllObjects];CCGDropPatternCaches();CCGDropContourCache();
}
static CCPGlowTrack *trackFor(NSString *key,CCGTrack p,CGFloat scale) {
    if (!whiteTracks) { whiteTracks=[NSCache new];whiteTracks.countLimit=18;whiteTracks.totalCostLimit=6*1024*1024; }
    NSCache *cache=whiteTracks;
    CCPGlowTrack *track=[cache objectForKey:key];
    if (track) return track;
    track=[CCPGlowTrack new];
    int n=p.samples;
    NSMutableArray *positions=[NSMutableArray arrayWithCapacity:n+1];
    NSMutableArray *edges=[NSMutableArray arrayWithCapacity:n+1],*trails=[NSMutableArray arrayWithCapacity:n+1];
    for (int i=0;i<n;i++) {
        double u=(double)i/p.samples;
        CCGPoint point=CCGAt(p,u);
        [positions addObject:[NSValue valueWithCGPoint:CGPointMake(point.x,point.y)]];
        BOOL opposite=!(n&1) && i>=n/2;
        id edge=opposite?CCGHalfTurn119(p,edges[i-n/2]):nil;
        id trail=opposite?CCGHalfTurn119(p,trails[i-n/2]):nil;
        [edges addObject:edge ?: ribbon(p,u,NO)];
        [trails addObject:trail ?: ribbon(p,u,YES)];
    }
    [positions addObject:positions.firstObject];
    [edges addObject:edges.firstObject];
    [trails addObject:trails.firstObject];
    track.points=positions; track.edges=edges; track.trails=trails;
    track.period=CCGLap(p,CCGWhite);track.spark=sparkImage(p.dot,scale);
    [cache setObject:track forKey:key cost:(NSUInteger)(p.samples+1)*(80*CCGTailSteps(p,CCGTrail(p))+480)+36000];
    return track;
}
static void animate(CALayer *layer,NSString *property,NSArray *values,double period,CFTimeInterval start) {
    CAKeyframeAnimation *a=[CAKeyframeAnimation animationWithKeyPath:property];
    a.values=values;a.duration=period;a.repeatCount=HUGE_VALF;a.beginTime=start;
    a.calculationMode=kCAAnimationLinear;
    a.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
    [layer addAnimation:a forKey:@"CCPInnerMotion"];
}
// A native border is drawn inside its own bounds. The outside edge, curve
// and radius are identical to those of the clipping surface at all levels.
void CCGNativeRim(CALayer *parent,CALayer *surface,CGFloat width,UIColor *color,CGFloat scale) {
    CALayer *rim=[CALayer layer];
    rim.frame=surface.bounds;rim.cornerCurve=surface.cornerCurve;
    rim.cornerRadius=surface.cornerRadius;rim.contentsScale=scale;
    rim.borderColor=color.CGColor;rim.borderWidth=MAX(1.,round(width*scale))/scale;
    [parent addSublayer:rim];
}
// Gate the outside clip. Internal paths, emitter clocks and animation
// phases survive partial drags and cancellations without being rebuilt.
void CCGSetPresentation(UIView *view,double target,double seconds) {
    CCPInnerGlow *item=objc_getAssociatedObject(view,&glowKey);
    CALayer *layer=item.crop;
    if (!layer) return;
    // A zero target must never animate even when resume/fade-in is
    // requested at the same time as a dismissal.
    if (target<=0 || item.paused) seconds=0;
    // A native endpoint owns the clip immediately, even if an older
    // fallback fade happens to have the same model-layer destination.
    if (layer.opacity==(float)target && (!item.hasFade || seconds>0)) return;
    float previous=layer.opacity;
    if (seconds>0) {
        CALayer *visible=layer.presentationLayer;
        if (visible) previous=visible.opacity;
    }
    if (item.hasFade) {
        [layer removeAnimationForKey:@"CCPVisibility"];
        item.hasFade=NO;
    }
    layer.opacity=(float)target;
    // A zero-visibility interactive hold can last indefinitely.
    // Hide the whole branch until the finger reverses direction.
    BOOL hiding=target<=0 && seconds<=0;
    if (layer.hidden!=hiding) layer.hidden=hiding;
    if (seconds>0 && fabs(previous-target)>.001) {
        CABasicAnimation *fade=[CABasicAnimation animationWithKeyPath:@"opacity"];
        fade.fromValue=@(previous);fade.toValue=@(target);
        fade.duration=seconds;
        fade.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        [layer addAnimation:fade forKey:@"CCPVisibility"];
        item.hasFade=YES;
    }
}
// Suspend only the private decoration. Never change the clock on
// Apple's button, the video, the input layer, or the panel controller.
// On recovery rejoin the shared clock, including all three grouped rows.
void CCGSetThermal(UIView *view,BOOL hot,CFTimeInterval now) {
    CCPInnerGlow *item=objc_getAssociatedObject(view,&glowKey);
    CALayer *layer=item.crop;
    if (!layer || item.paused==hot) return;
    if (hot) {
        CFTimeInterval local=[layer convertTime:now fromLayer:nil];
        if (!isfinite(local)) return;
        if (item.hasFade) {
            [layer removeAnimationForKey:@"CCPVisibility"];item.hasFade=NO;
        }
        layer.speed=0;layer.timeOffset=local;
    } else {
        layer.timeOffset=0;layer.speed=1;
    }
    item.paused=hot;
}
// Only the colour gradient is sampled at a different density during
// capture. Retain all native-scale masks, path geometry and clock phases.
void CCGCaptureChanged(UIView *view,BOOL captured) {
    CCPInnerGlow *item=objc_getAssociatedObject(view,&glowKey);
    CALayer *wheel=item.wheel;
    if (!wheel) return;
    CGFloat desired=CCGWheelScale55(wheel.bounds.size.width,item.geometry.scale,captured);
    if (fabs(wheel.rasterizationScale-desired)>.00001)
        wheel.rasterizationScale=desired;
}
void CCGRemove(UIView *view) {
    if (!view) return;
    CCPInnerGlow *old=objc_getAssociatedObject(view,&glowKey);
    if (!old) return;
    [old.crop removeFromSuperlayer];
    objc_setAssociatedObject(view,&glowKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
BOOL CCGAttach(UIView *view,CGRect b,CGSize full,CGFloat top,CGFloat radius,int level,double phase,BOOL continuous,int style) {
    if (!view || !NSThread.isMainThread) return NO;

    if (!view.window || !isfinite(b.size.width) || !isfinite(b.size.height) || CGRectIsEmpty(b) || !isfinite(top) || top<0 || !isfinite(phase) ||
        fabs(b.size.width-full.width)>1 || top+b.size.height>full.height+1 ||
        !isfinite(full.width)||!isfinite(full.height)||!isfinite(b.origin.x)||!isfinite(b.origin.y)||!isfinite(radius)) { CCGRemove(view);return NO; }
    CGFloat scale=view.window.screen.scale ?: 2;
    radius=MIN(MAX(0,radius),MIN(full.width,full.height)/2);
    if (!CGRectContainsRect(CGRectInset(view.bounds,-.015,-.015),b)) {CCGRemove(view);return NO;}
    style=CCGStyleID(style);
    CCGShapeID geometry={full.width,full.height,b.size.width,b.size.height,top,radius,scale,phase,level,style,continuous};
    CCPInnerGlow *old=objc_getAssociatedObject(view,&glowKey);
    if (old && old.crop.superlayer==view.layer && CCGReusable56(old.geometry,geometry)) {
        // Reuse the local dimensions for accepted subpixel noise. A
        // changed origin still moves the clip. Real resizes rebuild below.
        CGRect previous=old.crop.frame;
        if (fabs(previous.origin.x-b.origin.x)>1./(256.*scale) ||
            fabs(previous.origin.y-b.origin.y)>1./(256.*scale)) {
            [CATransaction begin];[CATransaction setDisableActions:YES];
            old.crop.frame=b;
            [CATransaction commit];
        }
        return NO;
    }
    NSString *key=[NSString stringWithFormat:@"%.3f/%.3f/%.3f/%d/%.2f/%d/%d",
        full.width,full.height,radius,level,scale,continuous,style];
    CCGTrack path=CCGFit(full.width,full.height,radius,level,scale);
    if (!path.samples) {CCGRemove(view);return NO;}
    CCGArc sampled;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    if(continuous && style!=CCGAudi) CCGResolveContour(&path,&sampled);
    CCGRemove(view);
    CCPInnerGlow *item=[CCPInnerGlow new];item.geometry=geometry;
    CALayer *crop=[CALayer layer];crop.name=@"CCPInnerGlowClip";crop.frame=b;
    crop.hidden=YES;crop.opacity=0;crop.contentsScale=scale;crop.masksToBounds=YES;crop.zPosition=100;item.crop=crop;
    [view.layer addSublayer:crop];
    // Only a slice of a grouped perimeter needs a second clipping layer.
    CALayer *surface=crop;
    if (CCGNeedsSlice(geometry)) {
        surface=[CALayer layer];
        surface.frame=CGRectMake((b.size.width-full.width)*.5,-top,full.width,full.height);
        surface.contentsScale=scale;
        [crop addSublayer:surface];
    }
    surface.cornerRadius=radius;surface.cornerCurve=continuous?kCACornerCurveContinuous:kCACornerCurveCircular;
    surface.masksToBounds=YES;
    CFTimeInterval period=CCGLap(path,style),now=CACurrentMediaTime();
    CFTimeInterval start=[surface convertTime:now fromLayer:nil]-fmod(now+phase*period,period)-period;
    if (style!=CCGWhite) {
        BOOL wheel=style==CCGAudi || style==CCGAurora;
        item.wheel=CCGMountPattern(surface,path,style,scale,start,key,wheel && view.window.screen.isCaptured);
    } else {
        CCPGlowTrack *track=trackFor(key,path,scale);
        CCGNativeRim(surface,surface,MAX(1./scale,round(path.width*.60*scale)/scale),
                     [UIColor colorWithRed:.76 green:.89 blue:1 alpha:.32],scale);
        CAReplicatorLayer *copies=[CAReplicatorLayer layer];copies.frame=surface.bounds;
        copies.instanceCount=3;copies.instanceDelay=track.period/6.;copies.instanceAlphaOffset=-.105;
        [surface addSublayer:copies];
        CALayer *comet=[CALayer layer];comet.frame=copies.bounds;[copies addSublayer:comet];
        for (int i=0;i<2;i++) {
            CAShapeLayer *line=[CAShapeLayer layer];line.frame=comet.bounds;
            line.fillColor=i?[UIColor colorWithWhite:1 alpha:.99].CGColor:
                [UIColor colorWithRed:.39 green:.68 blue:1 alpha:.65].CGColor;
            line.contentsScale=scale;
            NSArray *values=i?track.edges:track.trails;
            line.path=(__bridge CGPathRef)values.firstObject;[comet addSublayer:line];
            animate(line,@"path",values,track.period,start);
        }
        CALayer *spark=[CALayer layer];spark.bounds=(CGRect){CGPointZero,track.spark.size};
        spark.contents=(__bridge id)track.spark.CGImage;spark.contentsScale=scale;
        spark.position=[track.points.firstObject CGPointValue];[comet addSublayer:spark];
        animate(spark,@"position",track.points,track.period,start);
    }
    objc_setAssociatedObject(view,&glowKey,item,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [CATransaction commit];
    return YES;
}
