#import "ModuleGlow.h"
#import "VideoBackdrop.h"
#import "Runtime.h"
#import "StackOptions.h"
#import "GroupAppearance.h"
#import "StackMotion.h"
#import "StackPlacement.h"
#import "StackHealth.h"

// Pack once per native position provider, not per frame. Let UIKit keep
// the three original containers, their gestures, state and theme layers.
@interface CCPNativeGroup : NSObject
@property(nonatomic,copy) NSArray<NSString *> *keys;
@property(nonatomic) CCPGridRect block;
@property(nonatomic) unsigned joined;
@property(nonatomic) CGRect area;
@property(nonatomic,weak) UIView *collection;
@end
@implementation CCPNativeGroup
@end
static char groupKey,rowKey,sizeIssueKey;
static BOOL dirty,restyling,needsPresentationCheck,surfacePending;
static void tag(UIView *tile,int row);
static void syncSurface(UIView *collection,BOOL force);
static NSMapTable<UIView *,NSNumber *> *savedCorners;
static NSHashTable<UIView *> *tagged;
static unsigned available;
static __weak CCPNativeGroup *lastGroup;
static void (*packOriginal)(id,SEL,NSArray *,NSArray *);
static CCPGridRect (*gridOriginal)(id,SEL,NSString *);
static CGRect (*frameOriginal)(UIView *,SEL,UIView *);
static SEL gridSelector;

BOOL CCPNativeGridSupported(void) { return packOriginal && gridOriginal; }
void CCPSetGroupAvailability(unsigned mask) { available=mask; }
static void restore(UIView *v) {
    CCPReleaseSelection(v);
    NSNumber *saved=[savedCorners objectForKey:v];
    if (saved) {
        v.layer.maskedCorners=(CACornerMask)saved.unsignedIntegerValue;
        [savedCorners removeObjectForKey:v];
    }
}
void CCPGroupReset(void) {
    available=0;
    lastGroup=nil;
    dirty=NO;
    needsPresentationCheck=surfacePending=NO;
    CCPRemovePlate();
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    CCPReleaseAllSelections();
    for (UIView *v in savedCorners.keyEnumerator.allObjects) restore(v);
    for (UIView *v in tagged.allObjects) {
        objc_setAssociatedObject(v,&rowKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [v setNeedsLayout];
    }
    [tagged removeAllObjects];
    [CATransaction commit];
}
static inline int rowFor(CCPNativeGroup *group,NSString *identifier) {
    if (!group || !identifier) return -1;
    NSUInteger index=[group.keys indexOfObject:identifier];
    return index==NSNotFound?-1:(int)index;
}
static CCPGridRect grid(id obj,SEL cmd,NSString *key) {
    CCPNativeGroup *group=objc_getAssociatedObject(obj,&groupKey);
    int row=rowFor(group,key);
    return row<0?gridOriginal(obj,cmd,key):CCPRowRect(group.block,row);
}
static BOOL readSize(id value,CCSize *size) {
    if (![value isKindOfClass:NSValue.class] || !CCIsGridEncoding([value objCType])) return NO;
    [value getValue:size size:sizeof(*size)];
    return YES;
}
static void pack(id obj,SEL cmd,NSArray *ids,NSArray *sizes) {
    CCPNativeGroup *old=objc_getAssociatedObject(obj,&groupKey);
    if (NSThread.isMainThread) {
        if (old || tagged.count || CCPStackIsOn(CCActive())) dirty=YES;
        objc_setAssociatedObject(obj,&sizeIssueKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (old) objc_setAssociatedObject(obj,&groupKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!gridOriginal || !NSThread.isMainThread ||
        ![ids isKindOfClass:NSArray.class] || ![sizes isKindOfClass:NSArray.class] ||
        ids.count!=sizes.count || ids.count<3 || !CCPStackIsOn(CCActive())) {
        packOriginal(obj,cmd,ids,sizes); return;
    }
    NSArray *rows=CCPGroupIdentifiers();
    if (rows.count!=3) {
        CCPIdentifyVisibleRows(ids,nil);
        rows=CCPGroupIdentifiers();
        if (rows.count!=3) { packOriginal(obj,cmd,ids,sizes); return; }
    }
    CCPGroupPlan plan=CCPEmptyGroup();
    for (NSUInteger i=0;i<ids.count;i++) {
        NSUInteger row=[rows indexOfObject:ids[i]];
        if (row==NSNotFound) continue;
        CCSize size={0};
        if (!readSize(sizes[i],&size)) {plan.invalid=true; break;}
        size=CCPCompactSize(size,CCMatchModule([ids[i] UTF8String]).kind);
        if (size.width>2 || size.height>1) {
            objc_setAssociatedObject(obj,&sizeIssueKey,@(row),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        CCPSelectRow(&plan,(int)row,i,size);
    }
    NSString *first=ids.firstObject;
    BOOL connectivity=[first isKindOfClass:NSString.class] &&
        CCMatchModule(first.UTF8String).kind==CCModuleConnectivity;
    if (!CCPCompleteGroup(&plan,true,connectivity,ids.count)) {
        packOriginal(obj,cmd,ids,sizes); return;
    }
    // Substitute one 2x3 footprint only during the packing calculation.
    // The module manager still sees all three original identifiers.
    NSMutableArray *packed=[NSMutableArray arrayWithCapacity:ids.count-2];
    NSMutableArray *values=[NSMutableArray arrayWithCapacity:ids.count-2];
    for (NSUInteger i=0;i<ids.count;i++) {
        if (CCPIsMember(plan,i)) continue;
        [packed addObject:ids[i]];
        [values addObject:sizes[i]];
    }
    CCSize combined={2,3};
    NSValue *unit=sizes[plan.slot[0]];
    [packed insertObject:rows.firstObject atIndex:plan.insertion];
    [values insertObject:[NSValue valueWithBytes:&combined objCType:unit.objCType] atIndex:plan.insertion];
    BOOL fits=NO;
    CCPGridRect rect={0};
    @try {
        packOriginal(obj,cmd,packed,values);
        rect=gridOriginal(obj,gridSelector,rows[0]);
        fits=CCPGroupFits(rect);
        if (fits) for (NSString *name in packed) {
            if ([name isEqual:rows.firstObject]) continue;
            if (CCPGroupOverlap(rect,gridOriginal(obj,gridSelector,name))) {fits=NO;break;}
        }
    } @catch (NSException *error) { fits=NO; }
    if (!fits) {
        packOriginal(obj,cmd,ids,sizes);
        return;
    }
    CCPNativeGroup *group=[CCPNativeGroup new];
    group.keys=rows;
    group.block=rect;
    objc_setAssociatedObject(obj,&groupKey,group,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    lastGroup=group;
}
static id activeProvider(UIView *collection) {
    id source=CCField(collection,@"layoutSource");
    if (![source respondsToSelector:sel_registerName("_activePositionProvider")]) return nil;
    return ((id(*)(id,SEL))objc_msgSend)(source,sel_registerName("_activePositionProvider"));
}
// frameOriginal is installed only after frameForLayoutRect: has passed
// the CGRect and grid-rectangle ABI checks below. Resolve one cell per
// layout pass, never in the presentation-progress callback.
CGSize CCPGlowUnit(UIView *collection) {
    if (!frameOriginal || ![collection isKindOfClass:objc_lookUpClass("CCUIModuleCollectionView")])
        return CGSizeZero;
    SEL selector=sel_registerName("frameForLayoutRect:");
    if (![collection respondsToSelector:selector]) return CGSizeZero;
    @try {
        CCPGridRect one={{0,0},{1,1}};
        CGRect r=((CGRect(*)(id,SEL,CCPGridRect))objc_msgSend)(collection,selector,one);
        return r.size;
    } @catch (NSException *exception) {return CGSizeZero;}
}
static void tag(UIView *tile,int row) {
    NSNumber *prior=objc_getAssociatedObject(tile,&rowKey);
    if ((!prior && row<0) || (prior && prior.integerValue==row)) return;
    dirty=YES;
    if (prior) CCPDetachRow(tile,prior.intValue);
    objc_setAssociatedObject(tile,&rowKey,row<0?nil:@(row),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (row>=0) {
        if (!tagged) tagged=[NSHashTable weakObjectsHashTable];
        [tagged addObject:tile];
    } else [tagged removeObject:tile];
    [tile setNeedsLayout];
}
static CGRect frame(UIView *collection,SEL cmd,UIView *tile) {
    CGRect ordinary=frameOriginal(collection,cmd,tile);
    if (!tile || !NSThread.isMainThread) return ordinary;
    NSArray *rows=CCPGroupIdentifiers();
    if (!rows.count || !CCPStackIsOn(CCActive())) {
        if (tagged.count) tag(tile,-1);
        return ordinary;
    }
    if (![tile respondsToSelector:sel_registerName("moduleIdentifier")]) return ordinary;
    NSString *identifier=((id(*)(id,SEL))objc_msgSend)(tile,sel_registerName("moduleIdentifier"));
    if (!identifier || ![rows containsObject:identifier]) {tag(tile,-1);return ordinary;}
    id provider=activeProvider(collection);
    CCPNativeGroup *group=provider?objc_getAssociatedObject(provider,&groupKey):nil;
    int row=rowFor(group,identifier);
    if (row<0 || ![group.keys isEqual:rows]) {tag(tile,-1);return ordinary;}
    lastGroup=group;
    SEL selector=sel_registerName("frameForLayoutRect:");
    CGRect total=((CGRect(*)(id,SEL,CCPGridRect))objc_msgSend)(collection,selector,group.block);
    CCRect whole={total.origin.x,total.origin.y,total.size.width,total.size.height};
    CCRect original={ordinary.origin.x,ordinary.origin.y,ordinary.size.width,ordinary.size.height};
    CGFloat scale=collection.traitCollection.displayScale ?: 2;
    if (!CCPCanJoinRow(whole,original,row,scale)) {
        tag(tile,-1); group.joined&=~(1u<<row); dirty=YES; return ordinary;
    }
    CCRect joined=CCPJoinRow(whole,original,row,scale);
    if (group.collection!=collection || !CGRectEqualToRect(group.area,total)) {
        group.collection=collection; group.area=total; group.joined=0; dirty=YES;
    }
    tag(tile,row);
    group.joined|=1u<<row;
    return CGRectMake(joined.x,joined.y,joined.width,joined.height);
}
static UIView *member(UIView *v) {
    for (int depth=0;v && depth<16;depth++,v=v.superview)
        if (objc_getAssociatedObject(v,&rowKey)) return v;
    return nil;
}
BOOL CCPGroupedView(UIView *v) {
    return NSThread.isMainThread && tagged.count && CCPStackIsOn(CCActive()) && member(v)!=nil;
}
static NSString *identifierOf(UIView *v) {
    SEL get=sel_registerName("moduleIdentifier");
    return [v respondsToSelector:get]?((id(*)(id,SEL))objc_msgSend)(v,get):nil;
}
static void purgeDetached(void) {
    for (UIView *v in savedCorners.keyEnumerator.allObjects)
        if (!member(v)) restore(v);
}
// Keep live siblings styled even if their frames are identical. Replacement
// of a single row must not reset all the masks before their next layout.
void CCPGroupChange(NSArray *rows) {
    if (rows.count!=3) { CCPGroupReset(); return; }
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    for (UIView *tile in tagged.allObjects) {
        NSString *idn=identifierOf(tile);
        NSUInteger idx=idn?[rows indexOfObject:idn]:NSNotFound;
        int row=idx==NSNotFound?-1:(int)idx;
        tag(tile,CCPKeepRow(true,row)?row:-1);
    }
    purgeDetached();
    dirty=YES;
    [CATransaction commit];
}
// The outer corners belong to the group. Only the native button's own
// selected background gets an inset. Never change a CAML glyph or label.
void CCPGroupStyle(UIView *v) {
    if (!NSThread.isMainThread || (!tagged.count && !savedCorners.count)) return;
    UIView *tile=CCPStackIsOn(CCActive())?member(v):nil;
    if (!tile || fabs(v.bounds.size.width-tile.bounds.size.width)>2 ||
        fabs(v.bounds.size.height-tile.bounds.size.height)>2 ||
        tile.bounds.size.width<tile.bounds.size.height*1.15 || CCExpanded(v) || CCExpanded(tile)) {
        if ([savedCorners objectForKey:v]) {
            [CATransaction begin]; [CATransaction setDisableActions:YES];
            restore(v); [CATransaction commit];
        }
        return;
    }
    NSNumber *row=objc_getAssociatedObject(tile,&rowKey);
    if (v==tile && !restyling) {
        CCPCheckRowCenter(tile,row.intValue);
        if (!CCPRowReady(tile,row.intValue)) dirty=YES;
    }
    if (!savedCorners) savedCorners=[NSMapTable weakToStrongObjectsMapTable];
    NSNumber *prior=[savedCorners objectForKey:v];
    if (!prior) {
        prior=@(v.layer.maskedCorners);
        [savedCorners setObject:prior forKey:v];
    }
    CACornerMask desired=prior.unsignedIntegerValue & CCPGroupCornerBits(row.intValue);
    BOOL button=[v isKindOfClass:UIControl.class];
    if (v.layer.maskedCorners==desired && !button) return;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    if (v.layer.maskedCorners!=desired) v.layer.maskedCorners=desired;
    if (button) CCPDrawSelection(v,YES);
    [CATransaction commit];
}
static CGFloat styleSurfaces(UIView *v,UIView *tile,int depth,UIView *__strong *content) {
    if (depth>10) return 0;
    BOOL button=[v isKindOfClass:objc_lookUpClass("CCUIButtonModuleView")];
    BOOL material=CCNamed(v,@"MaterialView") || CCNamed(v,@"BackgroundView");
    CGFloat radius=0;
    BOOL nativeContent=[v isKindOfClass:objc_lookUpClass("CCUIContentModuleContentContainerView")];
    if (nativeContent && !*content && CCPTracksRow(tile.bounds.size.width,tile.bounds.size.height,
                                                 v.bounds.size.width,v.bounds.size.height)) *content=v;
    if (v==tile || button || material || nativeContent) {
        CCPGroupStyle(v);
        if (fabs(v.bounds.size.width-tile.bounds.size.width)<=2 &&
            fabs(v.bounds.size.height-tile.bounds.size.height)<=2) radius=v.layer.cornerRadius;
    }
    if (button || material || CCNamed(v,@"CAPackage") || [v isKindOfClass:UIImageView.class]) return radius;
    for (UIView *child in v.subviews) {
        CGFloat childRadius=styleSurfaces(child,tile,depth+1,content);
        if (childRadius>radius) radius=childRadius;
    }
    return radius;
}
static void syncSurface(UIView *collection,BOOL force) {
    if (!NSThread.isMainThread || restyling || CCPChangingGroup() || (!force && !dirty) || !collection) return;
    if (!tagged.count && !savedCorners.count && !CCPGroupIdentifiers().count) { dirty=NO; return; }
    id provider=activeProvider(collection);
    CCPNativeGroup *g=provider?objc_getAssociatedObject(provider,&groupKey):lastGroup;
    BOOL active=g && [g.keys isEqual:CCPGroupIdentifiers()] && CCPStackIsOn(CCActive());
    if (g.collection && g.collection!=collection) return;
    restyling=YES;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    @try {
        dirty=NO;
        // A provider can be regenerated with identical dimensions. iOS
        // sometimes only calls frameForSubview: on the replaced row. Verify
        // the actual native frame before retagging any reused container.
        if (active && frameOriginal && (force || g.joined!=7 || tagged.count!=3)) {
            SEL rectSEL=sel_registerName("frameForLayoutRect:");
            CGRect area=((CGRect(*)(id,SEL,CCPGridRect))objc_msgSend)(collection,rectSEL,g.block);
            if (CGRectGetWidth(area)>=88 && CGRectGetHeight(area)>=132 && !CGRectIsInfinite(area)) {
                CGFloat scale=collection.traitCollection.displayScale ?: 2;
                for (UIView *v in collection.subviews) {
                    if (![v isKindOfClass:objc_lookUpClass("CCUIContentModuleContainerView")]) continue;
                    int index=rowFor(g,identifierOf(v));
                    if (index<0 || !CGAffineTransformIsIdentity(v.transform)) continue;
                    CCRect full={area.origin.x,area.origin.y,area.size.width,area.size.height};
                    CCRect current={v.frame.origin.x,v.frame.origin.y,v.bounds.size.width,v.bounds.size.height};
                    if (!CCPReusableRow(full,current,index,scale)) continue;
                    tag(v,index);
                    g.collection=collection;
                    g.area=area;
                    g.joined|=1u<<index;
                }
            }
        }
        UIView *visible[3]={nil},*contents[3]={nil};
        unsigned actual=0;
        CGFloat radius=0;
        for (UIView *tile in tagged.allObjects) {
            if (![tile isDescendantOfView:collection]) { tag(tile,-1); continue; }
            int row=active?rowFor(g,identifierOf(tile)):-1;
            if (!CCPKeepRow(active,row) || !(g.joined&(1u<<row))) { tag(tile,-1); continue; }
            tag(tile,row);
            if (tile.hidden || tile.bounds.size.width<=0 || tile.bounds.size.height<=0) continue;
            if (actual&(1u<<row)) continue;
            actual|=1u<<row;
            visible[row]=tile;
            CGFloat outer=styleSurfaces(tile,tile,0,&contents[row]);
            if (row!=1) radius=MAX(radius,outer);
        }
        purgeDetached();
        id count=active?CCField(CCField(collection,@"layoutSource"),@"expandedModuleCount"):nil;
        BOOL expanded=[count isKindOfClass:NSNumber.class] && [count unsignedIntegerValue]>0;
        BOOL show=CCPShowSurface(CCPStackIsOn(CCActive()),active,g.joined,actual,expanded);
        needsPresentationCheck=active && !show;
        if (show) {
            NSDictionary *p=CCActive();
            if (CCFlag(p,@"ccbRadiusEnabled")) radius=CCNumber(p[@"ccbRadiusValue"],19,0,38);
            else if (!radius) radius=MIN(20,g.area.size.width*.12);
            CGFloat scale=collection.traitCollection.displayScale ?: 2;
            show=CCPPlaceRows(visible,contents,g.area,scale,radius);
        }
        // A transiently missing animation host should never be reported as
        // an unavailable module. Retry once iOS finishes presenting it.
        surfacePending=active && !show;
        if (!show) CCPRemovePlate();
        CCPGlowLayout();
    } @finally {
        [CATransaction commit]; restyling=NO;
    }
}
void CCPGroupRefresh(void) { syncSurface(CCPVisibleModuleCollection(),YES); }
void CCPGroupInvalidate(void) { if (tagged.count) dirty=YES; }
void CCPGroupWillExpand(id owner) {
    if (!NSThread.isMainThread || !tagged.count) return;
    NSString *key=CCField(owner,@"moduleIdentifier");
    if ([key isKindOfClass:NSString.class] && ![CCPGroupIdentifiers() containsObject:key]) return;
    surfacePending=YES;
    CCPRemovePlate();
}
// Unchanged pulls only need to check three native views. Avoid re-walking
// material trees and looking up frames for unrelated controls every time.
void CCPGroupWillPresent(void) {
    if (!NSThread.isMainThread) return;
    UIView *collection=CCPVisibleModuleCollection();
    if (!collection) return;
    if (!dirty && !needsPresentationCheck && !surfacePending && tagged.count==3) {
        id provider=activeProvider(collection);
        CCPNativeGroup *g=provider?objc_getAssociatedObject(provider,&groupKey):lastGroup;
        if (g && g.collection==collection && g.joined==7 && [g.keys isEqual:CCPGroupIdentifiers()]) {
            unsigned current=0;
            for (UIView *tile in tagged) {
                int row=rowFor(g,identifierOf(tile));
                if (row<0 || ![tile isDescendantOfView:collection] || !CCPRowReady(tile,row)) break;
                current|=1u<<row;
            }
            if (current==7) return;
        }
    }
    syncSurface(collection,YES);
}
static void (*collectionLayoutOriginal)(UIView *,SEL);
static void collectionLayout(UIView *collection,SEL cmd) {
    collectionLayoutOriginal(collection,cmd);
    CCVGridLayout(collection);
    if (dirty) syncSurface(collection,NO);
    CCPGlowLayout();
}
void CCPGroupPresented(void) {
    if (!CCPStackIsOn(CCActive())) return;
    if (!CCPNativeGridSupported()) { CCPReportHealth(CCPPanelMissing); return; }
    if (available!=7) { CCPReportHealth(CCPStackResult(true,false,available)); return; }
    if (dirty || needsPresentationCheck || surfacePending) CCPGroupRefresh();
    CCPFinishRowMotion();
    // Portrait and landscape can both be packed; only report the displayed one.
    id provider=activeProvider(CCPVisibleModuleCollection());
    CCPNativeGroup *g=provider?objc_getAssociatedObject(provider,&groupKey):lastGroup;
    NSNumber *issue=provider?objc_getAssociatedObject(provider,&sizeIssueKey):nil;
    if (issue) { CCPReportHealth((CCPStackHealth)(CCPRowOneLarge+issue.intValue)); return; }
    BOOL current=g && [g.keys isEqual:CCPGroupIdentifiers()];
    CCPReportHealth(CCPStackResult(current,g.joined!=7 || needsPresentationCheck,available));
}
void CCPInstallNativeGroup(void) {
    if (![NSBundle.mainBundle.bundleIdentifier isEqual:@"com.apple.springboard"] &&
        ![NSProcessInfo.processInfo.processName isEqual:@"SpringBoard"]) return;
    CCPInstallGroupMembership();
    CCPInstallStackSurface();
    HOOK("CCUIModuleCollectionView","layoutSubviews",'v',collectionLayout);
    gridSelector=sel_registerName("layoutRectForIdentifier:");
    HOOK("CCUIControlCenterPositionProvider","layoutRectForIdentifier:",'{',grid);
    if (!gridOriginal) return;
    HOOK("CCUIControlCenterPositionProvider","regenerateRectsWithOrderedIdentifiers:orderedSizes:",'v',pack);
    if (frameOriginal || !packOriginal) return;
    Class cls=objc_lookUpClass("CCUIModuleCollectionView");
    Method m=class_getInstanceMethod(cls,sel_registerName("frameForLayoutRect:"));
    if (!m || method_getNumberOfArguments(m)!=3) return;
    char ret[192]={0},arg[192]={0};
    method_getReturnType(m,ret,sizeof(ret));
    method_getArgumentType(m,2,arg,sizeof(arg));
    if (!strcmp(ret,@encode(CGRect)) && CCPGridRectEncoding(arg))
        HOOK("CCUIModuleCollectionView","frameForSubview:",'{',frame);
}
