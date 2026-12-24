#import "ModuleGIFRuntime.h"
#import "SliderTheme.h"
#import "LeftGlyph.h"
#import "ModuleGIFTargets.h"
#import "ModuleGIFReuse119.h"
#import "StackOptions.h"
#import "ConnectionTile.h"
#import <notify.h>

#define CCGIFVisibility "com.saoqiang.controllcenter.moduleGIF.visible81"
static __weak UIView *panel,*buttonHosts[CCGIFCount];
static const CCGIFMask buttonMask=UINT64_MAX<<CCGIFFlashlight;
static CCGIFMask wantedButtons,attachedButtons,activeSlots,onVariants,offVariants;
static CCGIFMask badgeWanted,badgeAttached,badgeReady,badgeOn,badgeOff;
static BOOL observing(int slot) { return ((onVariants|offVariants|badgeOn|badgeOff)&CCGIFBit(slot))!=0; }
static BOOL buttonLoadQueued,collecting119;
static NSMutableDictionary<NSString *,NSNumber *> *moduleSlots;
static BOOL shown,remote,queued,configured,obscured;
static void configureBoth(void);
static void prepareVisiblePair(void);
static int channel=-1;
static NSString *tokens[CCGIFCount];
static CCPModuleFrames *frames[CCGIFCount];
static CCGIFProfile profile;
static BOOL critical114;
static CFTimeInterval epoch;
static CGFloat scales[CCGIFCount],offsetX[CCGIFCount],offsetY[CCGIFCount];
static NSHashTable<UIView *> *hosts;
static CCGIFMask ready,dirty;
typedef struct { double scale,x,y; } CCPBadgeLayout;
static CCPBadgeLayout badgeLayout[CCGIFCount];
static CCPModuleFrames *badgeFrames[CCGIFCount];
static NSString *badgeTokens[CCGIFCount];
static char bindingKey;
static char radioOwnerKey;
BOOL CCPGIFHasRadios(void) {return ((ready|onVariants|offVariants)&63u)!=0;}
static void queueSelection(void) {
    if (buttonLoadQueued || collecting119) return;
    buttonLoadQueued=YES;
    dispatch_async(dispatch_get_main_queue(),^{
        buttonLoadQueued=NO;
        if (shown && configured && !remote) {
            configureBoth();
            // A quick reversal can cancel the only pending read, so there
            // may be no completion left to re-arm the original state.
            prepareVisiblePair();
        }
    });
}
void CCPGIFObserve(int slot,BOOL active) {
    if (!observing(slot)) return;
    CCGIFMask bit=CCGIFBit(slot);
    if (((activeSlots&bit)!=0)==(active!=NO)) return;
    if (active) activeSlots|=bit;else activeSlots&=~bit;
    queueSelection();
}
static BOOL readFlag(id item,NSString *name,BOOL fallback) {
    if (![item respondsToSelector:NSSelectorFromString(name)]) return fallback;
    id n=CCField(item,name);
    return [n isKindOfClass:NSNumber.class]?[n boolValue]:fallback;
}

// The clip is a plain layer. It cannot intercept a tap, a pan or an accessibility action.
@interface CCPGIFBinding : NSObject
@property(nonatomic) int slot;
@property(nonatomic,weak) CALayer *single;
@property(nonatomic) NSUInteger originalCount,childCount;
@property(nonatomic,strong) CALayer *clip,*image,*badge;
@property(nonatomic,strong) NSMapTable<CALayer *,NSNumber *> *hidden;
@property(nonatomic,strong) NSMapTable<CALayer *,CALayer *> *shields;
- (void)conceal:(NSArray<CALayer *> *)originals;
@end
@implementation CCPGIFBinding
- (instancetype)init {
    if ((self=[super init])) {
        _hidden=[NSMapTable weakToStrongObjectsMapTable];
        _clip=[CALayer layer];_clip.name=@"CCPModuleGIFClip";
        _clip.zPosition=6;_image=[CALayer layer];_image.contentsGravity=kCAGravityResizeAspect;
        [_clip addSublayer:_image];
    }
    return self;
}
- (void)conceal:(NSArray<CALayer *> *)originals {
    self.originalCount=originals.count;
    self.single=originals.count==1 ? originals.firstObject : nil;
    // For the two stateful round buttons, UIKit animates the opacity of
    // separate normal/selected glyphs. Mask only those exact glyph layers.
    // Never replace an existing mask, or restore over a newer system mask.
    BOOL radioPair=_slot==CCPData || _slot==CCPDrop;
    for (CALayer *layer in _shields.keyEnumerator.allObjects) {
        CALayer *ours=[_shields objectForKey:layer];
        if (radioPair && [originals containsObject:layer] && layer.mask==ours) continue;
        if (layer.mask==ours) layer.mask=nil;
        [_shields removeObjectForKey:layer];
    }
    for (CALayer *layer in _hidden.keyEnumerator.allObjects) {
        if ([originals containsObject:layer]) continue;
        if (layer.opacity==0) layer.opacity=[_hidden objectForKey:layer].floatValue;
        [_hidden removeObjectForKey:layer];
    }
    for (CALayer *layer in originals) {
        if (radioPair && ![_hidden objectForKey:layer]) {
            if ([_shields objectForKey:layer]) continue;
            if (!layer.mask) {
                if (!_shields) _shields=[NSMapTable weakToStrongObjectsMapTable];
                CALayer *blank=[CALayer layer];
                blank.opacity=0;
                [_shields setObject:blank forKey:layer];
                layer.mask=blank;
                continue;
            }
        }
        if (layer.opacity<=0) continue;
        [_hidden setObject:@(layer.opacity) forKey:layer];
        layer.opacity=0;
    }
}
@end
BOOL CCPGIFReady(int slot) {return (ready & CCGIFBit(slot))!=0;}
void CCPGIFClear(UIView *host) {
    if (!host || !hosts) return;
    CCPGIFBinding *b=objc_getAssociatedObject(host,&bindingKey);
    if (!b) return;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    [b conceal:nil];[b.image removeAllAnimations];[b.badge removeAllAnimations];[b.clip removeFromSuperlayer];
    objc_setAssociatedObject(host,&bindingKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [hosts removeObject:host];
    if (!hosts.count) hosts=nil;
    [CATransaction commit];
}
void CCPGIFClearUnder(UIView *ancestor) {
    if (!ancestor || !hosts) return;
    for (UIView *v in hosts.allObjects)
        if (v==ancestor || [v isDescendantOfView:ancestor]) CCPGIFClear(v);
}
// Reuse the stable one-glyph case only while the original is attached,
// still transparent and its host has the same children. On state changes
// the owner always asks for a fresh scan. No time-based polling.
static BOOL reusable(CCPGIFBinding *b,UIView *host,NSArray *originals,BOOL discover) {
    if (b.originalCount==0) return !discover && !originals.count;
    CALayer *symbol=b.single;
    if (!symbol || b.childCount!=host.layer.sublayers.count) return NO;
    CALayer *shield=[b.shields objectForKey:symbol];
    if (shield ? symbol.mask!=shield : symbol.opacity!=0) return NO;
    if (!discover) return originals.count==1 && originals.firstObject==symbol;
    for (CALayer *p=symbol.superlayer;p;p=p.superlayer) if (p==host.layer) return YES;
    return NO;
}
typedef enum { GIFExplicit, GIFRadio, GIFButton, GIFTrack, GIFLeft } GlyphSource;
static NSArray *discoverGlyphs(UIView *host,GlyphSource source,CGRect anchor);
static void mountImages(UIView *host,int slot,CGRect anchor,NSArray<CALayer *> *originals,
                        GlyphSource source,BOOL force,NSArray<CALayer *> *marks,CCGIFBox mark) {
    BOOL left=source==GIFLeft;
    BOOL primary=CCPGIFReady(slot) && (!left || originals!=nil);
    BOOL badge=left && marks && (badgeReady&CCGIFBit(slot));
    if ((!primary && !badge) || !host.window || CGRectIsEmpty(host.bounds) ||
        (primary && CGRectIsEmpty(anchor))) {CCPGIFClear(host);return;}
    if (!primary) originals=nil;
    if (!badge) marks=nil;
    CCPGIFBinding *b=objc_getAssociatedObject(host,&bindingKey);
    CGRect bounds=host.bounds;
    CGFloat radius=source==GIFRadio?MIN(bounds.size.width,bounds.size.height)/2:host.layer.cornerRadius;
    BOOL discover=source!=GIFExplicit && !left;
    CGRect target=!primary?CGRectMake(0,0,0,0):left?
        CCGIFLeftFrame(bounds.size,anchor,scales[slot],offsetX[slot],offsetY[slot]):
        CCGIFRect(bounds.size,anchor,scales[slot],offsetX[slot],offsetY[slot]);
    CCPBadgeLayout offset=badgeLayout[slot];
    CGRect second=badge?CCGIFRightFrame(bounds.size,mark,offset.scale,offset.x,offset.y):CGRectMake(0,0,0,0);
    BOOL attached=b && b.slot==slot && b.clip.superlayer==host.layer;
    BOOL same=attached && b.image.contents==(primary?(__bridge id)frames[slot].layerImage:nil);
    BOOL sameBadge=attached && (badge?(b.badge && b.badge.superlayer==b.clip &&
        b.badge.contents==(__bridge id)badgeFrames[slot].layerImage):!b.badge);
    if (same && sameBadge && !force && CGRectEqualToRect(bounds,b.clip.frame) && b.clip.cornerRadius==radius &&
        CGRectEqualToRect(b.image.frame,target) && (!badge || CGRectEqualToRect(b.badge.frame,second)) &&
        (left ? CCPWideMasks(host.layer,originals,marks,b.shields,NO) :
         (!(slot>=CCGIFFlashlight && b.shields.count) && reusable(b,host,originals,discover)))) return;
    if (discover) originals=discoverGlyphs(host,source,anchor);
    [CATransaction begin];[CATransaction setDisableActions:YES];
    if (!b) {
        b=[CCPGIFBinding new];
        objc_setAssociatedObject(host,&bindingKey,b,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (!hosts) hosts=[NSHashTable weakObjectsHashTable];
        [hosts addObject:host];
    }
    if (b.slot!=slot && b.shields.count) [b conceal:nil];
    b.slot=slot;
    if (left) {
        if (b.hidden.count || b.originalCount) [b conceal:nil];
        if (!b.shields) b.shields=[NSMapTable weakToStrongObjectsMapTable];
        if (!CCPWideMasks(host.layer,originals,marks,b.shields,YES)) {
            // A foreign mask on one independent image must not turn off
            // a usable GIF on the other side. Never replace the foreign mask.
            if (primary && badge && CCPWideMasks(host.layer,originals,nil,b.shields,YES)) badge=NO;
            else if (primary && badge && CCPWideMasks(host.layer,nil,marks,b.shields,YES)) primary=NO;
            else {CCPGIFClear(host);[CATransaction commit];return;}
        }
    }
    if (b.clip.superlayer!=host.layer) [host.layer addSublayer:b.clip];
    if (!CGRectEqualToRect(bounds,b.clip.frame)) b.clip.frame=bounds;
    if (b.clip.cornerRadius!=radius) b.clip.cornerRadius=radius;
    BOOL clip=primary && CCGIFNeedsClip(bounds.size.width,bounds.size.height,radius,
                            CGRectGetMinX(target),CGRectGetMinY(target),target.size.width);
    if (badge) clip|=CCGIFNeedsClip(bounds.size.width,bounds.size.height,radius,
                            CGRectGetMinX(second),CGRectGetMinY(second),second.size.width);
    if (b.clip.masksToBounds!=clip) b.clip.masksToBounds=clip;
    if (!CGRectEqualToRect(b.image.frame,target)) b.image.frame=target;
    if (!primary) { [b.image removeAllAnimations];b.image.contents=nil; }
    else if (!same) [frames[slot] display:b.image profile:profile epoch:epoch];
    if (badge) {
        if (!b.badge) {
            b.badge=[CALayer layer];b.badge.name=@"CCPModuleGIFRight";
            b.badge.contentsGravity=kCAGravityResizeAspect;
        }
        if (b.badge.superlayer!=b.clip) [b.clip addSublayer:b.badge];
        if (!CGRectEqualToRect(b.badge.frame,second)) b.badge.frame=second;
        if (!sameBadge) [badgeFrames[slot] display:b.badge profile:profile epoch:epoch];
    } else if (b.badge) {
        [b.badge removeAllAnimations];[b.badge removeFromSuperlayer];b.badge=nil;
    }
    if (!left && (originals.count || b.originalCount || b.hidden.count || b.shields.count)) [b conceal:originals];
    b.childCount=host.layer.sublayers.count;
    [CATransaction commit];
}
static void mount(UIView *host,int slot,CGRect anchor,NSArray<CALayer *> *originals,GlyphSource source,BOOL force) {
    mountImages(host,slot,anchor,originals,source,force,nil,(CCGIFBox){0});
}
static int radio(UIView *view) {
    UIResponder *r=view;
    for (int i=0;r && i<18;i++,r=r.nextResponder) {
        if (![r isKindOfClass:UIViewController.class]) continue;
        NSString *name=NSStringFromClass(r.class);
        if (![name containsString:@"Connectivity"]) continue;
        if ([name containsString:@"Airplane"]) return CCPPlane;
        if ([name containsString:@"Cellular"] || [name containsString:@"MobileData"]) return CCPData;
        if ([name containsString:@"Bluetooth"]) return CCPBluetooth;
        if ([name localizedCaseInsensitiveContainsString:@"wifi"]) return CCPWifi;
        if ([name containsString:@"AirDrop"]) return CCPDrop;
        if ([name containsString:@"Hotspot"]) return CCPHotspot;
    }
    return -1;
}
// Collect only glyph views. Never suppress the button, label, selected disc, video or material.
static BOOL decoration(UIView *v) {
    return [v isKindOfClass:UILabel.class] || CCNamed(v,@"Background") || CCNamed(v,@"Material") ||
        CCNamed(v,@"Backdrop") || CCNamed(v,@"CCPVideo") || CCNamed(v,@"CCVTileTint") ||
        CCNamed(v,@"CCVMark") || CCNamed(v,@"FillView") || CCNamed(v,@"TrackImage") ||
        CCNamed(v,@"DiscView") || CCNamed(v,@"Highlight") || CCNamed(v,@"Shadow") ||
        CCNamed(v,@"Readout") || CCNamed(v,@"Artwork");
}
static BOOL namedGlyph(UIView *v) {
    return CCNamed(v,@"Glyph") || CCNamed(v,@"CAPackage") || CCNamed(v,@"IconView") ||
           CCNamed(v,@"AnimationContainer");
}
// Some glyph containers include a state disc or label. Descend into those
// containers and look for the symbol itself instead of hiding the group.
static BOOL hasChrome(UIView *v,int depth) {
    if (!depth) return NO;
    for (UIView *child in v.subviews)
        if (decoration(child) || [child isKindOfClass:UIControl.class] || hasChrome(child,depth-1)) return YES;
    return NO;
}
// An anonymous image is only a fallback. Constrain its size and position so
// full-tile artwork, status indicators and selected backgrounds stay visible.
static BOOL iconImage(UIView *v,UIView *host,CGRect anchor) {
    if (![v isKindOfClass:UIImageView.class] || hasChrome(v,3)) return NO;
    CGRect r=[v convertRect:v.bounds toView:host];
    CGFloat d=MIN(host.bounds.size.width,host.bounds.size.height);
    return !CGRectIsEmpty(r) && MAX(r.size.width,r.size.height)<=MIN(64,d*.78) &&
        CGRectContainsPoint(anchor,CGPointMake(CGRectGetMidX(r),CGRectGetMidY(r))) &&
        CGRectContainsPoint(r,CGPointMake(CGRectGetMidX(anchor),CGRectGetMidY(anchor)));
}
static void findGlyphs(UIView *parent,int depth,UIView *host,CGRect anchor,NSMutableArray *result,NSMutableArray *images) {
    if (!depth) return;
    for (UIView *v in parent.subviews) {
        if (decoration(v)) continue;
        if (![v isKindOfClass:UIControl.class] && namedGlyph(v) && !hasChrome(v,3)) [result addObject:v.layer];
        else if (iconImage(v,host,anchor)) [images addObject:v.layer];
        else findGlyphs(v,depth-1,host,anchor,result,images);
    }
}
static NSArray *glyphs(UIView *host) {
    NSMutableArray *result=[NSMutableArray array],*images=[NSMutableArray array];
    for (NSString *key in @[@"glyphView",@"glyphImageView",@"selectedGlyphView",@"glyphPackageView",
                              @"normalStateGlyphView",@"selectedStateGlyphView",@"alternateSelectedGlyphView",
                              @"highlightedGlyphView",@"iconView",
                              @"packageView",@"caAnimationContainerView",@"c2AnimationContainerView"]) {
        if (![host respondsToSelector:NSSelectorFromString(key)] &&
            !class_getInstanceVariable(host.class,[@"_" stringByAppendingString:key].UTF8String)) continue;
        UIView *v=CCField(host,key);
        if ([v isKindOfClass:UIView.class] && v!=host && [v isDescendantOfView:host] &&
            ![v isKindOfClass:UIControl.class] && !decoration(v) && !hasChrome(v,3) && ![result containsObject:v.layer])
            [result addObject:v.layer];
    }
    // Selected and normal UIImageViews coexist on iOS 16. Never stop after
    // the first one. In particular, selectedGlyphView can sit in a state disc.
    if (!result.count) findGlyphs(host,5,host,host.bounds,result,images);
    if (!result.count) {
        for (CALayer *layer in host.layer.sublayers) {
            NSString *name=layer.name;
            if (![layer.delegate isKindOfClass:UIView.class] &&
                ![name localizedCaseInsensitiveContainsString:@"background"] &&
                ![name localizedCaseInsensitiveContainsString:@"material"] &&
                ([name localizedCaseInsensitiveContainsString:@"glyph"] ||
                 [name localizedCaseInsensitiveContainsString:@"icon"])) [result addObject:layer];
        }
    }
    return !result.count && images.count==1 ? images : result;
}
BOOL CCPGIFRadioOwner(UIControl *button,int slot) {
    if (!button || !CCPGIFReady(slot) || slot>=6) return NO;
    if (![button isKindOfClass:objc_lookUpClass("CCUIRoundButton")]) {
        __block UIControl *round=nil;
        CCVisit(button,4,^(UIView *v) {
            if (!round && [v isKindOfClass:objc_lookUpClass("CCUIRoundButton")]) round=(UIControl *)v;
        });
        if (round) button=round;
    }
    NSNumber *assigned=objc_getAssociatedObject(button,&radioOwnerKey);
    if (!assigned || assigned.intValue!=slot)
        objc_setAssociatedObject(button,&radioOwnerKey,@(slot),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    CCPGIFRound(button);
    CCPGIFBinding *b=objc_getAssociatedObject(button,&bindingKey);
    return b && b.slot==slot && b.clip.superlayer==button.layer;
}
static void roundGlyph(UIView *view,BOOL force) {
    if (!NSThread.isMainThread || !CCPGIFHasRadios()) return;
    if (CCPGIFRadioMasked(view)) { CCPGIFClear(view);return; }
    int slot=radio(view);
    if (slot<0) {
        NSNumber *owner=objc_getAssociatedObject(view,&radioOwnerKey);
        if (owner && CCController(view,@"Connectivity")) slot=owner.intValue;
    }
    if (observing(slot)) {
        UIViewController *owner=CCController(view,@"Connectivity");
        CCPGIFObserve(slot,readFlag(owner,@"isEnabled",readFlag(view,@"isSelected",NO)));
    }
    if (!CCPGIFReady(slot)) {CCPGIFClear(view);return;}
    CGFloat w=view.bounds.size.width,h=view.bounds.size.height,d=MIN(w,h)*.62;
    mount(view,slot,CGRectMake((w-d)*.5,(h-d)*.5,d,d),nil,GIFRadio,force || slot==CCPData || slot==CCPDrop);
}
void CCPGIFRound(UIView *view) { roundGlyph(view,NO); }
void CCPGIFRoundChanged(UIView *view) {
    roundGlyph(view,YES);
    if (!NSThread.isMainThread || !CCPGIFHasRadios()) return;
    int slot=radio(view);
    if (slot!=CCPData && slot!=CCPDrop) return;
    // Selected artwork may be created by UIKit after the state transition.
    // Reconcile once after it settles. Never touch a detached or recycled view.
    __weak UIView *weakView=view;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,250*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
        UIView *button=weakView;
        if (shown && button.window && radio(button)==slot && CCPGIFHasRadios()) roundGlyph(button,YES);
    });
}
// Read only bundle metadata that iOS has already loaded. A system ID may
// differ from its bundle basename, particularly on iPad and accessibility controls.
static void noteSlot(NSString *key,id metadata) {
    if (![key isKindOfClass:NSString.class] || !key.length || moduleSlots[key]) return;
    NSURL *url=CCField(metadata,@"moduleBundleURL");
    if (![url isKindOfClass:NSURL.class] || !url.isFileURL) return;
    if (CCPVPN112(url.lastPathComponent.UTF8String)) {
        if (!moduleSlots) moduleSlots=[NSMutableDictionary dictionary];
        moduleSlots[key]=@(-3);return;
    }
    if (!CCPValidSystemID(key) || ![url.path.stringByStandardizingPath hasPrefix:@"/System/Library/"]) return;
    int slot=CCGIFTarget(url.lastPathComponent.UTF8String);
    int direct=CCGIFTarget(key.UTF8String);
    if (direct!=-1 && slot!=CCGIFQuickNote) return;
    if (slot>=CCGIFFlashlight) {
        if (!moduleSlots) moduleSlots=[NSMutableDictionary dictionary];
        moduleSlots[key]=@(slot);
    }
}
void CCPGIFNoteModules(NSArray *ids,NSDictionary *instances) {
    if (!NSThread.isMainThread || !wantedButtons || ![instances isKindOfClass:NSDictionary.class]) return;
    for (NSString *key in ids) {
        if (![key isKindOfClass:NSString.class] || !key.length || moduleSlots[key]) continue;
        noteSlot(key,CCField(instances[key],@"metadata"));
    }
}
static void mapVisibleModules(void) {
    id loaded=CCField(CCPActiveModuleManager(),@"moduleInstances");
    if ([loaded isKindOfClass:NSDictionary.class]) loaded=[loaded allValues];
    if ([loaded isKindOfClass:NSArray.class] || [loaded isKindOfClass:NSSet.class])
        for (id item in loaded) {
            id meta=CCField(item,@"metadata");
            noteSlot(CCField(meta,@"moduleIdentifier"),meta);
        }
}
static int identifiedSlot(NSString *name) {
    NSNumber *known=moduleSlots[name];
    if (known.intValue==-3 || CCPVPN112(name.UTF8String)) {
        NSDictionary *settings=CCActive();
        for (int i=CCGIFKnown;i<CCGIFCount;i++)
            if ((wantedButtons&CCGIFBit(i)) && [settings[CCGIFKey(i,@"System")] isEqual:@"CCVPN"]) return i;
        return -1;
    }
    if (known) return known.intValue;
    int slot=CCGIFTarget(name.UTF8String);
    if (slot!=-1 || !CCPValidSystemID(name)) return slot;
    NSDictionary *settings=CCActive();
    for (int i=CCGIFKnown;i<CCGIFCount;i++)
        if ((wantedButtons&CCGIFBit(i)) && [settings[CCGIFKey(i,@"System")] isEqual:name]) return i;
    return -1;
}
static int buttonSlot(UIView *content) {
    for (UIView *p=content.superview;p;p=p.superview) {
        if (!CCNamed(p,@"CCUIContentModuleContainerView")) continue;
        NSString *name=CCField(p,@"moduleIdentifier");
        if (![name isKindOfClass:NSString.class] || !name.length) break;
        int slot=identifiedSlot(name);
        if (slot>=CCGIFFlashlight) return slot;
        if (slot!=-1 || ![name hasPrefix:@"com.apple."]) return -1;
        break;
    }
    if (CCController(content,@"Flashlight")) return CCGIFFlashlight;
    if (CCController(content,@"QRCode") || CCController(content,@"CodeScanner")) return CCGIFQR;
    return -1;
}
// Use the actual icon position where UIKit exposes it. Keep the album
// cover, the transport controls and multi-accessory Home scenes intact.
static UIView *moduleButton(UIView *host) {
    __block UIView *button=nil;
    CCVisit(host,6,^(UIView *v){
        if (!button && CCNamed(v,@"CCUIButtonModuleView")) button=v;
    });
    return button?:host;
}
// A slot publishes both sides in one main-thread turn, including transitions
// to or from a stock glyph. Until then, layout sees only the committed pair.
// The only cross-queue identifiers are integers, never a view or a bitmap.
typedef struct {
    NSUInteger serial;
    unsigned waiting,retried;
    BOOL on;
    NSString *key[2];
    CCPModuleRead *read[2];
    CCPModuleFrames *image[2];
    CCPBadgeLayout layout[2];
} CCPGIFJob;
static CCPGIFJob selections[CCGIFCount];
// Hold at most one visible wide button's opposite pair. This is only
// a fast path. A miss uses the regular cancellable loader. The GIFs
// already on screen remain available until their replacements are ready.
static int spareSlot=-1;
static __weak UIView *spareHost;
static BOOL pairPressure;
static int lastWideSlot=-1;
enum { rotationSlot=10 };
static NSUInteger spareGeneration;
static CCPModuleRead *spareReads[2];
static NSString *spareKeys[2];
static CCPModuleFrames *spares[2];
static void dropPair(void) {
    if (spareSlot<0) return;
    spareGeneration++;
    for (int j=0;j<2;j++) {
        [spareReads[j] cancel];
        spareReads[j]=nil;spares[j]=nil;spareKeys[j]=nil;
    }
    spareHost=nil;spareSlot=-1;
}
static int pairMode(int i,BOOL right,BOOL on) {
    CCGIFMask bit=CCGIFBit(i);
    return right?CCGIFRightMode(i,on,!!(badgeOn&bit),!!(badgeOff&bit)):
        CCGIFMode(i,on,!!(onVariants&bit),!!(offVariants&bit));
}
static NSString *pairKey(NSDictionary *p,int i,BOOL right,int mode) {
    if (right?!(badgeWanted&CCGIFBit(i)):!CCFlag(p,CCGIFGate(i))) return nil;
    return CCGIFToken(p[CCGIFVariant(i,mode,@"Asset")]);
}
static BOOL matchesKey(NSString *a,NSString *b) {
    return a==b || [a isEqual:b];
}
static CCPBadgeLayout pairLayout(NSDictionary *p,int i,int mode) {
    return (CCPBadgeLayout){
        CCNumber(p[CCGIFVariant(i,mode,@"Scale")],100,25,400),
        CCNumber(p[CCGIFVariant(i,mode,@"X")],0,-64,64),
        CCNumber(p[CCGIFVariant(i,mode,@"Y")],0,-64,64)};
}
static BOOL applyPair(int i,BOOL on,NSDictionary *p) {
    if (selections[i].waiting) return NO;
    // Validate both lanes before publishing either one. Never reinterpret
    // an unfinished request as an intentionally empty GIF selection.
    for (int j=0;j<2;j++) {
        NSString *next=pairKey(p,i,j,pairMode(i,j,on));
        NSString *current=j?badgeTokens[i]:tokens[i];
        if (matchesKey(next,current)) continue;
        if (!matchesKey(next,spareKeys[j]) || (next && !spares[j])) return NO;
    }
    CCGIFMask bit=CCGIFBit(i);
    for (int j=0;j<2;j++) {
        int mode=pairMode(i,j,on);
        NSString *next=pairKey(p,i,j,mode);
        NSString *current=j?badgeTokens[i]:tokens[i];
        if (!matchesKey(next,current)) {
            CCPModuleFrames *old=j?badgeFrames[i]:frames[i];
            if (j) {
                badgeTokens[i]=next;badgeFrames[i]=spares[j];
                if (next) badgeReady|=bit;else badgeReady&=~bit;
            } else {
                tokens[i]=next;frames[i]=spares[j];
                if (next) ready|=bit;else ready&=~bit;
            }
            spareKeys[j]=current;spares[j]=old;
        }
        if (!next) continue;
        CCPBadgeLayout box=pairLayout(p,i,mode);
        if (j) badgeLayout[i]=box;
        else {
            scales[i]=box.scale;
            offsetX[i]=box.x;offsetY[i]=box.y;
        }
    }
    return YES;
}
static void updatePair(UIView *host,int i,BOOL wide,BOOL changed) {
    if (!wide || !observing(i) || !CCGIFHasRight(i) || !shown ||
        !configured || obscured || pairPressure || profile!=CCGIFNormal) {
        if (spareSlot==i) dropPair();
        return;
    }
    if (changed && ((ready|badgeReady)&CCGIFBit(i))) lastWideSlot=i;
    BOOL on=!!(activeSlots&CCGIFBit(i));
    if (spareSlot==i && spareHost==host) {
        if (changed && !applyPair(i,on,CCActive())) dropPair();
        return;
    }
    // Initially prefer Orientation Lock. Once the user toggles a wide
    // button, keep the spare pair there instead of following layout order.
    int preferred=lastWideSlot<0?rotationSlot:lastWideSlot;
    if (spareSlot>=0 && spareHost.window && spareSlot!=i && i!=preferred) return;
    if (spareSlot==i || (i==preferred && changed)) dropPair();
    if (selections[i].waiting) return;
    NSDictionary *p=CCActive();
    for (int j=0;j<2;j++) {
        NSString *key=pairKey(p,i,j,pairMode(i,j,on));
        if (!matchesKey(key,j?badgeTokens[i]:tokens[i])) return;
        if (key && !(j?badgeFrames[i]:frames[i])) return;
    }
    dropPair();
    spareHost=host;spareSlot=i;
    NSUInteger serial=++spareGeneration;
    for (int j=0;j<2;j++) {
        NSString *other=pairKey(p,i,j,pairMode(i,j,!on));
        if (!other || matchesKey(other,j?badgeTokens[i]:tokens[i])) continue;
        spareKeys[j]=other;
        spareReads[j]=[CCPModuleFrames prefetch:other completion:^(CCPModuleFrames *asset){
            if (serial!=spareGeneration) return;
            spareReads[j]=nil;
            if (pairPressure || !shown || !spareHost.window) {dropPair();return;}
            if (!asset) {
                // A partial pair cannot switch immediately. Suppress repeated
                // speculation on ordinary layout callbacks until the next tap.
                [spareReads[1-j] cancel];
                spareReads[1-j]=nil;
                spares[1-j]=nil;
                ++spareGeneration;
                return;
            }
            spares[j]=asset;
        }];
    }
}

// A stock side has no completion to prime its alternate. Reuse only
// recorded hosts, even during a fast reversal or after memory recovery.
static void prepareVisiblePair(void) {
    if (spareHost || !shown || !configured || remote || !panel || pairPressure ||
        obscured || profile!=CCGIFNormal) return;
    CCGIFMask watch=wantedButtons & (onVariants|offVariants|badgeOn|badgeOff);
    int preferred=lastWideSlot<0?rotationSlot:lastWideSlot;
    for (int k=CCGIFFlashlight-1;watch && k<CCGIFKnown;k++) {
        int i=k<CCGIFFlashlight?preferred:k;
        CCGIFMask bit=CCGIFBit(i);
        if (!(watch&bit)) continue;
        watch&=~bit;
        if (!CCGIFHasRight(i) || selections[i].waiting) continue;
        UIView *host=buttonHosts[i];
        if (!host.window || CCExpanded(host) || ![host isDescendantOfView:panel] ||
            !CCGIFWideButton(i,host.bounds.size.width,host.bounds.size.height) || buttonSlot(host)!=i) continue;
        updatePair(host,i,YES,NO);
        if (spareHost) break;
    }
}

static CGRect buttonBox(UIView *v,int slot,NSArray *layers) {
    CGFloat w=v.bounds.size.width,h=v.bounds.size.height,d=MIN(36,MIN(w,h)*.46);
    if (CCGIFCorner(slot) || (slot==CCGIFHome && h>110)) return CGRectMake(6,6,25,25);
    for (CALayer *layer in layers) {
        CGRect rect=[layer convertRect:layer.bounds toLayer:v.layer];
        if (!CGRectIsEmpty(rect) && rect.size.width<=64 && rect.size.height<=64 &&
            isfinite(rect.origin.x+rect.origin.y) && CGRectIntersectsRect(v.bounds,rect))
            return CGRectMake(CGRectGetMidX(rect)-d*.5,CGRectGetMidY(rect)-d*.5,d,d);
    }
    CGFloat x=slot==CCGIFFocus && w>h*1.5?h*.5:w*.5;
    return CGRectMake(x-d*.5,(h-d)*.5,d,d);
}
static BOOL toggleState(UIView *button,int slot) {
    if (slot==15) return NSProcessInfo.processInfo.lowPowerModeEnabled;
    UIViewController *owner=CCController(button,@"ModuleViewController");
    NSString *flag=nil;
    switch (slot) {
        case CCGIFFlashlight:flag=@"isTorchOn";break;
        case 11:flag=@"isMirroring";break;
        case CCGIFRecord:flag=@"isRecording";break;
        case 17:flag=@"isListening";break;
        case 20:case 22:flag=@"isRunning";break;
        default:break;
    }
    if (flag && (readFlag(button,flag,NO) || readFlag(owner,flag,NO))) return YES;
    if (slot==CCGIFFlashlight && (readFlag(button,@"isFlashlightOn",NO) || readFlag(owner,@"isFlashlightOn",NO))) return YES;
    if (slot==CCGIFFocus && ![button isKindOfClass:UIControl.class]) {
        __block BOOL found=NO;
        CCVisit(button,5,^(UIView *v) {
            if (!found && (CCNamed(v,@"RoundButton") || CCNamed(v,@"ActivityControl")))
                found=readFlag(v,@"isSelected",NO) || readFlag(v,@"isActive",NO);
        });
        if (found) return YES;
    }
    return readFlag(button,@"isSelected",NO) || readFlag(button,@"isOn",NO) ||
           readFlag(owner,@"isSelected",NO) || readFlag(owner,@"isOn",NO) ||
           ((button.accessibilityTraits & UIAccessibilityTraitSelected)!=0);
}
static void attachButton(UIView *content,int slot) {
    if (content==spareHost && (slot!=spareSlot || !content.window || CCExpanded(content))) dropPair();
    if (slot<CCGIFFlashlight || slot>=CCGIFCount || !content.window ||
        !(wantedButtons&CCGIFBit(slot)) || CCExpanded(content)) {
        CCPGIFClear(content);return;
    }
    CGFloat w=content.bounds.size.width,h=content.bounds.size.height;
    BOOL corner=CCGIFCorner(slot) || (slot==CCGIFHome && h>110);
    if (w<16 || h<16 || (corner?(w>480 || h>390):(w>320 || h>210))) {
        if (content==spareHost) dropPair();
        CCPGIFClear(content);return;
    }
    BOOL wide=!corner && CCGIFWideButton(slot,w,h);
    CCGIFMask bit=CCGIFBit(slot);
    BOOL wantMark=wide && (badgeWanted&bit);
    if (((badgeAttached&bit)!=0)!=wantMark) {
        if (wantMark) badgeAttached|=bit;else badgeAttached&=~bit;
        queueSelection();
    }
    buttonHosts[slot]=content;
    if (!(attachedButtons&CCGIFBit(slot))) {
        attachedButtons|=CCGIFBit(slot);
        queueSelection();
    }
    UIView *button=corner?nil:moduleButton(content);
    BOOL previous=!!(activeSlots&bit);
    if (observing(slot)) CCPGIFObserve(slot,toggleState(button,slot));
    updatePair(content,slot,wide,previous!=!!(activeSlots&bit));
    BOOL primary=CCPGIFReady(slot);
    BOOL badge=wantMark && (badgeReady&bit);
    if (!primary && !badge) {CCPGIFClear(content);return;}
    NSArray *originals=corner?nil:glyphs(button);
    if (wide) {
        NSMutableArray *art=[NSMutableArray array],*marks=badge?[NSMutableArray array]:nil;
        CGRect left;
        CCGIFBox mark;
        BOOL hasLeft=CCPWideGlyphs(content,button,originals,art,&left,marks,&mark,CCGIFHasRight(slot));
        // A catalog button can have no decorated badge. In that case add
        // only the requested mark and do not touch a label or a control.
        if (hasLeft || badge || CCGIFHasRight(slot)) {
            if (CGRectIsEmpty(left)) {
                CCGIFBox a=CCGIFLeftAnchor(w,h);
                left=CGRectMake(a.x,a.y,a.side,a.side);
            }
            mountImages(content,slot,left,primary?art:nil,GIFLeft,NO,marks,mark);
            return;
        }
        if (CGRectIsEmpty(left)) {CCPGIFClear(content);return;}
    }
    CGRect box=buttonBox(content,slot,originals);
    // A module can contain secondary controls. Limit replacement to the
    // primary icon. Preserve every text label, meter, button and background.
    if (originals.count>1) {
        NSMutableArray *primary=[NSMutableArray array];
        for (CALayer *l in originals) {
            CGRect r=[l convertRect:l.bounds toLayer:content.layer];
            if (CGRectContainsPoint(box,CGPointMake(CGRectGetMidX(r),CGRectGetMidY(r)))) [primary addObject:l];
        }
        originals=primary;
    }
    mount(content,slot,box,originals,GIFExplicit,NO);
}
void CCPGIFButton(UIView *content) {
    if (!NSThread.isMainThread || !wantedButtons) return;
    attachButton(content,buttonSlot(content));
}
void CCPGIFButtonLayout(UIView *button) {
    if (!NSThread.isMainThread || !wantedButtons) return;
    for (UIView *v=button.superview;v;v=v.superview) {
        if (!CCNamed(v,@"CCUIContentModuleContentContainerView")) continue;
        CCPGIFBinding *b=objc_getAssociatedObject(v,&bindingKey);
        if ((b && b.slot>=CCGIFFlashlight) || ((onVariants|offVariants|badgeOn|badgeOff)&buttonMask) ||
            (badgeWanted && v.bounds.size.width>=1.60*v.bounds.size.height)) CCPGIFButton(v);
        break;
    }
}
void CCPGIFPackageChanged(UIView *package) {
    static BOOL rebinding;
    if (!NSThread.isMainThread || rebinding || !shown || !configured || !wantedButtons || !package.window) return;
    for (UIView *v=package.superview;v;v=v.superview) {
        if (!CCNamed(v,@"CCUIContentModuleContentContainerView")) continue;
        CCPGIFBinding *b=objc_getAssociatedObject(v,&bindingKey);
        if (b && CCGIFHasRight(b.slot) && CCGIFWideButton(b.slot,v.bounds.size.width,v.bounds.size.height)) {
            rebinding=YES;
            @try {CCPGIFButton(v);}
            @finally {rebinding=NO;}
        }
        break;
    }
}
// UIKit may replace controls between willPresent and didPresent. Only skip
// rediscovery when every requested slot still resolves to its actual owner.
// Validate first, before attaching anything in case we need the full pass.
static CCGIFMask scanButtons119(BOOL samePanel,BOOL radios) {
    UIView *root=panel;
    if (!root || (!wantedButtons && !radios)) return 0;
    if (!radios && CCGIFKnownHosts119(wantedButtons,attachedButtons,samePanel)) {
        CCGIFMask valid=0;
        for (CCGIFMask pending=wantedButtons;pending;pending&=pending-1) {
            int i=__builtin_ctzll(pending);
            UIView *host=buttonHosts[i];
            if (!host.window || host.window!=root.window || ![host isDescendantOfView:root] ||
                CCExpanded(host) || buttonSlot(host)!=i) break;
            valid|=CCGIFBit(i);
        }
        if (valid==wantedButtons) {
            CCGIFMask bound=0;
            for (;valid;valid&=valid-1) {
                int i=__builtin_ctzll(valid);
                UIView *host=buttonHosts[i];
                if (!host) continue;
                attachButton(host,i);
                CCPGIFBinding *b=objc_getAssociatedObject(host,&bindingKey);
                if (b && b.slot==i && b.clip.superlayer==host.layer) bound|=CCGIFBit(i);
            }
            return bound;
        }
    }
    Class content=wantedButtons?objc_lookUpClass("CCUIContentModuleContentContainerView"):Nil;
    Class round=radios?objc_lookUpClass("CCUIRoundButton"):Nil;
    if (content || round) CCVisit(root,28,^(UIView *v){
        if (content && [v isKindOfClass:content]) CCPGIFButton(v);
        if (round && [v isKindOfClass:round]) CCPGIFRound(v);
    });
    return 0;
}
void CCPGIFSplit(UIView *tile,UIView *symbol,int slot,CGRect disc) {
    if (!CCPGIFReady(slot)) { CCPGIFClear(tile);return; }
    mount(tile,slot,CGRectInset(disc,.15*disc.size.width,.15*disc.size.height),symbol?@[symbol.layer]:nil,GIFExplicit,NO);
}
void CCPGIFSlider(UIView *host,int slot,CGRect glyph,BOOL show,BOOL fallback) {
    if (!show || !CCPGIFReady(slot)) { CCPGIFClear(host);return; }
    mount(host,slot,glyph,nil,fallback?GIFTrack:GIFExplicit,NO);
}
static NSArray *discoverGlyphs(UIView *host,GlyphSource source,CGRect glyph) {
    if (source==GIFRadio) return glyphs(host);
    NSMutableArray *originals=[NSMutableArray array];
    CCVisit(host,5,^(UIView *v) {
        if (v==host || [v isKindOfClass:UIControl.class] ||
            CCInside(v,@"SliderReadout") || CCInside(v,@"CCPVolumeFace") ||
            CCInside(v,@"CCPLevelArtwork")) return;
        for (UIView *p=v;p && p!=host;p=p.superview) if (decoration(p)) return;
        if ((namedGlyph(v) && !hasChrome(v,3)) || iconImage(v,host,glyph)) {
            CGRect r=[v convertRect:v.bounds toView:host];
            if (r.size.width<=64 && r.size.height<=64 && CGRectIntersectsRect(r,glyph)) [originals addObject:v.layer];
        }
    });
    return originals;
}
UIView *CCPGIFTransitionIcon(int slot,BOOL active,BOOL expanded) {
    if (!CCPGIFReady(slot) || slot>=6) return nil;
    UIView *v=[[UIView alloc] initWithFrame:CGRectMake(0,0,62,62)];
    v.userInteractionEnabled=NO;v.accessibilityElementsHidden=YES;
    v.layer.cornerRadius=31;v.clipsToBounds=YES;
    NSDictionary *p=CCActive();
    BOOL hide=CCFlag(p,@"ccbConnectivityHideMaskEnabled") && !(active && CCFlag(p,@"ccbConnectivityHideMaskMode"));
    UIColor *color=slot==CCPPlane?UIColor.systemOrangeColor:
        (slot==CCPData || slot==CCPHotspot)?UIColor.systemGreenColor:UIColor.systemBlueColor;
    if (!hide) v.backgroundColor=active && expanded?color:[UIColor colorWithWhite:1 alpha:.14];
    CALayer *image=[CALayer layer];
    CGFloat edge=expanded?38.44:43.4;
    image.frame=CCGIFRect(v.bounds.size,CGRectMake(31-edge/2,31-edge/2,edge,edge),scales[slot],offsetX[slot],offsetY[slot]);
    [v.layer addSublayer:image];[frames[slot] display:image profile:profile epoch:epoch];
    return v;
}
static void requestRefresh(CCGIFMask mask) {
    if (!mask) return;
    dirty|=mask;
    if (queued) return;
    queued=YES;
    dispatch_async(dispatch_get_main_queue(),^{
        CCGIFMask changes=dirty;dirty=0;queued=NO;
        UIView *root=panel;
        BOOL sliders=changes&((1u<<CCGIFVolume)|(1u<<CCGIFBrightness));
        if (sliders) {
            CCPRefreshGIFSliders((unsigned)changes);
            CCLevelThemeRefreshFaces();
        }
        if (!shown || !root || !(changes&(63u|buttonMask))) return;
        CCGIFMask found=(changes&63u)?CCPRefreshGIFConnections():0;
        // Use the native owners first. Discover new hosts only if the
        // expected control was missing, replaced or not yet attached.
        changes &= (ready|badgeReady) & ~found;
        for (int slot=CCGIFFlashlight;slot<CCGIFCount;slot++) {
            if (!(changes&CCGIFBit(slot))) continue;
            UIView *known=buttonHosts[slot];
            if (!known.window || ![known isDescendantOfView:root]) continue;
            CCPGIFButton(known);
            CCPGIFBinding *b=objc_getAssociatedObject(known,&bindingKey);
            if (b && b.slot==slot) changes&=~CCGIFBit(slot);
        }
        if (!(changes&(63u|buttonMask))) return;
        Class round=objc_lookUpClass("CCUIRoundButton");
        Class content=objc_lookUpClass("CCUIContentModuleContentContainerView");
        CCVisit(root,28,^(UIView *v){
            if (changes&63u) {
                if (round && [v isKindOfClass:round]) CCPGIFRound(v);
            }
            if ((changes&buttonMask) && content && [v isKindOfClass:content])
                CCPGIFButton(v);
        });
    });
}
// Both sides share the module's real state and frame cache. Selection,
// cancellation, transforms and fallback are independent for each side.
static void refreshRemaining(UIView *view,int slot) {
    CCGIFMask bit=CCGIFBit(slot);
    if (shown && (wantedButtons&bit) && ((ready|badgeReady)&bit) && view.window)
        CCPGIFButton(view);
    else CCPGIFClear(view);
}
static void renderSelection(int i,BOOL removed) {
    // Commit a visible wide pair before another tap can arrive between
    // updating the model and installing its corresponding animations.
    UIView *painted=nil;
    if (shown && !remote && panel && CCGIFHasRight(i) && (wantedButtons&CCGIFBit(i))) {
        UIView *v=buttonHosts[i];
        if (v.window && !CCExpanded(v) && [v isDescendantOfView:panel] &&
            CCGIFWideButton(i,v.bounds.size.width,v.bounds.size.height) && buttonSlot(v)==i) {
            attachButton(v,i);
            painted=v;
        }
    }
    // A completely removed pair will no longer be in requestRefresh's ready
    // mask. Restore the original icon in the same transaction in that case.
    if (removed) {
        for (UIView *v in hosts.allObjects) {
            CCPGIFBinding *b=objc_getAssociatedObject(v,&bindingKey);
            if (v!=painted && b && b.slot==i) refreshRemaining(v,i);
        }
    }
    if (!painted) requestRefresh(CCGIFBit(i));
}
static void clearSelectionHosts(void) {
    // One pass per close, including all hosts that share a slot.
    for (UIView *v in hosts.allObjects) CCPGIFClear(v);
}
static void cancelSelection(CCPGIFJob *job) {
    ++job->serial;
    job->waiting=job->retried=0;
    for (int j=0;j<2;j++) {
        [job->read[j] cancel];
        job->read[j]=nil;
        job->image[j]=nil;
        job->key[j]=nil;
    }
}
static void releaseSelections(void) {
    CCGIFMask previous=ready|badgeReady;
    ready=badgeReady=0;
    for (int i=0;i<CCGIFCount;i++) {
        if (selections[i].waiting) cancelSelection(&selections[i]);
        tokens[i]=nil;badgeTokens[i]=nil;frames[i]=nil;badgeFrames[i]=nil;
    }
    clearSelectionHosts();
    requestRefresh(previous&(CCGIFBit(CCGIFBrightness)|CCGIFBit(CCGIFVolume)));
}
static void publishSelection(int i) {
    CCPGIFJob *job=&selections[i];
    CCGIFMask bit=CCGIFBit(i);
    BOOL removed=(frames[i] && !job->image[0]) || (badgeFrames[i] && !job->image[1]);
    // Record even a failed key after its one retry, to bound disk work.
    // It is eligible again on a new selection, a preference change or reopen.
    tokens[i]=job->key[0];badgeTokens[i]=job->key[1];
    frames[i]=job->image[0];badgeFrames[i]=job->image[1];
    if (frames[i]) {
        ready|=bit;
        scales[i]=job->layout[0].scale;
        offsetX[i]=job->layout[0].x;offsetY[i]=job->layout[0].y;
    } else ready&=~bit;
    if (badgeFrames[i]) {
        badgeReady|=bit;badgeLayout[i]=job->layout[1];
    } else badgeReady&=~bit;
    cancelSelection(job);
    renderSelection(i,removed);
}
static void startSelectionRead(int i,int j,NSUInteger serial);
static BOOL currentSelection(int i,int j,NSUInteger serial) {
    CCPGIFJob *job=&selections[i];
    if (serial!=job->serial || !(job->waiting&(1u<<j))) return NO;
    if (!shown || job->on!=!!(activeSlots&CCGIFBit(i))) {
        // A newer selection is already queued. Invalidate the abandoned
        // callback even if a second tap returns to this state before it runs.
        cancelSelection(job);
        return NO;
    }
    return YES;
}
static void retrySelection(int i,int j,NSUInteger serial) {
    // A transient read failure gets one extra attempt. Never hold the
    // controller, previous GIF, or a decoded retry result in the timer.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,90*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
        if (currentSelection(i,j,serial)) startSelectionRead(i,j,serial);
    });
}
static void finishSelection(int i,int j,NSUInteger serial,CCPModuleFrames *asset) {
    if (!currentSelection(i,j,serial)) return;
    CCPGIFJob *job=&selections[i];
    unsigned side=1u<<j;
    job->read[j]=nil;
    if (!asset && !(job->retried&side)) {
        job->retried|=side;
        retrySelection(i,j,serial);
        return;
    }
    job->image[j]=asset;
    job->waiting&=~side;
    if (!job->waiting) publishSelection(i);
}
static void startSelectionRead(int i,int j,NSUInteger serial) {
    CCPGIFJob *job=&selections[i];
    job->read[j]=[CCPModuleFrames load:job->key[j] completion:^(CCPModuleFrames *asset){
        finishSelection(i,j,serial,asset);
    }];
}
static BOOL equalLayout(CCPBadgeLayout a,CCPBadgeLayout b) {
    return a.scale==b.scale && a.x==b.x && a.y==b.y;
}
static void configureBoth(void) {
    if (!shown || !configured) {releaseSelections();return;}
    NSDictionary *p=CCActive();
    for (int i=0;i<CCGIFCount;i++) {
        if (remote && i!=CCGIFVolume) continue;
        CCGIFMask bit=CCGIFBit(i);
        BOOL on=!!(activeSlots&bit);
        int a=pairMode(i,NO,on),b=pairMode(i,YES,on);
        NSString *left=shown && (i<CCGIFFlashlight || (attachedButtons&bit))?pairKey(p,i,NO,a):nil;
        NSString *right=shown && !remote && (badgeWanted&badgeAttached&bit)?pairKey(p,i,YES,b):nil;
        CCPGIFJob *job=&selections[i];
        if (left) job->layout[0]=pairLayout(p,i,a);
        if (right) job->layout[1]=pairLayout(p,i,b);
        BOOL interrupted=job->waiting!=0;
        if (interrupted) {
            if (on==job->on && matchesKey(left,job->key[0]) && matchesKey(right,job->key[1])) continue;
            cancelSelection(job);
        }
        BOOL keepLeft=matchesKey(left,tokens[i]),keepRight=matchesKey(right,badgeTokens[i]);
        if (keepLeft && keepRight) {
            CCPBadgeLayout old={scales[i],offsetX[i],offsetY[i]};
            if ((!left || equalLayout(job->layout[0],old)) &&
                (!right || equalLayout(job->layout[1],badgeLayout[i]))) {
                if (interrupted && (frames[i] || badgeFrames[i])) requestRefresh(bit);
                continue;
            }
        }
        ++job->serial;
        job->on=on;job->key[0]=left;job->key[1]=right;
        // Shared and unchanged images can be reused without disk I/O.
        if (keepLeft) job->image[0]=frames[i];
        else if (left) job->waiting|=1u;
        if (keepRight) job->image[1]=badgeFrames[i];
        else if (right) job->waiting|=2u;
        if (!job->waiting) {
            publishSelection(i);
            continue;
        }
        for (int j=0;j<2;j++)
            if (job->waiting&(1u<<j)) startSelectionRead(i,j,job->serial);
    }
}
static void publish(void) {
    if (remote || channel<0) return;
    BOOL want=shown && CCFlag(CCActive(),CCGIFGate(CCGIFVolume)) &&
        CCGIFToken(CCActive()[CCGIFKey(CCGIFVolume,@"Asset")]);
    static NSInteger prior=-1;
    if (prior==want) return;
    if (!notify_set_state(channel,want)) {prior=want;notify_post(CCGIFVisibility);}
}
static void updateProfile(void) {
    CCGIFProfile next=CCGIFCurrentProfile(shown && configured && !obscured && !critical114);
    static BOOL priorLow;
    BOOL low=NSProcessInfo.processInfo.lowPowerModeEnabled;
    if (next==profile && priorLow==low) return;
    priorLow=low;
    profile=next;
    if (profile!=CCGIFNormal) dropPair();
    if (!shown || !hosts) return;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    for (UIView *v in hosts.allObjects) {
        CCPGIFBinding *b=objc_getAssociatedObject(v,&bindingKey);
        if (b && b.image.contents && CCPGIFReady(b.slot))
            [frames[b.slot] display:b.image profile:profile epoch:epoch];
        if (b.badge && (badgeReady&CCGIFBit(b.slot)))
            [badgeFrames[b.slot] display:b.badge profile:profile epoch:epoch];
    }
    [CATransaction commit];
}
static void setVisible(BOOL value) {
    if (shown==value) return;
    shown=value;
    epoch=shown?CACurrentMediaTime():0;
}
void CCPGIFPreferences(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(),^{ CCPGIFPreferences(); });return;
    }
    dropPair();lastWideSlot=-1;
    // Explicit reconfiguration or reopening allows another attempt for
    // an unreadable file. Unrelated layout passes cannot cause an I/O loop.
    for (int i=0;i<CCGIFCount;i++) {
        if (!frames[i]) tokens[i]=nil;
        if (!badgeFrames[i]) badgeTokens[i]=nil;
    }
    publish();
    NSDictionary *p=CCActive();
    CCGIFMask enabledSlots=0;
    onVariants=offVariants=badgeOn=badgeOff=badgeWanted=0;
    if (shown && p) for (int i=0;i<CCGIFCount;i++) {
        if (remote && i!=CCGIFVolume) continue;
        if (!remote && CCGIFHasRight(i) && CCFlag(p,CCGIFKey(i,@"RightEnabled"))) {
            CCGIFMask bit=CCGIFBit(i);
            if (CCGIFStateful(i)) {
                if (CCGIFToken(p[CCGIFVariant(i,CCGIFRightOn,@"Asset")])) badgeOn|=bit;
                if (CCGIFToken(p[CCGIFVariant(i,CCGIFRightOff,@"Asset")])) badgeOff|=bit;
            }
            if (((badgeOn|badgeOff)&bit) || CCGIFToken(p[CCGIFVariant(i,CCGIFRightDefault,@"Asset")]))
                badgeWanted|=bit;
        }
        if (!CCFlag(p,CCGIFGate(i))) continue;
        if (CCGIFStateful(i)) {
            if (CCGIFToken(p[CCGIFVariant(i,1,@"Asset")])) onVariants|=CCGIFBit(i);
            if (CCGIFToken(p[CCGIFVariant(i,2,@"Asset")])) offVariants|=CCGIFBit(i);
        }
        if (observing(i) || CCGIFToken(p[CCGIFKey(i,@"Asset")])) enabledSlots|=CCGIFBit(i);
    }
    badgeAttached&=badgeWanted;
    enabledSlots|=badgeWanted;
    BOOL enabled=enabledSlots!=0;
    CCGIFMask prior=wantedButtons;
    wantedButtons=enabledSlots&buttonMask;
    attachedButtons&=wantedButtons;
    activeSlots&=onVariants|offVariants|badgeOn|badgeOff;
    if (wantedButtons&~prior) mapVisibleModules();
    BOOL radios=((onVariants|offVariants)&63u)!=0;
    if (wantedButtons || radios) {
        // This pass always runs configureBoth below. During discovery every
        // attach/observe can update the masks without queuing it again.
        BOOL priorCollection=collecting119;
        collecting119=YES;
        @try {
            if (radios) CCPRefreshGIFConnections();
            scanButtons119(NO,radios);
        } @finally { collecting119=priorCollection; }
    }
    if (!enabled && !configured) return;
    BOOL change=enabled!=configured;
    configured=enabled;
    if (change && enabled) updateProfile();
    configureBoth();
    if (enabled && !spareHost) prepareVisiblePair();
    if (!enabled) profile=CCGIFStill;
}
static NSDictionary *recentSelection119(void) {
    if (!shown || !configured || pairPressure || critical114 || profile!=CCGIFNormal ||
        !(ready|badgeReady)) return nil;
    NSProcessInfo *power=NSProcessInfo.processInfo;
    if (power.thermalState>=NSProcessInfoThermalStateSerious) return nil;
    BOOL spacious=power.physicalMemory>=5ULL*1024*1024*1024;
    NSMutableDictionary *recent=[NSMutableDictionary dictionary];
    NSUInteger used=0;
    for (CCGIFMask bits=ready|badgeReady;bits && recent.count<CCGIFRecentCount119;bits&=bits-1) {
        int i=__builtin_ctzll(bits);
        for (int side=0;side<2;side++) {
            NSString *key=side?badgeTokens[i]:tokens[i];
            CCPModuleFrames *asset=side?badgeFrames[i]:frames[i];
            if (!key || !asset || recent[key]) continue;
            NSUInteger bytes=asset.storageBytes;
            if (!CCGIFCanPark119(used,recent.count,bytes,spacious)) continue;
            recent[key]=asset;
            used+=bytes;
        }
    }
    return recent;
}
void CCPGIFPanel(UIView *root,BOOL open) {
    if (remote) return;
    BOOL refresh=open && shown;
    BOOL samePanel=refresh && root && panel==root;
    if (!open && shown) [CCPModuleFrames park119:recentSelection119()];
    panel=open?root:nil;
    obscured=open && root.window.hidden;
    setVisible(open);
    if (refresh) {
        if (configured) updateProfile();
        CCGIFMask bound=wantedButtons?scanButtons119(samePanel,NO):0;
        requestRefresh((ready|badgeReady)&~bound);
    } else CCPGIFPreferences();
}
static void readVisibility(int token) {
    uint64_t state=0;
    setVisible(notify_get_state(token,&state)==NOTIFY_STATUS_OK && state==1);
    CCPGIFPreferences();
}
void CCPGIFStart(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(),^{ CCPGIFStart(); });return;
    }
    remote=![NSProcessInfo.processInfo.processName isEqualToString:@"SpringBoard"];
    if (remote) {
        if (notify_register_dispatch(CCGIFVisibility,&channel,dispatch_get_main_queue(),^(int t){readVisibility(t);})==NOTIFY_STATUS_OK)
            readVisibility(channel);
        else channel=-1;
    } else {
        if (notify_register_check(CCGIFVisibility,&channel)!=NOTIFY_STATUS_OK) channel=-1;
        publish();
    }
    for (NSString *name in @[NSProcessInfoPowerStateDidChangeNotification,UIAccessibilityReduceMotionStatusDidChangeNotification,NSProcessInfoThermalStateDidChangeNotification]) {
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:NSOperationQueue.mainQueue
            usingBlock:^(NSNotification *n){
                if (shown && configured) {
                    updateProfile();
                    if ([n.name isEqual:NSProcessInfoPowerStateDidChangeNotification] && observing(15)) {
                        // A system power change can precede the native layout.
                        // Give it the same paired swap as a tap on the tile.
                        UIView *host=buttonHosts[15];
                        if (host.window && panel && [host isDescendantOfView:panel] &&
                            !CCExpanded(host) && buttonSlot(host)==15)
                            attachButton(host,15);
                        else CCPGIFObserve(15,NSProcessInfo.processInfo.lowPowerModeEnabled);
                    }
                    prepareVisiblePair();
                }
            }];
    }
    if (!remote) {
        [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidReceiveMemoryWarningNotification
            object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n){
                [CCPModuleFrames park119:nil];
                dropPair();
            }];
        static dispatch_source_t warning;
        warning=dispatch_source_create(DISPATCH_SOURCE_TYPE_MEMORYPRESSURE,0,
            DISPATCH_MEMORYPRESSURE_NORMAL|DISPATCH_MEMORYPRESSURE_WARN|DISPATCH_MEMORYPRESSURE_CRITICAL,
            dispatch_get_main_queue());
        if (warning) {
            dispatch_source_set_event_handler(warning,^{
                unsigned long flags=dispatch_source_get_data(warning);
                pairPressure=!!(flags&(DISPATCH_MEMORYPRESSURE_WARN|DISPATCH_MEMORYPRESSURE_CRITICAL));
                BOOL critical=!!(flags&DISPATCH_MEMORYPRESSURE_CRITICAL);
                if (critical!=critical114) {
                    critical114=critical;
                    updateProfile(); // restore the original phase once the critical event ends
                }
                if (pairPressure) dropPair();
                else if (!spareHost) prepareVisiblePair();
            });
            dispatch_resume(warning);
        }
    }
    if (!remote) for (NSString *name in @[UIWindowDidBecomeHiddenNotification,UIWindowDidBecomeVisibleNotification]) {
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:NSOperationQueue.mainQueue
            usingBlock:^(NSNotification *n){
                if (!shown || !n.object || n.object!=panel.window) return;
                obscured=panel.window.hidden;
                if (configured) {
                    updateProfile();
                    if (!obscured) prepareVisiblePair();
                }
            }];
    }
}
