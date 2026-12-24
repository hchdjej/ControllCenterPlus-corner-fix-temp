#import "Runtime.h"
#import "ModuleBackground93.h"

// Never change the alpha, hidden flag or mask of a module or any ancestor
// of its content. Record only the backing attributes we actually changed.
@interface CCPStockPlate93 : NSObject
@property(nonatomic,strong) UIColor *color;
@property(nonatomic,strong) NSNumber *opacity;
@end
@implementation CCPStockPlate93
@end

static char stockPlateKey;
static NSHashTable<CALayer *> *edited;
static void restore(CALayer *layer,CCPStockPlate93 *saved) {
    if (saved.color && (!layer.backgroundColor || !CGColorGetAlpha(layer.backgroundColor)))
        layer.backgroundColor=saved.color.CGColor;
    if (saved.opacity && layer.opacity==0) layer.opacity=saved.opacity.floatValue;
    objc_setAssociatedObject(layer,&stockPlateKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
void CCPRestoreModuleBackgrounds(void) {
    if (!edited) return;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    for (CALayer *layer in edited.allObjects)
        restore(layer,objc_getAssociatedObject(layer,&stockPlateKey));
    [edited removeAllObjects];
    [CATransaction commit];
}
// A previously empty material may become a video host after layout.
void CCPPrepareVideoHost93(CALayer *layer) {
    CCPStockPlate93 *saved=objc_getAssociatedObject(layer,&stockPlateKey);
    if (!saved.opacity) return;
    if (!layer.opacity) layer.opacity=saved.opacity.floatValue;
    saved.opacity=nil;
}
static BOOL dark(CGColorRef c) {
    if (!c || !CGColorGetAlpha(c)) return NO;
    size_t n=CGColorGetNumberOfComponents(c);
    const CGFloat *a=CGColorGetComponents(c);
    CGColorSpaceModel model=CGColorSpaceGetModel(CGColorGetColorSpace(c));
    if (model==kCGColorSpaceModelMonochrome && n==2) return CCPDarkPlate93(a[0],a[0],a[0],a[1]);
    return model==kCGColorSpaceModelRGB && n==4 && CCPDarkPlate93(a[0],a[1],a[2],a[3]);
}
static BOOL foreground(id obj) {
    return [obj isKindOfClass:UIControl.class] || [obj isKindOfClass:UIImageView.class] ||
           [obj isKindOfClass:UILabel.class] || CCNamed(obj,@"Glyph") || CCNamed(obj,@"Icon") ||
           CCNamed(obj,@"Symbol") || CCNamed(obj,@"Artwork") || CCNamed(obj,@"Foreground");
}
static void clearPlate(CALayer *layer,BOOL backdrop) {
    CCPStockPlate93 *saved=objc_getAssociatedObject(layer,&stockPlateKey);
    CGColorRef color=layer.backgroundColor;
    BOOL painted=color && CGColorGetAlpha(color)>0;
    BOOL black=painted && dark(color);
    BOOL mute=CCPBackdropLeaf93(backdrop,layer.contents!=nil,layer.sublayers.count!=0,
                                NO,painted && !black);
    if (!black && !mute && !saved) return;
    if (!saved) {
        saved=[CCPStockPlate93 new];
        objc_setAssociatedObject(layer,&stockPlateKey,saved,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (!edited) edited=[NSHashTable weakObjectsHashTable];
        [edited addObject:layer];
    }
    if (black) {
        saved.color=[UIColor colorWithCGColor:color];
        layer.backgroundColor=nil;
    } else if (painted) saved.color=nil;
    if (mute && layer.opacity!=0) {
        saved.opacity=@(layer.opacity);
        layer.opacity=0;
    } else if (!mute && saved.opacity) {
        if (layer.opacity==0) layer.opacity=saved.opacity.floatValue;
        saved.opacity=nil;
    }
}
static BOOL material(id obj) {
    return CCNamed(obj,@"MaterialView") || CCNamed(obj,@"ModuleBackgroundView") ||
           CCNamed(obj,@"BackdropView") || [obj isKindOfClass:UIVisualEffectView.class];
}
// Limit traversal to the module's own material. Do not walk the content
// controller, glyph containers, fill tracks, custom art or video surfaces.
static void backing(CALayer *layer,int depth) {
    if (!layer || depth<0) return;
    id view=layer.delegate;
    if (foreground(view) || foreground(layer) || [layer isKindOfClass:CAShapeLayer.class] ||
        [layer isKindOfClass:CATextLayer.class] || [layer.name hasPrefix:@"CCP"]) {
        CCPStockPlate93 *old=objc_getAssociatedObject(layer,&stockPlateKey);
        if (old) restore(layer,old);
        return;
    }
    BOOL backdrop=CCNamed(layer,@"BackdropLayer") || CCNamed(view,@"BackdropView") ||
                  CCNamed(layer,@"MaterialLayer") || CCNamed(view,@"MaterialView");
    clearPlate(layer,backdrop);
    for (CALayer *child in layer.sublayers) {
        id item=child.delegate;
        BOOL plain=(!item || [item class]==UIView.class) && !child.contents &&
            fabs(child.bounds.size.width-layer.bounds.size.width)<=2 &&
            fabs(child.bounds.size.height-layer.bounds.size.height)<=2;
        if (material(item) || CCNamed(child,@"BackdropLayer") || CCNamed(child,@"MaterialLayer") ||
            CCNamed(item,@"TintView") || CCNamed(item,@"VisualEffectSubview") || plain)
            backing(child,depth-1);
    }
}
void CCPModuleBackground(UIView *host,BOOL slider) {
    if (!CCFlag(CCActive(),@"ccbHideModuleBackground") || !NSThread.isMainThread) return;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    @try {
        if (material(host)) { backing(host.layer,5); return; }
        clearPlate(host.layer,NO);
        NSString *key=slider?@"backgroundView":@"moduleMaterialView";
        id plate=nil;
        if ([host respondsToSelector:NSSelectorFromString(key)] ||
            class_getInstanceVariable(host.class,slider?"_backgroundView":"_moduleMaterialView"))
            plate=CCField(host,key);
        if (![plate isKindOfClass:UIView.class] || plate==host || ![plate isDescendantOfView:host]) plate=nil;
        if (plate) backing([plate layer],5);
        // Some button modules own their normal platter directly. Leave
        // highlightedBackgroundView, the glyph and all selected fills alone.
        if (!slider && CCNamed(host,@"CCUIButtonModuleView")) {
            for (NSString *field in @[@"normalStateBackgroundView",@"backgroundView"]) {
                if (![host respondsToSelector:NSSelectorFromString(field)]) continue;
                UIView *normal=CCField(host,field);
                if ([normal isKindOfClass:UIView.class] && normal!=host &&
                    [normal isDescendantOfView:host]) backing(normal.layer,4);
            }
        }
        for (UIView *child in host.subviews) {
            if (child==plate || !material(child)) continue;
            if (slider && !CCNamed(child,@"MaterialView")) continue;
            if (fabs(child.bounds.size.width-host.bounds.size.width)>4 ||
                fabs(child.bounds.size.height-host.bounds.size.height)>4) continue;
            backing(child.layer,5);
        }
    } @finally { [CATransaction commit]; }
}
