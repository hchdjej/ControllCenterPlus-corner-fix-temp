#pragma once
#import "GlowSync111.h"
#import "ConnectionTile.h"

// Cache weak references during a normal layout. Never enumerate the view
// tree on a gesture tick and never use the decorative layer as a witness.
@interface CCPGlowContent111 : NSObject {
@public
    __weak CALayer *marks[6];
    __weak CALayer *content;
    unsigned count;
    double last122; // clip ceiling for an already committed dismissal
}
@end
@implementation CCPGlowContent111
@end
static NSMapTable<UIView *,CCPGlowContent111 *> *sources111;
static void findMarks111(UIView *v,CCPGlowContent111 *s,unsigned depth,BOOL small) {
    if (!depth || s->count>=6) return;
    for (UIView *child in v.subviews) {
        if (s->count>=6) break;
        if (CCNamed(child,@"MaterialView") || CCNamed(child,@"BackgroundView") ||
            CCNamed(child,@"BackdropView") || CCNamed(child,@"Highlight")) continue;
        if (small && (CCNamed(child,@"Glyph") || CCNamed(child,@"IconView") ||
                      CCNamed(child,@"CAPackage") || [child isKindOfClass:UIImageView.class])) {
            s->marks[s->count++]=child.layer;
            continue;
        }
        if (CCNamed(child,@"ContentModuleContentContainer") || (small && CCNamed(child,@"ButtonModuleView")))
            s->content=child.layer;
        if (small || !s->content) findMarks111(child,s,depth-1,small);
    }
}
static void bindContent111(UIView *host,BOOL small) {
    if (!sources111) sources111=[NSMapTable weakToStrongObjectsMapTable];
    CCPGlowContent111 *s=[sources111 objectForKey:host];
    if (!s) {
        s=[CCPGlowContent111 new];
        [sources111 setObject:s forKey:host];
    }
    s->content=nil;s->count=0;
    // An installed replacement GIF hides the stock glyph. Follow the
    // replacement instead of holding the outline at zero.
    if (small) for (CALayer *l in host.layer.sublayers)
        if ([l.name isEqual:@"CCPModuleGIFClip"]) {s->marks[s->count++]=l;return;}
    // A themed split tile draws the real icon in a sibling. Its hidden
    // fallback image says nothing about the tile's visibility. The tile
    // already inherits its parent's fade and the panel progress limit.
    if (small && [host isKindOfClass:CCPConnectionTile.class] &&
        ((CCPConnectionTile *)host).compactSymbol.hidden) return;
    findMarks111(host,s,small?5:2,small);
}
static double signal111(CALayer *layer,CALayer *host) {
    double alpha=1;
    for (int i=0;i<7 && layer && layer!=host;i++,layer=layer.superlayer) {
        CALayer *p=layer.presentationLayer ?: layer;
        if (layer.hidden || p.hidden) return 0;
        CATransform3D t=p.transform;
        CGFloat scale=CATransform3DIsAffine(t)?sqrt(fabs(t.m11*t.m22-t.m12*t.m21)):1;
        alpha*=G111Local(p.opacity,scale);
    }
    return layer==host?alpha:-1;
}
static double localTarget111(UIView *host,double value) {
    if (value<=0) return 0;
    CCPGlowContent111 *s=[sources111 objectForKey:host];
    if (!s) return value;
    CALayer *root=host.layer;
    double best=-1;
    // Normal and selected images can crossfade or swap while pulling.
    for (unsigned i=0;i<s->count && best<1;i++) {
        CALayer *mark=s->marks[i];
        if (mark) best=fmax(best,signal111(mark,root));
    }
    if (best<0 && s->content) best=signal111(s->content,root);
    return G111Target(value,best,best>=0);
}
