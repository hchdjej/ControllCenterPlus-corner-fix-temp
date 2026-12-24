#import "SquareSlider.h"
#import "MusicSettings.h"
#import "ModuleGlow.h"
#import "ModuleGIFRuntime.h"
#import "Surface55.h"
#import "VideoBackdrop.h"
#import "Runtime.h"
#import "StackSurface.h"
#import "Split.h"
#import "Geometry.h"
#import "ModuleIDs.h"
#import "StackOptions.h"
#import "StackSync.h"
#import "StackPlacement.h"

static CCModuleMatch match(id name) {
    if ([name isKindOfClass:NSString.class] && ([name isEqual:CCPMusicIdentifier] ||
        [name isEqual:@"MusicPlus"] || [[name lastPathComponent] isEqual:@"MusicPlus.bundle"]))
        return (CCModuleMatch){CCModuleMusicPlus, "ccbMusicLayoutEnabled"};
    return CCMatchModule([name isKindOfClass:NSString.class] ? [name UTF8String] : NULL);
}
static BOOL different(CCSize a, CCSize b) {
    return a.width != b.width || a.height != b.height;
}
static int connectivityMode(NSDictionary *p) {
    return (int)CCNumber(p[@"ccbConnectivityLayoutMode"],1,0,CCConnectivityModeCount-1);
}
static CCSize dimensions(NSDictionary *p, CCModuleMatch target, CCSize stock) {
    if (!p || !target.key) return stock;
    if (target.kind==CCModuleMusicPlus) {
        if (!stock.width || !stock.height || stock.width==SIZE_MAX || stock.height==SIZE_MAX) return stock;
        return CCPMusicSize(p);
    }
    if (CCIsLevelModule(target.kind))
        return CCPSquareGrid(CCLevelModuleSize(stock,CCFlag(p,@(target.key))),CCFlag(p,CCPSquareEnabled));
    if (target.kind==CCModuleConnectivity && CCPUseSplit(p)) {
        if (!stock.width || !stock.height || stock.width==SIZE_MAX || stock.height==SIZE_MAX) return stock;
        CCPGrid grid=CCPGridForOptions(p);
        return (CCSize){grid.columns,grid.rows};
    }
    int mode = target.kind==CCModuleConnectivity ? connectivityMode(p) : 0;
    return CCSizeForTarget(target.kind, stock, CCFlag(p, @(target.key)), mode);
}
static CCSize adjusted(NSString *identifier, CCSize stock) {
    NSDictionary *p = CCActive();
    if (!p) return stock;
    return dimensions(p, match(identifier), stock);
}

// Adjust the final array consumed by the position provider. Dynamic modules and
// cached settings need not read a bundle plist on every pass. Respect each
// orientation's input order, mutability, and exact NSValue type encoding.
static __weak UIViewController *collection;
static __weak UIViewController *waitingForCollapse;
static NSArray *(*sizesOriginal)(UIViewController *, SEL, NSArray *, NSDictionary *, NSInteger);
static NSArray *sizes(UIViewController *vc, SEL cmd, NSArray *ids, NSDictionary *instances, NSInteger orientation) {
    NSArray *values = sizesOriginal(vc, cmd, ids, instances, orientation);
    if (NSThread.isMainThread) collection = vc;
    NSDictionary *p = CCActive();
    if (!p || ![ids isKindOfClass:NSArray.class] || ![values isKindOfClass:NSArray.class] ||
        ids.count != values.count) return values;
    CCVNoteModules(ids,instances);
    CCPGIFNoteModules(ids,instances);
    if (NSThread.isMainThread && CCPStackIsOn(p) && !CCPGroupIdentifiers().count)
        CCPIdentifyVisibleRows(ids,instances);
    NSMutableArray *changed = nil;
    for (NSUInteger i = 0; i < ids.count; i++) {
        NSString *identifier = ids[i];
        CCModuleMatch target = match(identifier);
        if (!target.key && [identifier isKindOfClass:NSString.class] &&
            [instances isKindOfClass:NSDictionary.class]) {
            id metadata = CCField(instances[identifier], @"metadata");
            NSURL *url = CCField(metadata, @"moduleBundleURL");
            if ([url isKindOfClass:NSURL.class]) target = match(url.lastPathComponent);
        }
        NSValue *value = values[i];
        if (!target.key || ![value isKindOfClass:NSValue.class] || !CCIsGridEncoding(value.objCType)) continue;
        CCSize stock;
        [value getValue:&stock size:sizeof(stock)];
        CCSize result = dimensions(p, target, stock);
        if (NSThread.isMainThread && CCPStackIsOn(p) && [CCPGroupIdentifiers() containsObject:identifier])
            result=CCPCompactSize(result,target.kind);
        if (!different(stock, result)) continue;
        if (!changed) changed = [values mutableCopy];
        changed[i] = [NSValue valueWithBytes:&result objCType:value.objCType];
    }
    if (!changed) return values;
    return [values isKindOfClass:NSMutableArray.class] ? changed : [changed copy];
}

// CCSupport and the system can use distinct NSBundle accessors. Leave the raw
// prototype intact when the final size path is available so toggling off can
// restore it. CCSupport can still re-read per-orientation entries after sizing.
static NSDictionary *overridePair(NSDictionary *pair, NSDictionary *p, CCModuleMatch target) {
    if (![pair isKindOfClass:NSDictionary.class]) return pair;
    NSNumber *width = pair[@"Width"], *height = pair[@"Height"];
    if (![width isKindOfClass:NSNumber.class] || ![height isKindOfClass:NSNumber.class] ||
        width.integerValue < 1 || height.integerValue < 1) return pair;
    CCSize stock = {width.unsignedIntegerValue, height.unsignedIntegerValue};
    CCSize size = dimensions(p, target, stock);
    if (!different(stock, size)) return pair;
    NSMutableDictionary *copy = [pair mutableCopy];
    copy[@"Width"] = @(size.width);
    copy[@"Height"] = @(size.height);
    return [copy copy];
}
static __thread BOOL readingBundle;
static NSDictionary *overrideSize(NSBundle *bundle, NSDictionary *size, NSString *identifier) {
    if (readingBundle || ![size isKindOfClass:NSDictionary.class]) return size;
    NSDictionary *p = CCActive();
    if (!p) return size;
    readingBundle = YES;
    @try {
        CCModuleMatch target = match(identifier ?: bundle.bundleIdentifier);
        if (!target.key) target = match(bundle.bundlePath);
        BOOL separate=target.kind==CCModuleConnectivity && CCPUseSplit(p);
        if (!target.key || (!separate && !CCIsLevelModule(target.kind) && !CCFlag(p, @(target.key)))) return size;
        NSDictionary *base = sizesOriginal ? size : overridePair(size, p, target);
        NSMutableDictionary *changed = nil;
        for (NSString *key in @[@"Portrait", @"Landscape"]) {
            NSDictionary *original = size[key];
            NSDictionary *replacement = overridePair(original, p, target);
            if (replacement == original) continue;
            if (!changed) changed = [base mutableCopy];
            changed[key] = replacement;
        }
        return changed ? [changed copy] : base;
    } @finally {
        readingBundle = NO;
    }
}
static NSDictionary *(*bundleInfoOriginal)(NSBundle *, SEL);
static NSDictionary *bundleInfo(NSBundle *bundle, SEL cmd) {
    NSDictionary *info = bundleInfoOriginal(bundle, cmd);
    NSDictionary *size = info[@"CCSModuleSize"];
    if (!size) return info;
    NSDictionary *result = overrideSize(bundle, size, info[@"CFBundleIdentifier"]);
    if (result == size) return info;
    NSMutableDictionary *copy = [info mutableCopy];
    copy[@"CCSModuleSize"] = result;
    return [copy copy];
}
static id (*bundleValueOriginal)(NSBundle *, SEL, NSString *);
static id bundleValue(NSBundle *bundle, SEL cmd, NSString *key) {
    id value = bundleValueOriginal(bundle, cmd, key);
    return [key isEqual:@"CCSModuleSize"] ? overrideSize(bundle, value, nil) : value;
}

static CCSize (*moduleSizeOriginal)(id, SEL, id, NSInteger);
static CCSize moduleSize(id self, SEL cmd, id context, NSInteger orientation) {
    CCSize stock = moduleSizeOriginal(self, cmd, context, orientation);
    return CCActive() ? adjusted(CCField(context, @"moduleIdentifier"), stock) : stock;
}
static CCSize (*contextSizeOriginal)(id, SEL, NSInteger);
static CCSize contextSize(id context, SEL cmd, NSInteger orientation) {
    CCSize stock = contextSizeOriginal(context, cmd, orientation);
    return CCActive() ? adjusted(CCField(context, @"moduleIdentifier"), stock) : stock;
}
static CCSize (*homeSizeOriginal)(id, SEL, NSInteger);
static CCSize homeSize(id self, SEL cmd, NSInteger orientation) {
    return adjusted(@"HomeModule", homeSizeOriginal(self, cmd, orientation));
}

// Keep the settings manager's original object, including its margins and any
// third-party metadata. Re-evaluate the grid size when the cached object is read.
static char settingsIdentifier;
static CCSize (*settingsSizeOriginal)(id, SEL, NSInteger);
static CCSize settingsSize(id settings, SEL cmd, NSInteger orientation) {
    CCSize stock = settingsSizeOriginal(settings, cmd, orientation);
    return adjusted(objc_getAssociatedObject(settings, &settingsIdentifier), stock);
}
static id (*managerOriginal)(id, SEL, NSString *, CCSize);
static id manager(id self, SEL cmd, NSString *identifier, CCSize prototype) {
    if (!settingsSizeOriginal) return managerOriginal(self, cmd, identifier, adjusted(identifier, prototype));
    id settings = managerOriginal(self, cmd, identifier, prototype);
    if (settings && [identifier isKindOfClass:NSString.class] &&
        [settings isKindOfClass:objc_lookUpClass("CCUIModuleSettings")] &&
        ![objc_getAssociatedObject(settings, &settingsIdentifier) isEqual:identifier]) {
        objc_setAssociatedObject(settings, &settingsIdentifier, identifier, OBJC_ASSOCIATION_COPY_NONATOMIC);
    }
    return settings;
}

BOOL CCLayoutOptionsChanged(NSDictionary *before, NSDictionary *after) {
    if ((before==nil)!=(after==nil)) return YES;
    if (different(CCPMusicSize(before),CCPMusicSize(after))) return YES;
    if (CCPStackIsOn(before)!=CCPStackIsOn(after)) return YES;
    if (CCPStackSelectionChanged(before,after)) return YES;
    BOOL split=CCPUseSplit(after);
    if (CCPUseSplit(before)!=split) return YES;
    if (split && CCPGridForOptions(before).rows!=CCPGridForOptions(after).rows) return YES;
    if (!split && CCFlag(before,@"ccbConnectivityLayoutEnabled")!=CCFlag(after,@"ccbConnectivityLayoutEnabled")) return YES;
    for (NSString *key in @[CCPSquareEnabled, @"ccbSliderLandscapeEnabled", @"ccbSliderLandscapeMode"])
        if (CCFlag(before, key) != CCFlag(after, key)) return YES;
    if (!split && CCFlag(after, @"ccbConnectivityLayoutEnabled") &&
        connectivityMode(before)!=connectivityMode(after)) return YES;
    for (NSString *key in before)
        if ([key hasPrefix:@"ccb2x1_"] && CCFlag(before, key) != CCFlag(after, key)) return YES;
    for (NSString *key in after)
        if ([key hasPrefix:@"ccb2x1_"] && !before[key] && CCFlag(after, key)) return YES;
    return NO;
}
static void (*collectionLoadedOriginal)(UIViewController *,SEL);
static void collectionLoaded(UIViewController *vc,SEL cmd) {
    collectionLoadedOriginal(vc,cmd);
    collection=vc;
    CCPStackCollectionReady();
    if (CCPStackIsOn(CCActive())) [vc.viewIfLoaded setNeedsLayout];
}
static void (*openingExpandedOriginal)(UIViewController *,SEL,id,id);
static void openingExpanded(UIViewController *vc,SEL cmd,id owner,id module) {
    CCPGlowSheet(owner,YES);
    CCPConnectivitySheet(owner,YES);
    CCPGroupWillExpand(owner);
    CCVExpansion(owner,YES);
    openingExpandedOriginal(vc,cmd,owner,module);
}
static void (*closedExpandedOriginal)(UIViewController *,SEL,id,id);
static void closedExpanded(UIViewController *vc,SEL cmd,id owner,id module) {
    closedExpandedOriginal(vc,cmd,owner,module);
    CCPConnectivitySheet(owner,NO);
    CCVExpansion(owner,NO);
    if (NSThread.isMainThread && CCPStackIsOn(CCActive())) CCPGroupRefresh();
    CCPGlowSheet(owner,NO);
    if (NSThread.isMainThread && vc==waitingForCollapse) {
        waitingForCollapse=nil;
        CCPStackCollectionReady();
    }
}
static UIViewController *currentCollection(void) {
    UIViewController *vc = collection;
    if (!vc) {
        SEL shared=sel_registerName("_sharedCollectionViewController");
        for (NSString *name in @[@"CCUIModularControlCenterOverlayViewController",
                                 @"CCUIModularControlCenterViewController"]) {
            Class overlay=NSClassFromString(name);
            NSMethodSignature *sig=[overlay methodSignatureForSelector:shared];
            if (sig.numberOfArguments==2 && sig.methodReturnType[0]=='@')
                vc=((id(*)(id,SEL))objc_msgSend)(overlay,shared);
            if ([vc isKindOfClass:UIViewController.class] && vc.isViewLoaded) break;
        }
    }
    return [vc isKindOfClass:UIViewController.class] && vc.isViewLoaded ? vc : nil;
}
UIView *CCPVisibleModuleCollection(void) {
    UIViewController *vc=collection;
    if (!vc.isViewLoaded) return nil;
    id view=CCField(vc,@"moduleCollectionView");
    return [view isKindOfClass:UIView.class]?view:nil;
}
id CCPActiveModuleManager(void) {
    // Reuse the collection that supplied the currently displayed instances.
    // Some releases have no class-wide manager singleton.
    return CCField(collection,@"_moduleManager");
}
// The transient order must never replace the user's stored order. Ask the
// system to reconcile its own module instances only if membership differs.
BOOL CCPDeferForExpansion(void) {
    UIViewController *vc=currentCollection();
    id count=CCField(vc,@"expandedModuleCount");
    if (![count isKindOfClass:NSNumber.class] || ![count unsignedIntegerValue]) return NO;
    waitingForCollapse=vc;
    return YES;
}
BOOL CCPApplyStackMembership(NSArray *required,NSArray *former) {
    if (!NSThread.isMainThread) return NO;
    @try {
        UIViewController *vc=currentCollection();
        if (!vc) return NO;
        if ([CCField(vc,@"expandedModuleCount") unsignedIntegerValue]) {
            waitingForCollapse=vc;
            return NO;
        }
        waitingForCollapse=nil;
        id manager=CCField(vc,@"_moduleManager");
        NSArray *ordered=CCField(CCField(vc,@"_settingsManager"),@"orderedEnabledModuleIdentifiers");
        id live=CCField(manager,@"enabledModuleIdentifiers");
        BOOL canCompare=[ordered isKindOfClass:NSArray.class] && [live respondsToSelector:@selector(containsObject:)];
        BOOL change=!canCompare;
        NSArray *check=[[required arrayByAddingObjectsFromArray:former] arrayByAddingObject:CCPStackIdentifier];
        if (canCompare) for (NSString *key in check)
            if ([ordered containsObject:key]!=[live containsObject:key]) {change=YES;break;}
        if (change) {
            SEL update=sel_registerName("_updateEnabledModuleIdentifiers");
            NSMethodSignature *sig=[vc methodSignatureForSelector:update];
            // Without this optional updater the active native controls can
            // still be arranged. Do not skip the layout refresh on that path.
            if (sig.numberOfArguments==2 && sig.methodReturnType[0]=='v') {
                ((void(*)(id,SEL))objc_msgSend)(vc,update);
                live=CCField(manager,@"enabledModuleIdentifiers");
            }
        }
        BOOL ready=CCRebuildLayout();
        if (canCompare && [live respondsToSelector:@selector(containsObject:)])
            for (NSString *key in check) if ([ordered containsObject:key]!=[live containsObject:key]) return NO;
        return ready;
    } @catch (NSException *error) { return NO; }
}
BOOL CCRebuildLayout(void) {
    if (!NSThread.isMainThread) return NO;
    UIViewController *vc=currentCollection();
    if (!vc) return NO;
    // Rebuild the cached grid immediately, just as CCSupport does. During
    // an expansion use the system updater so the transition can finish.
    BOOL expanded=NO;
    if ([vc respondsToSelector:sel_registerName("expandedModuleCount")]) {
        id count=CCField(vc,@"expandedModuleCount");
        expanded=[count isKindOfClass:NSNumber.class] && [count unsignedIntegerValue]>0;
    }
    NSArray *methods=expanded?@[@"_updatePositionProviders", @"_refreshPositionProviders"]:
                               @[@"_refreshPositionProviders", @"_updatePositionProviders"];
    for (NSString *name in methods) {
        SEL refresh = NSSelectorFromString(name);
        NSMethodSignature *sig = [vc methodSignatureForSelector:refresh];
        if (sig.numberOfArguments != 2 || sig.methodReturnType[0] != 'v') continue;
        ((void(*)(id, SEL))objc_msgSend)(vc, refresh);
        [vc.view setNeedsLayout];
        return YES;
    }
    [vc.view setNeedsLayout];
    return NO;
}

// Restore only visibility this controller changed when leaving its compressed layout.
static char savedButtons;
static __weak UIViewController *compactOwner;
static CGSize compactSize;
static BOOL canArrange(UIViewController *vc) {
    if (CCPConnectivityCompact(vc)) return YES;
    if (!CCPConnectivityReturning(vc)) return NO;
    CGSize size=vc.viewIfLoaded.bounds.size;
    return CCPFitReturn55(true,vc==compactOwner,CCExpanded(vc),
                          size.width,size.height,compactSize.width,compactSize.height);
}
static void (*buttonsOriginal)(UIViewController *,SEL);
void CCPRestoreConnectionButtons(UIViewController *vc) {
    NSMapTable<UIView *,NSArray *> *saved=objc_getAssociatedObject(vc,&savedButtons);
    if (!saved) return;
    objc_setAssociatedObject(vc,&savedButtons,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    for (UIView *v in saved.keyEnumerator) {
        NSArray *state=[saved objectForKey:v];
        if (v.hidden!=[state[0] boolValue]) v.hidden=[state[0] boolValue];
        if (v.alpha!=[state[1] doubleValue]) v.alpha=[state[1] doubleValue];
    }
}
static void buttons(UIViewController *vc,SEL cmd) {
    NSDictionary *p=CCActive();
    CCPSplitBeforeLayout(vc);
    BOOL enabled=!CCPUseSplit(p) && CCFlag(p,@"ccbConnectivityLayoutEnabled");
    BOOL allowed=enabled && canArrange(vc);
    if (!allowed) CCPRestoreConnectionButtons(vc);
    buttonsOriginal(vc,cmd);
    // The original may have started a zoom or moved the module. Never
    // compress the six real hit targets while its container owns layout.
    // The original can also complete the return. Accept only this
    // controller's known compact bounds on the early closing path.
    if (!enabled || !canArrange(vc)) return;
    NSMapTable<UIView *,NSArray *> *saved=objc_getAssociatedObject(vc,&savedButtons);
    BOOL portrait=[CCField(vc,@"_isPortrait") ?: @YES boolValue];
    NSArray *items=CCField(vc,portrait?@"portraitButtonViewControllers":@"landscapeButtonViewControllers");
    if (![items isKindOfClass:NSArray.class] || !items.count) return;
    CCSize grid=CCConnectivityButtonGrid(connectivityMode(p),items.count);
    NSUInteger cols=grid.width,rows=grid.height;
    CGRect bounds=vc.view.bounds;
    if (CGRectIsEmpty(bounds)) return;
    compactOwner=vc;compactSize=bounds.size;
    CGSize button=CGSizeZero;
    SEL compressed=sel_registerName("_compressedButtonSize");
    NSMethodSignature *sig=[vc methodSignatureForSelector:compressed];
    if (sig.methodReturnLength==sizeof(CGSize) && strcmp(sig.methodReturnType,@encode(CGSize))==0)
        button=((CGSize(*)(id,SEL))objc_msgSend)(vc,compressed);
    if (!saved) {
        saved=[NSMapTable weakToStrongObjectsMapTable];
        objc_setAssociatedObject(vc,&savedButtons,saved,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    [UIView performWithoutAnimation:^{
        for (NSUInteger j=0;j<items.count;j++) {
            if (![items[j] isKindOfClass:UIViewController.class]) continue;
            UIView *v=[items[j] view];
            if (!v.superview || ![v isDescendantOfView:vc.view]) continue;
            if (![saved objectForKey:v]) [saved setObject:@[@(v.hidden),@(v.alpha)] forKey:v];
            BOOL hidden=j>=cols*rows;
            if (v.hidden!=hidden) v.hidden=hidden;
            if (v.hidden) continue;
            // iOS can leave the fifth and sixth buttons at alpha zero when collapsed.
            if (v.alpha!=1) v.alpha=1;
            CCRect box=CCCompressedButton(bounds.size.width,bounds.size.height,button.width,button.height,cols,rows,j);
            CGRect frame=CGRectMake(bounds.origin.x+box.x,bounds.origin.y+box.y,box.width,box.height);
            frame=[vc.view convertRect:frame toView:v.superview];
            if (!CGRectEqualToRect(v.frame,frame)) v.frame=frame;
        }
    }];
}
static void (*airDropOriginal)(UIViewController *,SEL,id);
static void airDrop(UIViewController *vc,SEL cmd,id sender) {
    NSDictionary *p=CCActive();
    if (NSThread.isMainThread && (CCPUseSplit(p) || CCFlag(p,@"ccbConnectivityLayoutEnabled")) &&
        UIDevice.currentDevice.userInterfaceIdiom==UIUserInterfaceIdiomPhone) {
        for (UIViewController *a=vc.parentViewController;a;a=a.parentViewController) {
            if (CCNamed(a,@"CCUIConnectivityModuleViewController") && !CCPConnectivityCompact(a)) break;
            SEL expand=sel_registerName("expandModule");
            if (CCNamed(a,@"CCUIContentModuleContainerViewController")) {
                // The AirDrop action still belongs to iOS. Only supplement
                // it with a single, ABI-checked expansion from a compact tile.
                NSMethodSignature *sig=[a methodSignatureForSelector:expand];
                if (sig.numberOfArguments==2 && sig.methodReturnType[0]=='v' && !CCExpanded(a) &&
                    !([a respondsToSelector:sel_registerName("isTransitioning")] && [CCField(a,@"isTransitioning") boolValue]))
                    ((void(*)(id,SEL))objc_msgSend)(a,expand);
                break;
            }
        }
    }
    airDropOriginal(vc,cmd,sender);
}
void CCInstallLayout(void) {
    CCPInstallNativeGroup();
    CCPInstallSplit();
    HOOK("CCUIModuleCollectionViewController","viewDidLoad",'v',collectionLoaded);
    HOOK("CCUIModuleCollectionViewController","contentModuleContainerViewController:willOpenExpandedModule:",'v',openingExpanded);
    HOOK("CCUIModuleCollectionViewController","contentModuleContainerViewController:didCloseExpandedModule:",'v',closedExpanded);
    HOOK("CCUIModuleCollectionViewController","_sizesForModuleIdentifiers:moduleInstanceByIdentifier:interfaceOrientation:",'@',sizes);
    HOOK("CCUIModuleSettings","layoutSizeForInterfaceOrientation:",'{',settingsSize);
    HOOK("CCUIModuleSettingsManager","moduleSettingsForModuleIdentifier:prototypeSize:",'@',manager);
    HOOK("CCUIContentModuleContext","moduleLayoutSizeForOrientation:",'{',contextSize);
    HOOK("CCUIModularControlCenterOverlayViewController","moduleLayoutSizeForContentModuleContext:forOrientation:",'{',moduleSize);
    HOOK("HUCCSmartGridContentViewController","moduleLayoutSizeForOrientation:",'{',homeSize);
    HOOK("NSBundle","infoDictionary",'@',bundleInfo);
    HOOK("NSBundle","objectForInfoDictionaryKey:",'@',bundleValue);
    HOOK("CCUIConnectivityModuleViewController","viewWillLayoutSubviews",'v',buttons);
    HOOK("CCUIConnectivityAirDropViewController","buttonTapped:",'v',airDrop);
}
