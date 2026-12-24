#import "VideoTargets.h"
#import "VideoStore.h"
#import "Language84.h"
#import "StackPicker.h"
#import "ModuleGIFTargets.h"
#import "ModuleGIF.h"
#import "StackSurface.h"

// Only Settings reads bundle metadata. Neither the render loop nor a
// SpringBoard presentation reads Info.plist or loads a module executable.
@protocol CCPAppleMetadata <NSObject>
- (NSURL *)moduleBundleURL;
@end
@protocol CCPAppleRepository <NSObject>
+ (instancetype)repositoryWithDefaults;
- (NSSet<NSString *> *)loadableModuleIdentifiers;
- (id<CCPAppleMetadata>)moduleMetadataForModuleIdentifier:(NSString *)key;
- (void)invalidate;
@end
static NSDictionary *catalog;
static NSMutableArray *callbacks;
static CFTimeInterval refreshed;

static NSString *cleanTitle(id title) {
    if (![title isKindOfClass:NSString.class] || [title length]>100) return nil;
    NSString *text=[title stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    return text.length?text:nil;
}
static NSString *fallbackTitle(NSString *key) {
    int index=CCPStackIndex(key.UTF8String);
    if (index<0) index=CCPKnownControl(key.UTF8String,NULL);
    if (index>=0) return @(CCPStackItems[index].title);
    NSString *piece=[key componentsSeparatedByString:@"."].lastObject;
    if ([piece hasSuffix:@"Module"] && piece.length>6) piece=[piece substringToIndex:piece.length-6];
    return piece.length?piece:key;
}
NSString *CCPDisplayModule(NSString *key) {
    return CCText84(catalog[@"titles"][key] ?: fallbackTitle(key));
}
NSArray *CCPCatalogKeys(void) { return catalog[@"keys"] ?: @[]; }
NSString *CCPCatalogID(NSString *key) { return catalog[@"aliases"][key] ?: key; }
NSString *CCPSizeNote(NSString *key,NSDictionary *options) {
    NSString *special=catalog[@"special"][key];
    if (special) return CCText84(special);
    if ([catalog[@"large"] containsObject:key]) {
        return CCText84(@"Mô-đun này cần nhiều hơn một hàng. iOS sẽ giữ kích thước gốc.");
    }
    return nil;
}
static BOOL systemURL(NSURL *url) {
    return [url isKindOfClass:NSURL.class] && url.isFileURL &&
        [url.path.stringByStandardizingPath hasPrefix:@"/System/Library/"];
}
static NSDictionary *readCatalog(void) {
    NSMutableDictionary *bundles=[NSMutableDictionary dictionary];
    // The native repository knows which modules are loadable for this
    // device. It is optional in Preferences on older builds.
    id<CCPAppleRepository> repo=nil;
    @try {
        Class<CCPAppleRepository> cls=NSClassFromString(@"CCSModuleRepository");
        if ([cls respondsToSelector:@selector(repositoryWithDefaults)]) repo=[cls repositoryWithDefaults];
        if ([repo respondsToSelector:@selector(loadableModuleIdentifiers)]) {
            for (NSString *key in repo.loadableModuleIdentifiers) {
                if (!CCPValidSystemID(key)) continue;
                id<CCPAppleMetadata> meta=[repo respondsToSelector:@selector(moduleMetadataForModuleIdentifier:)] ?
                    [repo moduleMetadataForModuleIdentifier:key]:nil;
                NSURL *url=[meta respondsToSelector:@selector(moduleBundleURL)]?meta.moduleBundleURL:nil;
                if (!url || systemURL(url)) bundles[key]=url ?: NSNull.null;
            }
        }
    } @catch (NSException *e) { [bundles removeAllObjects]; }
    if ([repo respondsToSelector:@selector(invalidate)]) [repo invalidate];

    // CCSupport can expose controls omitted by the default Apple filter.
    // Read the stock directory only. Do not load executable bundle code.
    NSURL *root=[NSURL fileURLWithPath:@"/System/Library/ControlCenter/Bundles" isDirectory:YES];
    for (NSURL *url in [NSFileManager.defaultManager contentsOfDirectoryAtURL:root
                         includingPropertiesForKeys:nil options:NSDirectoryEnumerationSkipsHiddenFiles error:nil]) {
        if (![url.pathExtension.lowercaseString isEqual:@"bundle"] || !systemURL(url.URLByResolvingSymlinksInPath)) continue;
        NSString *key=[NSBundle bundleWithURL:url].bundleIdentifier;
        if (CCPValidSystemID(key) && (!bundles[key] || bundles[key]==NSNull.null)) bundles[key]=url;
    }
    NSMutableDictionary *titles=[NSMutableDictionary new],*aliases=[NSMutableDictionary new];
    NSMutableDictionary *videoSlots=[NSMutableDictionary new];
    NSMutableDictionary *special=[NSMutableDictionary new],*gifSlots=[NSMutableDictionary new];
    NSMutableSet *large=[NSMutableSet new];
    for (NSString *key in [bundles.allKeys sortedArrayUsingSelector:@selector(compare:)]) {
        NSURL *url=bundles[key]==NSNull.null?nil:bundles[key];
        NSBundle *bundle=url?[NSBundle bundleWithURL:url]:nil;
        NSString *name=url.lastPathComponent.stringByDeletingPathExtension;
        int target=CCGIFTarget(key.UTF8String);
        int byBundle=CCGIFTarget(name.UTF8String);
        if (target==-1 || byBundle==CCGIFQuickNote) target=byBundle;
        gifSlots[key]=@(target);
        int video=CCVModule(name.UTF8String);
        videoSlots[key]=@(video>0?video:CCVModule(key.UTF8String));
        int index=CCPKnownControl(key.UTF8String,name.UTF8String);
        NSString *title=nil;
        if (index>=0) {
            NSString *alias=CCPStackFallback(index);
            title=@(CCPStackItems[index].title);
            if (!aliases[alias]) aliases[alias]=key;
            else title=[NSString stringWithFormat:@"%@ (%@)",title,name ?: key];
        }
        CCModuleKind kind=CCMatchModule(key.UTF8String).kind;
        if (kind==CCModuleOther) kind=CCMatchModule(name.UTF8String).kind;
        if (kind==CCModuleConnectivity) {
            title=@"Kết nối";
            special[key]=@"Cụm kết nối có bố cục riêng trong Điều Chỉnh Bố Cục Connectivity.";
        } else if (CCIsLevelModule(kind)) {
            title=kind==CCModuleVolume?@"Âm lượng":@"Độ sáng";
        } else if ([key isEqual:@"com.apple.mediaremote.controlcenter.nowplaying"] ||
                   [name isEqual:@"MediaControlsModule"] || [name isEqual:@"NowPlayingModule"]) {
            title=@"Đang phát";
            special[key]=@"Trình phát cần nhiều hàng để giữ đầy đủ điều khiển.";
        } else if ([name isEqual:@"FocusUIModule"] || [name isEqual:@"FocusModule"]) title=@"Tập trung";
        if (!title && name) title=@{@"QRCodeModule":@"Quét mã", @"CodeScannerModule":@"Quét mã",
            @"SoundRecognitionModule":@"Nhận biết âm thanh", @"BackgroundSoundsModule":@"Âm thanh trong nền",
            @"AccessibilitySoundRecognitionControlCenterModule":@"Nhận biết âm thanh",
            @"DoNotDisturbModule":@"Không làm phiền", @"AccessibilityHearingAidsModule":@"Thính giác",
            @"ScreenMirroringModule":@"Phản chiếu màn hình", @"AccessibilityTextSizeModule":@"Cỡ chữ",
            @"QuickNoteModule":@"Ghi chú nhanh", @"CarModeModule":@"Lái xe",
            @"MusicRecognitionModule":@"Nhận dạng nhạc", @"VoiceControlModule":@"Điều khiển bằng giọng nói"}[name];
        if (!title) title=cleanTitle([bundle objectForInfoDictionaryKey:@"CFBundleDisplayName"]) ?:
                          cleanTitle([bundle objectForInfoDictionaryKey:@"CFBundleName"]) ?: fallbackTitle(name ?: key);
        titles[key]=title;
        id size=[bundle objectForInfoDictionaryKey:@"CCSModuleSize"];
        if ([size isKindOfClass:NSDictionary.class] && !CCIsLevelModule(kind)) {
            if ([size[@"Portrait"] isKindOfClass:NSDictionary.class]) size=size[@"Portrait"];
            CCSize actual={
                [size[@"Width"] isKindOfClass:NSNumber.class]?[size[@"Width"] unsignedIntegerValue]:1,
                [size[@"Height"] isKindOfClass:NSNumber.class]?[size[@"Height"] unsignedIntegerValue]:1
            };
            CCSize compact=CCPCompactSize(actual,kind);
            if (compact.height>1 || compact.width>2) [large addObject:key];
        }
    }
    NSMutableArray *keys=[NSMutableArray array];
    for (int i=0;i<CCPStackCount;i++) {
        NSString *alias=CCPStackFallback(i);
        if (aliases[alias]) [keys addObject:aliases[alias]];
        else if (!bundles.count) [keys addObject:alias];
    }
    NSArray *extras=[bundles.allKeys sortedArrayUsingComparator:^NSComparisonResult(NSString *a,NSString *b) {
        NSComparisonResult cmp=[titles[a] localizedStandardCompare:titles[b]];
        return cmp==NSOrderedSame?[a compare:b]:cmp;
    }];
    for (NSString *key in extras) if (![keys containsObject:key]) [keys addObject:key];
    return @{@"keys":keys,@"titles":titles,@"aliases":aliases,
             @"large":large,@"special":special,@"gifSlots":gifSlots,@"videoSlots":videoSlots};
}
void CCPFetchModules(void (^ready)(void)) {
    // Main queue owns the snapshot. Coalesce concurrent picker and page reads.
    if (catalog && CACurrentMediaTime()-refreshed<45) { ready(); return; }
    if (!callbacks) callbacks=[NSMutableArray array];
    [callbacks addObject:[ready copy]];
    if (callbacks.count>1) return;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
        NSDictionary *snapshot=nil;
        @try { snapshot=readCatalog(); }
        @catch (NSException *e) {
            NSMutableArray *keys=[NSMutableArray array];
            for (int i=0;i<CCPStackCount;i++) [keys addObject:CCPStackFallback(i)];
            snapshot=@{@"keys":keys};
        }
        dispatch_async(dispatch_get_main_queue(),^{
            catalog=snapshot;
            refreshed=CACurrentMediaTime();
            NSArray *batch=callbacks;
            callbacks=nil;
            for (void (^block)(void) in batch) block();
        });
    });
}

// Position 63 is not always available for CCVPN after an upgrade. Mirror
// the existing high-end reservation without relocating anyone's selection.
NSArray<NSNumber *> *CCPExtraSlots114(NSDictionary *settings,BOOL video) {
    NSMutableArray *slots=[NSMutableArray array];
    NSNumber *lastFree=nil;
    BOOL vpn=NO;
    for (int i=video?CCVDevice112:CCGIFKnown;i<(video?CCVCount:CCGIFCount);i++) {
        NSString *key=settings[video?CCVSystemKey112(i):CCGIFKey(i,@"System")];
        if (!video && [key isEqual:@"CCVPN"]) {vpn=YES;continue;}
        if (!CCPValidSystemID(key)) lastFree=@(i);
        [slots addObject:@(i)];
    }
    if (!video && !vpn && lastFree) [slots removeObject:lastFree];
    return slots;
}
static NSDictionary *offer114(NSString *identifier) {
    return @{@"title":@"",@"footer":@"",@"rows":@[@{@"kind":@"action",
        @"key":@"offer114",@"offer114":identifier,@"title":CCPDisplayModule(identifier),
        @"note":CCText84(@"Chọn vị trí để liên kết mô-đun này")}]};
}
static void manage114(NSMutableArray *groups,NSDictionary *settings,BOOL video) {
    NSArray *slots=CCPExtraSlots114(settings,video);
    unsigned used=0;
    for (NSNumber *n in slots) {
        int i=n.intValue;
        if (CCPValidSystemID(settings[video?CCVSystemKey112(i):CCGIFKey(i,@"System")])) used++;
    }
    if (!used) return;
    NSString *note=[NSString stringWithFormat:CCText84(@"Đang dùng %u/%u vị trí bổ sung"),used,(unsigned)slots.count];
    NSDictionary *row=@{@"kind":@"action",@"key":@"manage114",@"title":CCText84(@"Quản lý liên kết mô-đun"),@"note":note};
    [groups insertObject:@{@"title":@"",@"footer":@"",@"rows":@[row]} atIndex:MIN(1u,groups.count)];
}
// Device-only Apple controls get a durable ID on their first toggle.
// Catalog sorting, new controls and locale changes must never move a GIF.
NSArray *CCPGIFModules(NSArray *base,NSDictionary *settings) {
    NSMutableArray *groups=[base mutableCopy];
    NSMutableDictionary *reserved=[NSMutableDictionary dictionary];
    NSMutableIndexSet *available=[NSMutableIndexSet indexSetWithIndexesInRange:
        NSMakeRange(CCGIFKnown,CCGIFCount-CCGIFKnown)];
    for (int i=CCGIFKnown;i<CCGIFCount;i++) {
        NSString *key=settings[CCGIFKey(i,@"System")];
        if (!CCPValidSystemID(key) && ![key isEqual:@"CCVPN"]) continue;
        [available removeIndex:i];reserved[key]=@(i);
    }
    // Reserve from the high end, without moving an installed Apple module.
    NSUInteger vpn=reserved[@"CCVPN"]?[reserved[@"CCVPN"] unsignedIntegerValue]:available.lastIndex;
    if (vpn!=NSNotFound) {
        [available removeIndex:vpn];
        NSDictionary *child=@{@"kind":@"moduleGIF",@"slot":@(vpn),@"title":@"CCVPN",
            @"key":CCGIFKey((int)vpn,@"Asset"),@"default":@""};
        NSDictionary *row=@{@"kind":@"toggle",@"key":CCGIFGate((int)vpn),@"default":@NO,
            @"title":CCText84(@"GIF CCVPN"),@"children":@[child],
            @"systemID":@"CCVPN",@"systemSlot":@(vpn)};
        [groups insertObject:@{@"title":@"",@"rows":@[row],@"footer":@""} atIndex:MIN(18,groups.count)];
    }
    BOOL firstDevice=YES;
    for (NSString *key in CCPCatalogKeys()) {
        if (!CCPValidSystemID(key) || !catalog[@"gifSlots"][key] ||
            [catalog[@"gifSlots"][key] intValue]!=-1) continue;
        NSUInteger index=reserved[key]?[reserved[key] unsignedIntegerValue]:available.firstIndex;
        if (index==NSNotFound) { [groups addObject:offer114(key)];continue; }
        [available removeIndex:index];
        int slot=(int)index;
        NSString *title=CCPDisplayModule(key);
        NSDictionary *child=@{@"kind":@"moduleGIF",@"slot":@(slot),@"title":title,
            @"key":CCGIFKey(slot,@"Asset"),@"default":@""};
        NSDictionary *row=@{@"kind":@"toggle",@"key":CCGIFGate(slot),@"default":@NO,
            @"title":[@"GIF " stringByAppendingString:title],@"children":@[child],
            @"systemID":key,@"systemSlot":@(slot)};
        [groups addObject:@{@"title":firstDevice?CCText84(@"Mô-đun khác trên thiết bị"):@"",
                            @"rows":@[row],@"footer":@""}];
        firstDevice=NO;
    }
    manage114(groups,settings,NO);
    return groups;
}

NSArray *CCPVideoModules112(NSArray *base,NSDictionary *settings) {
    NSMutableArray *groups=[base mutableCopy];
    NSMutableDictionary *reserved=[NSMutableDictionary dictionary];
    NSMutableIndexSet *available=[NSMutableIndexSet indexSetWithIndexesInRange:
        NSMakeRange(CCVDevice112,CCVCount-CCVDevice112)];
    for (int i=CCVDevice112;i<CCVCount;i++) {
        NSString *key=settings[CCVSystemKey112(i)];
        if (!CCPValidSystemID(key)) continue;
        [available removeIndex:i];reserved[key]=@(i);
    }
    for (NSString *key in CCPCatalogKeys()) {
        if (!CCPValidSystemID(key) || !catalog[@"videoSlots"][key] ||
            [catalog[@"videoSlots"][key] intValue]>=0) continue;
        NSUInteger index=reserved[key]?[reserved[key] unsignedIntegerValue]:available.firstIndex;
        if (index==NSNotFound) { [groups addObject:offer114(key)];continue; }
        [available removeIndex:index];
        int slot=(int)index;
        NSString *title=[CCText84(@"Video ") stringByAppendingString:CCPDisplayModule(key)];
        NSDictionary *row=@{@"kind":@"toggle",@"key":CCVKey(slot,YES),@"default":@NO,
            @"title":title,@"systemID":key,@"systemSlot":@(slot)};
        NSDictionary *media=@{@"kind":@"video",@"slot":@(slot),@"title":CCText84(@"Tuỳ Chỉnh Video"),
            @"key":CCVKey(slot,NO),@"default":@""};
        [groups addObject:@{@"title":groups.count==base.count?CCText84(@"Mô-đun khác trên thiết bị"):@"",
                            @"rows":@[row,media],@"footer":@""}];
    }
    manage114(groups,settings,YES);
    return groups;
}
