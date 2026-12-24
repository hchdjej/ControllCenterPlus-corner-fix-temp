#import "LeftGlyph.h"
#import "SliderTheme.h"

static CCGIFArea area(CGRect r) {
    return (CCGIFArea){CGRectGetMinX(r),CGRectGetMinY(r),r.size.width,r.size.height};
}
static BOOL validBox(CGRect r) {
    return !CGRectIsEmpty(r) && !CGRectIsInfinite(r) &&
        isfinite(CGRectGetMinX(r)+CGRectGetMinY(r)+r.size.width+r.size.height);
}
static BOOL skipView(UIView *v) {
    return [v isKindOfClass:UILabel.class] || [v isKindOfClass:UIControl.class] ||
        CCNamed(v,@"Material") || CCNamed(v,@"Background") || CCNamed(v,@"Backdrop") ||
        CCNamed(v,@"Video") || CCNamed(v,@"CCV") || CCNamed(v,@"Glow") ||
        CCNamed(v,@"Shadow") || CCNamed(v,@"FillView") || CCNamed(v,@"Highlight") ||
        CCNamed(v,@"Readout") || CCNamed(v,@"TrackImage") || CCNamed(v,@"Artwork");
}
// Some themes put a plain image beside a UILabel. The normal centred
// UIImageView fallback intentionally cannot find it. Do not descend into
// background, video, label or secondary-control subtrees.
static void leftImages(UIView *v,CALayer *host,NSMutableArray *found,int depth) {
    if (depth<=0) return;
    for (UIView *child in v.subviews) {
        if (skipView(child) || [found containsObject:child.layer]) continue;
        if ([child isKindOfClass:UIImageView.class] && !child.subviews.count) {
            CGRect r=[child.layer convertRect:child.layer.bounds toLayer:host];
            double w=host.bounds.size.width,h=host.bounds.size.height;
            if (CCGIFSeparateLeft(w,h,area(r)) || CCGIFSeparateRight(w,h,area(r)) ||
                (CCGIFSpansLabel(w,h,area(r)) && CCPIsThemePNG((UIImageView *)child)))
                [found addObject:child.layer];
        } else leftImages(child,host,found,depth-1);
    }
}
// Check only a bounded portion of an animation tree. A theme may keep
// the system package URL or draw its left and right groups separately.
static BOOL wideChildren(CALayer *layer,CALayer *host,BOOL theme,int depth,int *budget,unsigned *zones) {
    if (depth<=0 || *budget<=0) return NO;
    double w=host.bounds.size.width,h=host.bounds.size.height;
    for (CALayer *child in layer.sublayers) {
        if ((*budget)--<=0) break;
        if (theme && CCPIsThemeRoot(child)) return YES;
        CGRect r=[child convertRect:child.bounds toLayer:host];
        if (validBox(r)) {
            if (CCGIFSpansLabel(w,h,area(r))) return YES;
            if (CCGIFSeparateLeft(w,h,area(r))) *zones|=1;
            if (CGRectGetMidX(r)>.59*w && CGRectGetMidX(r)<w && CGRectGetMidY(r)>0 &&
                CGRectGetMidY(r)<h && r.size.width>.1*w) *zones|=2;
            if (*zones==3) return YES;
        }
        if (wideChildren(child,host,theme,depth-1,budget,zones)) return YES;
    }
    return NO;
}
static BOOL composite(CALayer *layer,CALayer *host,CGRect r,BOOL theme) {
    double w=host.bounds.size.width,h=host.bounds.size.height;
    if (CCGIFSpansLabel(w,h,area(r))) return YES;
    if (CGRectGetMidX(r)<w*.35 || CGRectGetMidX(r)>w*.65) return NO;
    UIView *view=[layer.delegate isKindOfClass:UIView.class]?(UIView *)layer.delegate:nil;
    if ([view isKindOfClass:UIImageView.class]) {
        UIImageView *iv=(UIImageView *)view;
        CGSize s=iv.image.size;
        if (s.height>0 && s.width>=1.48*s.height && (theme || CCPIsThemePNG(iv))) return YES;
    }
    if (!CCNamed(view,@"Package") && !CCNamed(view,@"AnimationContainer")) return NO;
    // Themed packages may have a nominal 32 pt centred view and draw a
    // much wider artwork, including both lines of text and a moving badge.
    if (theme) {
        id desc=CCField(view,@"packageDescription");
        if (CCLevelThemePackage(desc) || !CCField(desc,@"packageURL")) return YES;
    }
    int budget=32;unsigned zones=0;
    return wideChildren(layer,host,theme,4,&budget,&zones);
}
static BOOL themedButton(void) {
    NSDictionary *p=CCActive();
    return CCSafeName(p[CCTheme]) && (CCFlag(p,@"ccbMountlessEnabled") || CCFlag(p,@"ccbDIYIconEnabled"));
}
// A 2×1 tile can still contain an ordinary compact system glyph. Only
// treat a centred symbol as a single piece if it has no wide artwork.
static BOOL compactCenter(CALayer *l,double w,double h,CGRect r) {
    if (r.size.width>.34*w || r.size.height>.80*h || r.size.width<.12*h ||
        r.size.height<.12*h || fabs(CGRectGetMidX(r)-w*.50)>=.08*w ||
        fabs(CGRectGetMidY(r)-h*.50)>=.12*h) return NO;
    UIView *v=[l.delegate isKindOfClass:UIView.class]?(UIView *)l.delegate:nil;
    if ([v isKindOfClass:UIImageView.class]) {
        CGSize source=((UIImageView *)v).image.size;
        return source.height>0 && source.width<1.48*source.height;
    }
    return CCNamed(v,@"Package") || CCNamed(v,@"Glyph") || CCNamed(v,@"IconView") ||
           CCNamed(v,@"AnimationContainer");
}
// A CAML package can animate the status across the entire button. Cutting
// two stationary holes in the package clips those moving letters. Descend
// to the actual artwork instead, including both normal and selected layers.
// Always use model geometry, never the current (often huge) presentation.
static BOOL captionOrChrome(CALayer *l) {
    if ([l isKindOfClass:CATextLayer.class] || CCNamed(l,@"TextLayer")) return YES;
    if ([l.delegate isKindOfClass:UIView.class] && skipView((UIView *)l.delegate)) return YES;
    NSString *n=[l.name lowercaseString];
    if (!n.length) return NO;
    return [n containsString:@"label"] ||
           [n containsString:@"caption"] ||
           [n containsString:@"title"] ||
           [n containsString:@"text"] ||
           [n containsString:@"background"] ||
           [n containsString:@"material"] ||
           [n containsString:@"glow"] ||
           [n containsString:@"video"];
}
static CGRect drawingRect(CALayer *layer,CALayer *host) {
    CGRect local=layer.bounds;
    if ([layer isKindOfClass:CAShapeLayer.class] && !layer.contents) {
        CGPathRef path=((CAShapeLayer *)layer).path;
        if (path) {
            CGRect ink=CGPathGetPathBoundingBox(path);
            if (validBox(ink)) local=ink;
        }
    }
    return [layer convertRect:local toLayer:host];
}
// Small independent pieces of vector icons (dots, outlines, etc.) can
// be considerably smaller than the nominal glyph. Only admit pieces
// fully inside its reserved area. Never expand a cut across the caption.
static BOOL interiorPiece(CALayer *layer,CCGIFArea r,CCGIFArea region) {
    if (!layer.contents && ![layer isKindOfClass:CAShapeLayer.class]) return NO;
    return r.x>=region.x && r.y>=region.y &&
        r.x+r.width<=region.x+region.width && r.y+r.height<=region.y+region.height;
}
static BOOL inLeftArt(CALayer *layer,double w,double h,CCGIFArea r) {
    return CCGIFSeparateLeft(w,h,r) || interiorPiece(layer,r,CCGIFLeftHole(w,h));
}
static BOOL inRightArt(CALayer *layer,double w,double h,CCGIFArea r) {
    return CCGIFSeparateRight(w,h,r) || interiorPiece(layer,r,CCGIFRightHole(w,h));
}
static void addOnce(NSMutableArray *targets,CALayer *layer) {
    if (targets && ![targets containsObject:layer]) [targets addObject:layer];
}
static void packageSymbols(CALayer *layer,CALayer *host,NSMutableArray *big,
                           NSMutableArray *small,int depth,int *remaining) {
    if (depth<=0 || *remaining<=0) return;
    double w=host.bounds.size.width,h=host.bounds.size.height;
    for (CALayer *child in layer.sublayers) {
        if ((*remaining)--<=0) return;
        if (captionOrChrome(child)) continue;
        if (child.sublayers.count) {
            packageSymbols(child,host,big,small,depth-1,remaining);
            continue;
        }
        CGRect r=drawingRect(child,host);
        if (!validBox(r)) continue;
        CCGIFArea ink=area(r);
        if (inLeftArt(child,w,h,ink)) addOnce(big,child);
        else if (inRightArt(child,w,h,ink)) addOnce(small,child);
        else if (child.contents && CCGIFSpansLabel(w,h,ink)) {
            // A flat sprite can contain both symbols. Only this image
            // may be cropped, never sibling text, the package or its view.
            addOnce(big,child);
            addOnce(small,child);
        }
    }
}

BOOL CCPWideGlyphs(UIView *host,UIView *button,NSArray<CALayer *> *known,
                   NSMutableArray<CALayer *> *chosen,CGRect *anchor,
                   NSMutableArray<CALayer *> *badges,CCGIFBox *mark,BOOL catalog) {
    double w=host.bounds.size.width,h=host.bounds.size.height;
    BOOL theme=themedButton();
    BOOL combined=NO,onlyAccessory=known.count>0;
    CGFloat best=0,bestMark=0;
    CCGIFBox badge=CCGIFRightAnchor(w,h);
    NSMutableArray *centers=nil,*packages=nil;
    int remaining=160;
    CCGIFBox a=CCGIFLeftAnchor(w,h);
    NSMutableArray *candidates=[known mutableCopy] ?: [NSMutableArray array];
    leftImages(button,host.layer,candidates,5);
    for (CALayer *l in candidates) {
        if (l==host.layer || l==button.layer || [chosen containsObject:l] || [badges containsObject:l]) continue;
        BOOL covered=NO;
        for (CALayer *parent=l.superlayer;parent && parent!=host.layer;parent=parent.superlayer)
            if ([chosen containsObject:parent] || [badges containsObject:parent] || [packages containsObject:parent]) {covered=YES;break;}
        if (covered) continue;
        CGRect r=[l convertRect:l.bounds toLayer:host.layer];
        if (!validBox(r)) continue;
        if (CGRectGetMidX(r)<.57*w) onlyAccessory=NO;
        if (CCGIFSeparateLeft(w,h,area(r))) {
            [chosen addObject:l];
            if (!combined && r.size.width*r.size.height>best) {
                best=r.size.width*r.size.height;
                a.x=CGRectGetMidX(r)-a.side*.5;a.y=CGRectGetMidY(r)-a.side*.5;
            }
        } else if (CCGIFSeparateRight(w,h,area(r))) {
            [badges addObject:l];
            // Prefer the larger mark over a dot or a small satellite.
            if (r.size.width*r.size.height>bestMark && r.size.height>=.095*h) {
                bestMark=r.size.width*r.size.height;
                badge.x=CGRectGetMidX(r)-badge.side*.5;badge.y=CGRectGetMidY(r)-badge.side*.5;
            }
        } else if (composite(l,host.layer,r,theme)) {
            combined=YES;
            if (l.sublayers.count) {
                if (!packages) packages=[NSMutableArray array];
                [packages addObject:l];
                packageSymbols(l,host.layer,chosen,badges,10,&remaining);
            } else if ((l.contents || [l.delegate isKindOfClass:UIImageView.class]) && !captionOrChrome(l)) {
                addOnce(chosen,l);addOnce(badges,l);
            }
        } else if (catalog && compactCenter(l,w,h,r)) {
            if (!centers) centers=[NSMutableArray array];
            [centers addObject:l];
        }
    }
    if (combined) a=CCGIFLeftAnchor(w,h);
    if (!combined && !chosen.count) for (CALayer *l in centers) [chosen addObject:l];
    if (mark) *mark=badge;
    // A late arriving icon must never cause a right-side badge to be
    // treated as the primary symbol by the centred fallback.
    *anchor=onlyAccessory && !chosen.count?CGRectMake(0,0,0,0):CGRectMake(a.x,a.y,a.side,a.side);
    return combined || chosen.count>0;
}

// A transparent cutout in the glyph's own coordinate space keeps the
// original artwork live. Neither the tile, background, text nor hit area
// is given a mask. A third-party mask is never replaced or cleared.
@interface CCPLeftCutout : CAShapeLayer
@property(nonatomic) CGRect cut,secondCut;
@end
@implementation CCPLeftCutout
@end
static BOOL maskRects(CALayer *host,CALayer *l,BOOL left,BOOL right,
                      CGRect *outer,CGRect *first,CGRect *second,BOOL *isolated) {
    double w=host.bounds.size.width,h=host.bounds.size.height;
    CGRect r=drawingRect(l,host);
    if (!validBox(r)) return NO;
    CGRect border=[host convertRect:CGRectInset(host.bounds,-2,-2) toLayer:l];
    if (!validBox(border)) return NO;
    *outer=border;
    *first=*second=CGRectMake(0,0,0,0);
    BOOL singleLeft=left && !right && (inLeftArt(l,w,h,area(r)) ||
        (compactCenter(l,w,h,r) && !composite(l,host,r,themedButton())));
    BOOL singleRight=right && inRightArt(l,w,h,area(r));
    *isolated=singleLeft || singleRight;
    for (int lane=0;lane<2;lane++) {
        if (lane?!right:!left) continue;
        CCGIFArea a=lane?CCGIFRightHole(w,h):CCGIFLeftHole(w,h);
        CGRect cut=(lane?singleRight:singleLeft)?CGRectInset(r,-1,-1):CGRectMake(a.x,a.y,a.width,a.height);
        CGRect local=[host convertRect:cut toLayer:l];
        if (!validBox(local)) return NO;
        local=CGRectOffset(local,-CGRectGetMinX(border),-CGRectGetMinY(border));
        if (lane) *second=local; else *first=local;
    }
    return YES;
}
BOOL CCPWideMasks(CALayer *host,NSArray<CALayer *> *left,NSArray<CALayer *> *right,
                  NSMapTable<CALayer *,CALayer *> *owned,BOOL install) {
    if (!owned) return NO;
    if (install) for (CALayer *l in owned.keyEnumerator.allObjects) {
        CALayer *mask=[owned objectForKey:l];
        if (l.mask==mask && ([left containsObject:l] || [right containsObject:l])) continue;
        if (l.mask==mask) l.mask=nil;
        [owned removeObjectForKey:l];
    }
    NSUInteger seen=0;
    for (int lane=0;lane<2;lane++) for (CALayer *l in (lane?right:left)) {
        BOOL hasLeft=[left containsObject:l],hasRight=[right containsObject:l];
        if (lane && hasLeft) continue;
        seen++;
        CCPLeftCutout *mask=(CCPLeftCutout *)[owned objectForKey:l];
        if (l.mask && l.mask!=mask) return NO;
        CGRect border,hole,small;
        BOOL isolated=NO;
        if (!maskRects(host,l,hasLeft,hasRight,&border,&hole,&small,&isolated)) return NO;
        if (mask && l.mask==mask && mask.opacity==(isolated?0:1) && CGRectEqualToRect(mask.frame,border) &&
            CGRectEqualToRect(mask.cut,hole) && CGRectEqualToRect(mask.secondCut,small)) continue;
        if (!install) return NO;
        if (!mask) {
            mask=[CCPLeftCutout layer];
            mask.name=@"CCPLeftGlyphCutout";
            mask.fillRule=kCAFillRuleEvenOdd;
            mask.fillColor=UIColor.whiteColor.CGColor;
            mask.contentsScale=UIScreen.mainScreen.scale;
            [owned setObject:mask forKey:l];
        }
        // On an isolated glyph, suppress the entire glyph even if it
        // moves outside its nominal bounds. Do not touch its own opacity.
        mask.opacity=isolated?0:1;
        mask.frame=border;
        mask.cut=hole;mask.secondCut=small;
        if (isolated) {
            mask.path=NULL;
        } else {
            CGMutablePathRef path=CGPathCreateMutable();
            CGPathAddRect(path,NULL,CGRectMake(0,0,border.size.width,border.size.height));
            if (hasLeft) CGPathAddRect(path,NULL,hole);
            if (hasRight) CGPathAddRect(path,NULL,small);
            mask.path=path;
            CGPathRelease(path);
        }
        if (l.mask!=mask) l.mask=mask;
    }
    return seen==owned.count;
}
