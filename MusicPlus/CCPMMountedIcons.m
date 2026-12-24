#import "CCPMMountedIcons.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

#define CCPMMountedMax 3
static UIImage *icons[CCPMMountedMax];
static NSUInteger iconCount;
static CFTimeInterval lastScan;

static BOOL named(UIView *v, const char *part) {
    const char *n=class_getName(object_getClass(v));
    return n && part && strstr(n,part)!=NULL;
}
// A glyph must not come from a platter, backdrop, highlight or artwork layer.
static BOOL decoration(UIView *v) {
    for (UIView *p=v;p;p=p.superview)
        if (named(p,"Material") || named(p,"Backdrop") || named(p,"Background") ||
            named(p,"Platter") || named(p,"Highlight") || named(p,"Shadow") ||
            named(p,"Artwork") || named(p,"Glow")) return YES;
    return NO;
}
static UIView *collectionFor(UIView *panel) {
    for (UIView *v=panel;v;v=v.superview)
        if (named(v,"ModuleCollectionView")) return v;
    return nil;
}
static UIImage *glyphIn(UIView *v,int depth) {
    if (depth<=0) return nil;
    for (UIView *child in v.subviews) {
        if (child.hidden || child.alpha<.5) continue;
        if (named(child,"Material") || named(child,"Backdrop") || named(child,"Background") ||
            named(child,"Platter") || named(child,"Highlight") || named(child,"Shadow")) continue;
        if ([child isKindOfClass:UIImageView.class] && !child.subviews.count) {
            UIImageView *iv=(UIImageView *)child;
            CGSize s=iv.bounds.size;
            if (iv.image && s.width>=12 && s.width<=64 && s.height>=12 && s.height<=64 &&
                !decoration(iv)) return iv.image;
        }
        UIImage *found=glyphIn(child,depth-1);
        if (found) return found;
    }
    return nil;
}
BOOL CCPMMountedIconsRefresh(UIView *panel) {
    if (!panel || !panel.window) return NO;
    UIView *collection=collectionFor(panel);
    if (!collection) return NO;
    CFTimeInterval now=CACurrentMediaTime();
    if (now-lastScan<.45) return NO;
    lastScan=now;
    NSMutableArray<UIView *> *tiles=[NSMutableArray array];
    for (UIView *v in collection.subviews) {
        if (!named(v,"ContentModuleContainerView")) continue;
        if (v.hidden || v.alpha<.5 || CGRectIsEmpty(v.frame)) continue;
        if ([panel isDescendantOfView:v]) continue;
        [tiles addObject:v];
    }
    [tiles sortUsingComparator:^NSComparisonResult(UIView *a,UIView *b){
        CGFloat ay=a.frame.origin.y,by=b.frame.origin.y;
        if (fabs(ay-by)>4) return ay<by?NSOrderedAscending:NSOrderedDescending;
        return a.frame.origin.x<b.frame.origin.x?NSOrderedAscending:NSOrderedDescending;
    }];
    UIImage *found[CCPMMountedMax]={nil,nil,nil};
    NSUInteger n=0;
    for (UIView *tile in tiles) {
        if (n>=CCPMMountedMax) break;
        UIImage *im=glyphIn(tile,6);
        if (!im) continue;
        BOOL dup=NO;
        for (NSUInteger i=0;i<n;i++) if (found[i].CGImage==im.CGImage) dup=YES;
        if (dup) continue;
        found[n++]=[im imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    }
    BOOL changed=n!=iconCount;
    if (!changed) for (NSUInteger i=0;i<n;i++)
        if (icons[i].CGImage!=found[i].CGImage) { changed=YES; break; }
    if (!changed) return NO;
    for (NSUInteger i=0;i<CCPMMountedMax;i++) icons[i]=i<n?found[i]:nil;
    iconCount=n;
    return YES;
}
UIImage *CCPMMountedIconForSlot(NSUInteger slot) {
    return slot<iconCount?icons[slot]:nil;
}
