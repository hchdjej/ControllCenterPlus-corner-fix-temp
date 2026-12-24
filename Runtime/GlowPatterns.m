#import "GlowPatterns.h"
#import "GlowCell56.h"

// All layers are children of the clipped full-size surface. Timelines are
// expressed in its local time, including when three views share one outline.
typedef struct { CCGTrack p; CGFloat scale; double start,period; } Pattern;
static UIColor *ink(unsigned rgb,CGFloat a) {
    return [UIColor colorWithRed:(rgb>>16)/255. green:((rgb>>8)&255)/255.
                           blue:(rgb&255)/255. alpha:a];
}
static void loop(CALayer *layer,NSString *property,NSArray *values,Pattern t) {
    CAKeyframeAnimation *a=[CAKeyframeAnimation animationWithKeyPath:property];
    a.values=values;a.duration=t.period;a.beginTime=t.start;a.repeatCount=HUGE_VALF;
    a.calculationMode=kCAAnimationLinear;
    a.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
    [layer addAnimation:a forKey:property];
}
static CAShapeLayer *stroke(CALayer *parent,Pattern t,CGPathRef path,UIColor *color,CGFloat width) {
    CAShapeLayer *s=[CAShapeLayer layer];s.frame=parent.bounds;s.contentsScale=t.scale;
    s.fillColor=nil;s.path=path;s.lineCap=kCALineCapRound;s.lineJoin=kCALineJoinRound;
    s.strokeColor=color.CGColor;s.lineWidth=width;[parent addSublayer:s];return s;
}
static CGPoint xy(CCGPoint a) {return CGPointMake(a.x,a.y);}
static UIBezierPath *perimeter(CCGTrack p) {
    UIBezierPath *path=[UIBezierPath bezierPath];
    int n=2*p.samples;
    for(int i=0;i<n;i++) {
        CGPoint pt=xy(CCGAt(p,(double)i/n));
        if(!i)[path moveToPoint:pt];else [path addLineToPoint:pt];
    }
    [path closePath];return path;
}
static void baseLine(CALayer *parent,Pattern t,unsigned rgb,double opacity) {
    CCGNativeRim(parent,parent,t.p.width+1.35,ink(rgb,opacity*.22),t.scale);
    CCGNativeRim(parent,parent,t.p.width*.80,ink(rgb,opacity),t.scale);
}

static NSCache *patterns,*waves;
void CCGDropPatternCaches(void) {
    [patterns removeAllObjects];[waves removeAllObjects];
}
// Reuse immutable vector paths for identical tiles. Values are geometry only,
// so each layer can run at its own phase without creating another path set.
typedef NS_ENUM(int, Sequence) { RibbonA, RibbonB, Tail, ShortTail, Haze, ShortHaze, Glimmer, Orbit, Blossom };
static NSArray *frames(NSString *key,CCGTrack p,Sequence kind) {
    NSCache *cache=patterns;
    if (!cache) { patterns=cache=[NSCache new];cache.totalCostLimit=9*1024*1024;cache.countLimit=40; }
    NSString *name=[key stringByAppendingFormat:@"/%d",kind];
    NSArray *hit=[cache objectForKey:name];if (hit) return hit;
    BOOL wave=kind==RibbonA||kind==RibbonB;
    BOOL fast=kind==ShortTail||kind==ShortHaze;
    double trail=CCGWakeLength(p,fast||kind==Glimmer);
    int layer=kind==Glimmer?2:(kind==Haze||kind==ShortHaze)?0:1;
    int count=wave?64:p.samples;
    int steps=wave?MAX(128,p.samples):(kind>=Tail && kind<=Glimmer)?CCGTailSteps(p,trail):0;
    NSMutableArray *values=[NSMutableArray arrayWithCapacity:count+1];
    double origin=CCGCenter(p);
    CCGArc storage;
    double margin=kind==Blossom?CCGFlowerClearance(p):CCGStarClearance(p);
    CCGTrack anchor=wave?p:CCGInnerTrack(p,margin,&storage);
    // A wave only offsets the same contour along its normals. Do not
    // resample the entire curve 64 times. Allocate only on a cache miss.
    __attribute__((objc_precise_lifetime)) NSMutableData *positions=wave?[NSMutableData dataWithLength:(steps+1)*sizeof(CCGPoint)]:nil;
    CCGPoint *base=positions.mutableBytes;
    if (base) for (int j=0;j<=steps;j++) base[j]=CCGAt(p,(double)j/steps);
    for (int i=0;i<count;i++) {
        double f=(double)i/count;
        if (!steps) {
            [values addObject:[NSValue valueWithCGPoint:xy(CCGAt(anchor,CCGCenter(anchor)+f))]];
            continue;
        }
        // Wave displacement depends on absolute phase. Keep its own samples.
        if (!wave && !(count&1) && i>=count/2) {
            id other=CCGHalfTurn119(p,values[i-count/2]);
            if (other) { [values addObject:other];continue; }
        }
        CGPoint points[CCGMaxFrames+1];
        int total=steps+1;
        for (int j=0;j<=steps;j++) {
            double u=(double)j/steps;
            if (wave) {
                CCGPoint a=base?base[j]:CCGAt(p,u);
                points[j]=xy(CCGShiftFrom(p,a,CCGWave(u,f,kind==RibbonB)));
            } else {
                CCGPoint a=CCGAt(p,origin+f-u*trail);
                double r=CCGWakeHalf(p,u,fast,layer);
                if(j==0) {
                    // Bridge the inner star to the luminous edge, also on
                    // small-radius tiles where the two centre lines differ.
                    CCGPoint head=CCGAt(anchor,CCGCenter(anchor)+f);
                    points[0]=CGPointMake(a.x+r*a.nx,a.y+r*a.ny);
                    points[2*steps+1]=CGPointMake(head.x-r*.30*head.nx,head.y-r*.30*head.ny);
                    total=2*(steps+1);continue;
                }
                total=2*(steps+1);
                points[j]=CGPointMake(a.x+r*a.nx,a.y+r*a.ny);
                points[total-j-1]=CGPointMake(a.x-r*a.nx,a.y-r*a.ny);
            }
        }
        CGMutablePathRef path=CGPathCreateMutable();
        CGPathAddLines(path,NULL,points,total);
        CGPathCloseSubpath(path);
        [values addObject:CFBridgingRelease(path)];
    }
    [values addObject:values.firstObject];
    NSUInteger bytes=(count+1)*(steps?(steps*(wave?20:40)+160):48);
    [cache setObject:values forKey:name cost:bytes];
    return values;
}
static void pathLoop(CAShapeLayer *s,NSArray *paths,Pattern t) {
    s.path=(__bridge CGPathRef)paths.firstObject;
    loop(s,@"path",paths,t);
}

// The colour wheel turns in a normalised square, then scales to fill the
// tile. This keeps the short sides colourful even on a 4-by-1 module.
static CALayer *wheel(CALayer *surface,Pattern t,int style,NSString *key,BOOL captured) {
    CCGTrack p=t.p;
    BOOL aurora=style==CCGAurora;
    // pathLoop installs the model path. Share both arrays for this
    // mount instead of computing an unused outline and probing six times.
    NSArray *primary=aurora?frames(key,p,RibbonA):nil;
    NSArray *secondary=aurora?frames(key,p,RibbonB):nil;
    CALayer *paint=[CALayer layer];paint.frame=surface.bounds;[surface addSublayer:paint];
    CALayer *mask=[CALayer layer];mask.frame=paint.bounds;paint.mask=mask;
    mask.contentsScale=t.scale;paint.contentsScale=t.scale;
    if (aurora) CCGNativeRim(mask,surface,MAX(1./t.scale,.62*p.width),ink(0xffffff,.56),t.scale);
    for (int j=aurora?1:0;j<5;j++) {
        double alpha=(double[]){.045,.088,.152,.265,1.}[j];
        double width=p.width+(double[]){8.,5.2,3.,1.35,0.}[j];
        if (!aurora) {
            CCGNativeRim(mask,surface,(p.width+width)*.5,ink(0xffffff,alpha),t.scale);
        } else {
            CAShapeLayer *line=stroke(mask,t,NULL,ink(0xffffff,alpha),width*.78);
            pathLoop(line,primary,t);
        }
    }
    if (aurora) {
        CAShapeLayer *b=stroke(mask,t,NULL,ink(0xffffff,.78),p.width*.54);
        pathLoop(b,secondary,t);
    }
    CGFloat edge=MAX(p.w,p.h);
    CALayer *carrier=[CALayer layer];carrier.bounds=CGRectMake(0,0,edge,edge);
    carrier.position=CGPointMake(p.w/2,p.h/2);
    carrier.affineTransform=CGAffineTransformMakeScale(p.w/edge,p.h/edge);
    [paint addSublayer:carrier];
    CAGradientLayer *g=[CAGradientLayer layer];
    g.frame=CGRectInset(carrier.bounds,-edge*.22,-edge*.22);
    g.contentsScale=t.scale;g.type=kCAGradientLayerConic;g.startPoint=CGPointMake(.5,.5);g.endPoint=CGPointMake(1,.5);
    // Cache the flat colour field separately. The mask, glints, wave
    // paths and rim geometry keep the original resolution. Never flatten
    // a moving mask or the live module behind the effect.
    g.shouldRasterize=YES;
    g.rasterizationScale=CCGWheelScale55(g.bounds.size.width,t.scale,captured);
    if (!aurora) {
        mask.shouldRasterize=YES;
        mask.rasterizationScale=t.scale;
    }
    static NSArray *palettes[2];
    if (!palettes[aurora]) {
        NSArray *palette=aurora?
            @[@0x31ffc5,@0x78fff4,@0x51aeff,@0x9365ff,@0xebc1ff,@0x63cec7,
              @0x31ffc5,@0x78fff4,@0x51aeff,@0x9365ff,@0xebc1ff,@0x63cec7,@0x31ffc5]:
            @[@0xff375f,@0xff8c26,@0xffea52,@0x32fa91,@0x36efff,@0x5276ff,@0xdb49ff,@0xff375f];
        NSMutableArray *colors=[NSMutableArray arrayWithCapacity:palette.count];
        for (NSNumber *n in palette) [colors addObject:(id)ink(n.unsignedIntValue,1).CGColor];
        palettes[aurora]=[colors copy];
    }
    g.colors=palettes[aurora];[carrier addSublayer:g];
    // Exact linear spin without constructing 49 boxed angles per host.
    CABasicAnimation *spin=[CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
    spin.fromValue=@0;spin.toValue=@(aurora?-2*M_PI:2*M_PI);
    spin.duration=t.period;spin.beginTime=t.start;spin.repeatCount=HUGE_VALF;
    spin.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
    [g addAnimation:spin forKey:@"transform.rotation.z"];
    // A fine reflection leaves the colour visible on both sides of the core.
    if (aurora) {
        CAShapeLayer *glint=stroke(surface,t,NULL,ink(0xffffff,.44),MAX(1./t.scale,p.width*.16));
        pathLoop(glint,secondary,t);
    } else {
        CCGNativeRim(surface,surface,p.width*.23,ink(0xffffff,.37),t.scale);
    }
    return g;
}

static CALayer *dot(CALayer *parent,Pattern t,UIColor *color,CGFloat radius) {
    CALayer *head=[CALayer layer];head.bounds=CGRectMake(0,0,radius*2,radius*2);
    head.cornerRadius=radius;head.backgroundColor=UIColor.whiteColor.CGColor;
    head.borderWidth=.48;head.borderColor=color.CGColor;
    head.shadowColor=color.CGColor;head.shadowRadius=3.3;head.shadowOpacity=1;
    head.shadowOffset=CGSizeZero;
    head.shadowPath=[UIBezierPath bezierPathWithOvalInRect:CGRectInset(head.bounds,-1.5,-1.5)].CGPath;
    head.contentsScale=t.scale;[parent addSublayer:head];return head;
}
static void orbit(CALayer *object,Pattern t,NSArray *points) {
    object.position=[points.firstObject CGPointValue];loop(object,@"position",points,t);
}
// Four-point reflection. The halo and the core share a single position track.
static void glint(CALayer *head, Pattern t, double r) {
    CAShapeLayer *spark=[CAShapeLayer layer];spark.contentsScale=t.scale;
    UIBezierPath *path=[UIBezierPath bezierPath];
    [path moveToPoint:CGPointMake(0,-r)];
    [path addQuadCurveToPoint:CGPointMake(r*.8,0) controlPoint:CGPointZero];
    [path addQuadCurveToPoint:CGPointMake(0,r) controlPoint:CGPointZero];
    [path addQuadCurveToPoint:CGPointMake(-r*.8,0) controlPoint:CGPointZero];
    [path addQuadCurveToPoint:CGPointMake(0,-r) controlPoint:CGPointZero];
    [path closePath];spark.path=path.CGPath;spark.fillColor=UIColor.whiteColor.CGColor;
    spark.bounds=CGRectMake(-r,-r,2*r,2*r);
    spark.position=CGPointMake(CGRectGetMidX(head.bounds),CGRectGetMidY(head.bounds));
    [head addSublayer:spark];
}
static void stars(CALayer *surface,Pattern t,BOOL twin,NSString *key) {
    CCGTrack p=t.p;
    if (twin) baseLine(surface,t,0xab88ff,.28);
    else {
        CCGNativeRim(surface,surface,p.width*.64,ink(0xbddaff,.20),t.scale);
        // Interleave the two constellations, so the whole rim never blinks in unison.
        UIBezierPath *outline=perimeter(p);
        for(int i=0;i<2;i++) {
            CAShapeLayer *dust=stroke(surface,t,outline.CGPath,
                ink(i?0xffdeb0:0xbbeaff,.90),MAX(.9,p.width*(i?.43:.55)));
            CGFloat unit=p.length/MAX(5,round(p.length/25.));
            dust.lineDashPattern=@[@.20,@(unit-.20)];dust.lineDashPhase=i*unit*.5;
            Pattern twinkle=t;twinkle.period/=(i?3:4);twinkle.start-=i*.4*twinkle.period;
            loop(dust,@"opacity",@[@.24,@.49,@.95,@.52,@.24],twinkle);
        }
    }
    NSArray *points=frames(key,p,Orbit);
    NSArray *reflection=frames(key,p,Glimmer);
    for (int i=0;i<2;i++) {
        CAReplicatorLayer *group=[CAReplicatorLayer layer];group.frame=surface.bounds;
        Pattern clock=t;
        if (twin && i) {
            group.affineTransform=CGAffineTransformMakeScale(-1,1);
            clock.start-=t.period*.5;
        }
        if (!twin) {
            if (i) {clock.period*=.5;clock.start-=clock.period*.37;}
            group.instanceCount=2;group.instanceDelay=clock.period*(i?.52:.32);
            group.instanceAlphaOffset=-.15;
        }
        [surface addSublayer:group];
        CALayer *body=[CALayer layer];body.frame=group.bounds;[group addSublayer:body];
        UIColor *color=ink(twin?(i?0xff4eb9:0x1bddff):(i?0xffb759:0x79bfff),1);
        BOOL fast=!twin && i;
        for (int layer=0;layer<3;layer++) {
            CAShapeLayer *s=[CAShapeLayer layer];s.contentsScale=t.scale;s.frame=body.bounds;
            Sequence kind=layer==0?(fast?ShortHaze:Haze):layer==1?(fast?ShortTail:Tail):Glimmer;
            UIColor *shade=layer==0?[color colorWithAlphaComponent:.29]:
                layer==1?color:[UIColor colorWithWhite:1 alpha:.78];
            s.fillColor=shade.CGColor;[body addSublayer:s];
            pathLoop(s,kind==Glimmer?reflection:frames(key,p,kind),clock);
        }
        CALayer *head=dot(body,t,color,CCGStarSize(p,twin,fast)*.80);
        orbit(head,clock,points);
        glint(head,t,CCGStarRay(p,twin,fast));
        if (twin) {
            Pattern pulse=clock;pulse.period*=.5;
            loop(head,@"transform.scale",@[@1,@1,@1,@1.045,@1.22,@1.045,@1,@1,@1],pulse);
        }
    }
}
@interface CCPWaveTable : NSObject
@property(nonatomic,strong) UIBezierPath *arc;
@property(nonatomic,strong) NSArray *front,*foam,*opacity,*end,*starts;
@end
@implementation CCPWaveTable
@end
static CCPWaveTable *waveTable(NSString *key,CCGTrack p) {
    NSCache *cache=waves;
    if (!cache) {
        waves=cache=[NSCache new];cache.countLimit=12;cache.totalCostLimit=1024*1024;
    }
    CCPWaveTable *row=[cache objectForKey:key];
    if (row) return row;
    int n=p.samples;
    UIBezierPath *arc=[UIBezierPath bezierPath];
    NSMutableArray *front=[NSMutableArray arrayWithCapacity:n+1];
    NSMutableArray *foam=[NSMutableArray arrayWithCapacity:n+1];
    NSMutableArray *opacity=[NSMutableArray arrayWithCapacity:n+1];
    NSMutableArray *end=[NSMutableArray arrayWithCapacity:n+1];
    NSMutableArray *starts[4];
    for (int j=0;j<4;j++) starts[j]=[NSMutableArray arrayWithCapacity:n+1];
    for (int i=0;i<=n;i++) {
        double u=(double)i/n;
        CGPoint pt=xy(CCGAt(p,CCGCenter(p)+u*.5));
        if (i==0) [arc moveToPoint:pt];else [arc addLineToPoint:pt];
        CCGTideSample56 v=CCGTideAt56(u);
        [front addObject:[NSValue valueWithCGPoint:xy(CCGAt(p,CCGCenter(p)+.5*v.crest))]];
        [foam addObject:@(v.foam)];[end addObject:@(v.crest)];
        [opacity addObject:@(v.alpha)];
        for (int j=0;j<4;j++) [starts[j] addObject:@(v.tail[j])];
    }
    row=[CCPWaveTable new];
    row.arc=arc;row.front=front;row.foam=foam;row.opacity=opacity;row.end=end;
    row.starts=@[starts[0],starts[1],starts[2],starts[3]];
    [cache setObject:row forKey:key cost:(NSUInteger)(n+1)*256];
    return row;
}
static void tide(CALayer *surface,Pattern t,NSString *key) {
    CCGTrack p=t.p;baseLine(surface,t,0x168dff,.44);
    CCPWaveTable *row=waveTable(key,p);
    for (int side=0;side<2;side++) {
        CAReplicatorLayer *half=[CAReplicatorLayer layer];half.frame=surface.bounds;
        half.instanceCount=2;half.instanceDelay=t.period*.5;half.instanceAlphaOffset=-.22;
        if (side) half.affineTransform=CGAffineTransformMakeScale(-1,1);
        [surface addSublayer:half];
        for (int j=0;j<4;j++) {
            double width=(double[]){p.width+.25,p.width+3.8,p.width*1.14,p.width*.82}[j];
            unsigned rgb=(unsigned[]){0x167aff,0x1bc8ff,0x11efff,0xf3ffff}[j];
            CAShapeLayer *line=stroke(half,t,row.arc.CGPath,ink(rgb,j==1?.35:1),width);
            loop(line,@"opacity",row.opacity,t);
            loop(line,@"strokeStart",row.starts[j],t);
            loop(line,@"strokeEnd",row.end,t);
        }
        CALayer *edge=dot(half,t,ink(0x8cecff,1),p.dot*.74);
        orbit(edge,t,row.front);loop(edge,@"opacity",row.foam,t);
    }
}
static UIBezierPath *petalShape(double r) {
    // Two lobes and a notch, with the narrow tip pointing into the flower.
    UIBezierPath *petal=[UIBezierPath bezierPath];
    [petal moveToPoint:CGPointZero];
    [petal addCurveToPoint:CGPointMake(-.18*r,-r)
             controlPoint1:CGPointMake(-.30*r,-.26*r) controlPoint2:CGPointMake(-.54*r,-.89*r)];
    [petal addQuadCurveToPoint:CGPointMake(0,-.86*r) controlPoint:CGPointMake(-.065*r,-r)];
    [petal addQuadCurveToPoint:CGPointMake(.18*r,-r) controlPoint:CGPointMake(.065*r,-r)];
    [petal addCurveToPoint:CGPointZero
             controlPoint1:CGPointMake(.54*r,-.89*r) controlPoint2:CGPointMake(.30*r,-.26*r)];
    [petal closePath];return petal;
}
static void blossoms(CALayer *surface,Pattern t,NSString *key) {
    CCGTrack p=t.p;baseLine(surface,t,0xff84ac,.77);
    double r=CCGPetalRadius(p);
    UIBezierPath *flower=[UIBezierPath bezierPath];
    for (int i=0;i<5;i++) {
        UIBezierPath *petal=petalShape(r);
        [petal applyTransform:CGAffineTransformMakeRotation(i*2*M_PI/5)];
        [flower appendPath:petal];
    }
    int count=CCGFlowers(p);
    NSArray *centers=frames(key,p,Blossom);
    UIBezierPath *loose=petalShape(r*.80);
    for (int i=0;i<count;i++) {
        Pattern clock=t;clock.start-=t.period*i/count;
        CALayer *mount=[CALayer layer];[surface addSublayer:mount];
        CAShapeLayer *petals=[CAShapeLayer layer];petals.contentsScale=t.scale;
        petals.bounds=CGRectMake(-r-1,-r-1,2*r+2,2*r+2);
        petals.path=flower.CGPath;petals.fillColor=ink(i%2?0xff98bc:0xffc8df,1).CGColor;
        petals.strokeColor=ink(0xfff0f7,.96).CGColor;petals.lineWidth=.40;
        petals.shadowOffset=CGSizeZero;petals.shadowOpacity=.89;petals.shadowRadius=2.8;
        petals.shadowPath=flower.CGPath;petals.shadowColor=ink(0xff4e97,1).CGColor;
        [mount addSublayer:petals];
        CALayer *center=[CALayer layer];center.bounds=CGRectMake(0,0,r*.52,r*.52);
        center.contentsScale=t.scale;center.cornerRadius=r*.26;center.backgroundColor=ink(0xffbf55,1).CGColor;
        center.borderWidth=.29;center.borderColor=ink(0xfff3c8,1).CGColor;
        [mount addSublayer:center];orbit(mount,clock,centers);
        loop(petals,@"transform.rotation.z",@[@0,@(2*M_PI),@(4*M_PI)],clock);
        // One petal follows each blossom on the same safe, inset track.
        Pattern later=clock;later.start+=.27*t.period/count;
        CAShapeLayer *leaf=[CAShapeLayer layer];leaf.contentsScale=t.scale;
        leaf.bounds=petals.bounds;leaf.path=loose.CGPath;
        leaf.fillColor=ink(0xffc6dd,.95).CGColor;[surface addSublayer:leaf];
        orbit(leaf,later,centers);
        loop(leaf,@"transform.rotation.z",@[@0,@(-2*M_PI),@(-4*M_PI)],later);
        later.period/=3;
        loop(leaf,@"opacity",@[@.38,@.95,@.38],later);
    }
}
CALayer *CCGMountPattern(CALayer *surface,CCGTrack p,int style,CGFloat scale,double start,NSString *key,BOOL captured) {
    Pattern t={p,scale,start,CCGLap(p,style)};
    switch(style) {
        case CCGAudi: surface.name=@"CCPAudi";return wheel(surface,t,style,key,captured);
        case CCGAurora: surface.name=@"CCPAurora";return wheel(surface,t,style,key,captured);
        case CCGTwin: surface.name=@"CCPTwin";stars(surface,t,YES,key);break;
        case CCGMeteors: surface.name=@"CCPMeteors";stars(surface,t,NO,key);break;
        case CCGTide: surface.name=@"CCPTide";tide(surface,t,key);break;
        case CCGSakura: surface.name=@"CCPSakura";blossoms(surface,t,key);break;
    }
    return nil;
}
