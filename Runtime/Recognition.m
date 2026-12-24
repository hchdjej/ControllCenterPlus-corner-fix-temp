#import "VideoBackdrop.h"
#import "VideoLayout.h"

// CAML built for a 2x1 tile can put the icon left of its nominal square
// and both text layers to the right. Fit their union to the expanded
// header only. Never rewrite the package, its state machine or a UILabel.
@interface CCPRecognitionFit : NSObject
@property(nonatomic,weak) UIView *package;
@property(nonatomic,strong) CALayer *badge;
@property(nonatomic) float originalOpacity;
@property(nonatomic,strong) NSHashTable<CALayer *> *unclipped;
@property(nonatomic) CATransform3D native,applied;
- (void)restore;
@end
@implementation CCPRecognitionFit
- (void)restore {
    CALayer *l=_package.layer;
    if (_badge) {
        [_badge removeFromSuperlayer];_badge=nil;
        if (l && l.opacity==0) l.opacity=_originalOpacity;
    }
    if (l && CATransform3DEqualToTransform(l.sublayerTransform,_applied))
        l.sublayerTransform=_native;
    for (CALayer *v in _unclipped) if (!v.masksToBounds) v.masksToBounds=YES;
    [_unclipped removeAllObjects];_package=nil;
}
@end
static __weak UIView *sheet;
static CCPRecognitionFit *fit;
static BOOL fitting;
static void measure(CALayer *layer,CALayer *host,int depth,int *budget,CGRect *rect,BOOL *text) {
    if (depth<0 || --*budget<0 || layer.hidden || layer.opacity<=.001f) return;
    BOOL label=[layer isKindOfClass:CATextLayer.class] || CCNamed(layer,@"TextLayer");
    if ((label || layer.contents || [layer isKindOfClass:CAShapeLayer.class]) &&
        CCVValidBounds(layer.bounds.size.width,layer.bounds.size.height)) {
        CGRect part=[layer convertRect:layer.bounds toLayer:host];
        if (CCVValidBounds(part.size.width,part.size.height) && isfinite(part.origin.x) && isfinite(part.origin.y)) {
            *rect=CGRectUnion(*rect,part);
            if (label) *text=YES;
        }
    }
    for (CALayer *child in layer.sublayers) {
        if (*budget<=0) break;
        measure(child,host,depth-1,budget,rect,text);
    }
}
// The sheet can be localized. Measure the first centred text below the
// package without relying on its string. Never scan history cells.
static void titleEdge(UIView *node,UIView *sheetView,UIView *package,CGFloat glyphY,
                      NSInteger depth,int *remaining,CGFloat *edge) {
    if (node==package || depth<0 || --*remaining<0 || node.hidden || node.alpha<=.001 ||
        [node isKindOfClass:UITableViewCell.class] || [node isKindOfClass:UICollectionViewCell.class]) return;
    if ([node isKindOfClass:UILabel.class]) {
        CGRect r=[node convertRect:node.bounds toView:sheetView];
        CGFloat y=CGRectGetMinY(r)-CGRectGetMinY(sheetView.bounds);
        if (r.size.width>18 && r.size.height>5 && CGRectGetMidY(r)>glyphY &&
            y>0 && y<94 && CGRectGetMinX(r)<=CGRectGetMidX(sheetView.bounds)+4 &&
            CGRectGetMaxX(r)>=CGRectGetMidX(sheetView.bounds)-4) *edge=MIN(*edge,y);
        return;
    }
    for (UIView *v in node.subviews) {
        if (*remaining<=0) break;
        titleEdge(v,sheetView,package,glyphY,depth-1,remaining,edge);
    }
}
// A solid or explicitly masked system button must keep its mask. Only
// in that case render the existing package, never the surrounding view.
// The image is bounded to the header and reused until a state change.
static id headerImage(CALayer *host,CGRect source,CGSize size,CGFloat scale) {
    if (host.contents || host.opacity<.1 || (host.backgroundColor && CGColorGetAlpha(host.backgroundColor)>.01) ||
        !CCVValidBounds(size.width,size.height) || size.width>164 || size.height>52 ||
        !CCVValidBounds(source.size.width,source.size.height) ||
        !isfinite(source.origin.x) || !isfinite(source.origin.y) || !isfinite(scale)) return nil;
    scale=MIN(3.,MAX(1.,scale));
    size_t w=(size_t)ceil(size.width*scale),h=(size_t)ceil(size.height*scale);
    CGColorSpaceRef space=CGColorSpaceCreateDeviceRGB();
    if (!space) return nil;
    CGContextRef ctx=CGBitmapContextCreate(NULL,w,h,8,w*4,space,
        kCGImageAlphaPremultipliedLast|kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(space);
    if (!ctx) return nil;
    id result=nil;
    @try {
        CGContextTranslateCTM(ctx,0,h);
        CGContextScaleCTM(ctx,w/source.size.width,-(CGFloat)h/source.size.height);
        CGContextTranslateCTM(ctx,-source.origin.x,-source.origin.y);
        [host renderInContext:ctx];
        // Refuse a blank or incomplete image. A single glyph without
        // theme text is not a successful render of the whole package.
        const uint8_t *px=CGBitmapContextGetData(ctx);
        unsigned left=0,right=0;
        if (px) for (size_t row=0;row<h && (left<12 || right<12);row++) {
            for (size_t col=0;col<w;col++) {
                if (px[(row*w+col)*4+3]<24) continue;
                if (col<w/3) left++;
                if (col>w/2) right++;
            }
        }
        if (left>=12 && right>=12) result=CFBridgingRelease(CGBitmapContextCreateImage(ctx));
    } @catch (NSException *exception) { result=nil; }
    @finally { CGContextRelease(ctx); }
    return result;
}
void CCVArtworkState(UIView *view) {
    if (NSThread.isMainThread && !fitting && fit.package==view) fit.badge.contents=nil;
    CCVArtworkLayout(view);
}
void CCVArtworkLayout(UIView *view) {
    if (!NSThread.isMainThread || fitting || !view || (!sheet && !fit.package)) return;
    UIView *container=sheet;
    BOOL current=container && !view.hidden && [view isDescendantOfView:container] && CCFlag(CCActive(),@"ccbMountlessEnabled");
    if (!current && view!=fit.package) return;
    UIView *prior=fit.package;
    if (container && current && prior && prior!=view && [prior isDescendantOfView:container] &&
        !prior.hidden && (prior.alpha>.01 || fit.badge) && prior.window) return;
    fitting=YES;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    @try {
        id cached=(prior==view && CGRectEqualToRect(fit.badge.superlayer.bounds,container.layer.bounds))?fit.badge.contents:nil;
        CGRect oldBadge=fit.badge.frame;
        [fit restore];
        if (!current) return;
        CALayer *host=view.layer;
        CGRect box=host.bounds;
        if (!CCVValidBounds(box.size.width,box.size.height) || box.size.height>112 ||
            container.bounds.size.width<185 || container.bounds.size.height<145) return;
        CGRect location=[view convertRect:view.bounds toView:container];
        if (!CCVValidBounds(location.size.width,location.size.height) ||
            CGRectGetMidY(location)>CGRectGetMinY(container.bounds)+MIN(104.,container.bounds.size.height*.4) ||
            CGRectGetMidY(location)<CGRectGetMinY(container.bounds)) return;
        CGRect artwork=CGRectNull;
        int budget=180;BOOL text=NO;
        for (CALayer *layer in host.sublayers) measure(layer,host,10,&budget,&artwork,&text);
        if (!text || CGRectIsNull(artwork) || artwork.size.width<1.35*artwork.size.height ||
            !CATransform3DIsAffine(host.sublayerTransform)) return;
        if (!fit) {fit=[CCPRecognitionFit new];fit.unclipped=[NSHashTable weakObjectsHashTable];}
        fit.package=view;fit.native=fit.applied=host.sublayerTransform;
        CGFloat edge=INFINITY;
        int remaining=96;
        titleEdge(container,container,view,CGRectGetMidY(location),12,&remaining,&edge);
        CGRect bounds=container.bounds;
        CCVHeaderRect space=CCVRecognitionSpace(bounds.size.width,bounds.size.height,edge,
            CGRectGetMaxY(location)-CGRectGetMinY(bounds));
        if (!space.w) { [fit restore];return; }
        CGRect header=CGRectMake(bounds.origin.x+space.x,bounds.origin.y+space.y,space.w,space.h);
        // Work in the package's coordinates only after reserving the title
        // gap in sheet points. An internal scale must not shrink it twice.
        CGRect safe=CGRectInset(header,2,2);
        CGRect wanted=[container convertRect:safe toView:view],available=wanted;
        for (UIView *v=view;v && v!=container;v=v.superview) {
            CALayer *layer=v.layer;
            if (!layer.masksToBounds && !layer.mask) continue;
            // Keep explicit masks, coloured button fills, and the sheet's
            // outer rounding intact. Only clear a plain clipping wrapper.
            if (layer.masksToBounds && !layer.mask && !layer.contents &&
                ![v isKindOfClass:UIControl.class] && v.bounds.size.height<=100 &&
                (!layer.backgroundColor || CGColorGetAlpha(layer.backgroundColor)<.01) &&
                (v==view || v.subviews.count==1)) {
                [fit.unclipped addObject:layer];layer.masksToBounds=NO;
            } else {
                CGRect r=[v convertRect:v.bounds toView:view];
                if (layer.cornerRadius>0 || layer.mask) r=CGRectInset(r,r.size.width*.09,r.size.height*.09);
                available=CGRectIntersection(available,r);
            }
        }
        if (!CCVValidBounds(wanted.size.width,wanted.size.height) ||
            !isfinite(wanted.origin.x) || !isfinite(wanted.origin.y)) { [fit restore];return; }
        BOOL masked=CCVNeedsHeaderCopy(available.size.width,available.size.height,wanted.size.width,wanted.size.height);
        // For a hard clip keep the original drawing inside its own bounds
        // for the capture. Do not remove the mask or move the native button.
        if (masked) available=CGRectInset(box,box.size.width*.14,box.size.height*.14);
        if (CGRectIsEmpty(available) || !CCVValidBounds(available.size.width,available.size.height) ||
            !isfinite(available.origin.x) || !isfinite(available.origin.y) ||
            available.size.width<5 || available.size.height<5) {
            [fit restore];return;
        }
        CGFloat x=box.origin.x+host.anchorPoint.x*box.size.width;
        CGFloat y=box.origin.y+host.anchorPoint.y*box.size.height;
        CCVArtworkFit a=CCVFitHeader(artwork.origin.x-x,artwork.origin.y-y,artwork.size.width,artwork.size.height,
            available.origin.x-x,available.origin.y-y,available.size.width,available.size.height);
        CATransform3D transform=CATransform3DMakeScale(a.scale,a.scale,1);
        transform.m41=a.dx;transform.m42=a.dy;
        fit.applied=CATransform3DConcat(fit.native,transform);
        host.sublayerTransform=fit.applied;
        if (masked) {
            CGRect source=CGRectMake((artwork.origin.x-x)*a.scale+a.dx+x,
                (artwork.origin.y-y)*a.scale+a.dy+y,artwork.size.width*a.scale,artwork.size.height*a.scale);
            CGFloat ratio=MIN(safe.size.width/artwork.size.width,safe.size.height/artwork.size.height);
            CGSize size=CGSizeMake(artwork.size.width*ratio,artwork.size.height*ratio);
            if (!CGRectEqualToRect(oldBadge,safe)) cached=nil;
            id image=cached ?: headerImage(host,source,size,container.window.screen.scale);
            if (image) {
                CALayer *badge=[CALayer layer];badge.name=@"CCPRecognitionHeader";
                badge.contents=image;badge.contentsGravity=kCAGravityResizeAspect;
                badge.frame=safe;
                [container.layer addSublayer:badge];
                fit.badge=badge;fit.originalOpacity=host.opacity;host.opacity=0;
            }
        }
    } @finally { [CATransaction commit];fitting=NO; }
}
void CCVRecognitionRefresh(void) {
    if (!sheet && !fit.package) return;
    if (!CCFlag(CCActive(),@"ccbMountlessEnabled") || !sheet) {
        [CATransaction begin];[CATransaction setDisableActions:YES];[fit restore];[CATransaction commit];
        return;
    }
    fit.badge.contents=nil;
    CCVisit(sheet,13,^(UIView *v){
        if (CCNamed(v,@"CAPackageView")) CCVArtworkLayout(v);
    });
}
void CCVRecognitionSheet(UIView *content) {
    if (sheet!=content || !content) {
        [CATransaction begin];[CATransaction setDisableActions:YES];[fit restore];[CATransaction commit];
    }
    sheet=content;
    if (content) CCVRecognitionRefresh();
}
