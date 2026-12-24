#import "Runtime.h"
#import "StackOptions.h"
#import "StackHealth.h"
#import "StackPlacement.h"
#import "StackSync.h"

// Resolve only system modules. No second module instances, persistent
// reordering, custom button views or copies of the active CAML packages.
@protocol CCPRepository <NSObject>
- (id)moduleMetadataForModuleIdentifier:(NSString *)key;
- (NSSet *)loadableModuleIdentifiers;
@end
@protocol CCPManager <NSObject>
+ (instancetype)sharedInstance;
- (NSArray *)moduleInstances;
@end
@interface CCPGroupRegistry : NSObject
@property(atomic,copy) NSArray<NSString *> *rows;
@end
@implementation CCPGroupRegistry
@end
static CCPGroupRegistry *registry;
static CCPStackSync syncState;
static NSArray *previousRows;
static BOOL emptyApplied,needsResolution,applying;
BOOL CCPChangingGroup(void) { return applying; }
static BOOL inSpringBoard(void) {
    return [NSBundle.mainBundle.bundleIdentifier isEqual:@"com.apple.springboard"] ||
           [NSProcessInfo.processInfo.processName isEqual:@"SpringBoard"];
}
NSArray *CCPGroupIdentifiers(void) { return registry.rows; }
static NSArray *(*liveOrderOriginal)(id,SEL);
static NSArray *liveOrder(id self,SEL cmd) {
    NSArray *base=liveOrderOriginal(self,cmd);
    if (![base isKindOfClass:NSArray.class]) return base;
    // The obsolete bundle can still be present in the user's v16 order.
    NSMutableArray *out=nil;
    if ([base containsObject:CCPStackIdentifier]) {
        out=[base mutableCopy];
        [out removeObject:CCPStackIdentifier];
    }
    NSArray *rows=CCPGroupIdentifiers();
    if (rows.count==3 && CCPStackIsOn(CCActive())) {
        for (NSString *key in rows) {
            if ([base containsObject:key]) continue;
            if (!out) out=[base mutableCopy];
            [out addObject:key];
        }
    }
    if (!out) return base;
    return [base isKindOfClass:NSMutableArray.class]?out:[out copy];
}
void CCPInstallGroupMembership(void) {
    if (liveOrderOriginal || !inSpringBoard()) return;
    if (!registry) registry=[CCPGroupRegistry new];
    HOOK("CCUIModuleSettingsManager","orderedEnabledModuleIdentifiers",'@',liveOrder);
}
static void matchSystem(NSMutableDictionary *found,NSArray<NSString *> *wanted,NSString *key,id metadata) {
    if (!CCPValidSystemID(key)) return;
    NSURL *url=CCField(metadata,@"moduleBundleURL");
    if (url && (![url isKindOfClass:NSURL.class] || !url.fileURL ||
        ![url.path hasPrefix:@"/System/Library/"])) return;
    const char *selected[]={wanted[0].UTF8String,wanted[1].UTF8String,wanted[2].UTF8String};
    int row=CCPFindRow(selected,key.UTF8String,url.lastPathComponent.UTF8String);
    if (row>=0 && !found[@(row)] && ![found.allValues containsObject:key]) found[@(row)]=key;
}
// A settings provider or a repository can be absent while a real, fully
// populated grid is already on screen. Prefer that grid over guessed IDs.
void CCPIdentifyVisibleRows(NSArray *keys,NSDictionary *instances) {
    if (!registry || registry.rows.count || !CCPNativeGridSupported() ||
        !NSThread.isMainThread || !CCPStackIsOn(CCActive()) ||
        ![keys isKindOfClass:NSArray.class] || keys.count<3) return;
    NSArray<NSString *> *wanted=CCPStackRead(CCActive());
    NSMutableDictionary *found=[NSMutableDictionary new];
    BOOL haveInstances=[instances isKindOfClass:NSDictionary.class];
    for (NSString *key in keys) {
        if (![key isKindOfClass:NSString.class] || ![key hasPrefix:@"com.apple."]) continue;
        id meta=haveInstances?CCField(instances[key],@"metadata"):nil;
        matchSystem(found,wanted,key,meta);
        if (found.count==3) {
            registry.rows=@[found[@0],found[@1],found[@2]];
            CCPSetGroupAvailability(7);
            return;
        }
    }
}
static NSArray *resolve(NSDictionary *p,unsigned *mask) {
    NSArray<NSString *> *wanted=CCPStackRead(p);
    NSMutableDictionary *found=[NSMutableDictionary new];
    @try {
        Class<CCPManager> cls=NSClassFromString(@"CCUIModuleInstanceManager");
        id<CCPManager> manager=CCPActiveModuleManager();
        if (!manager && [cls respondsToSelector:@selector(sharedInstance)]) manager=[cls sharedInstance];
        id items=[manager respondsToSelector:@selector(moduleInstances)]?[manager moduleInstances]:nil;
        if ([items isKindOfClass:NSDictionary.class]) items=[items allValues];
        for (id instance in items) {
            id meta=CCField(instance,@"metadata");
            matchSystem(found,wanted,CCField(meta,@"moduleIdentifier"),meta);
        }
        if (found.count<3) {
            for (id key in CCField(manager,@"enabledModuleIdentifiers")) matchSystem(found,wanted,key,nil);
        }
        if (found.count<3 && liveOrderOriginal) {
            id<CCPRepository> repo=CCField(manager,@"_repository");
            NSSet *loadable=[repo respondsToSelector:@selector(loadableModuleIdentifiers)]?[repo loadableModuleIdentifiers]:nil;
            for (NSString *key in loadable) {
                matchSystem(found,wanted,key,nil);
                if (found.count==3) break;
            }
            if (found.count<3 && [repo respondsToSelector:@selector(moduleMetadataForModuleIdentifier:)]) {
                for (NSString *key in loadable) {
                    if (![key isKindOfClass:NSString.class] || ![key hasPrefix:@"com.apple."]) continue;
                    matchSystem(found,wanted,key,[repo moduleMetadataForModuleIdentifier:key]);
                    if (found.count==3) break;
                }
            }
        }
    } @catch (NSException *error) { /* A partially loaded repository is retried. */ }
    *mask=0;
    for (int row=0;row<3;row++) if (found[@(row)]) *mask|=1u<<row;
    return *mask==7?@[found[@0],found[@1],found[@2]]:@[];
}
static void reconcile(uint64_t ticket);
static void retry(uint64_t ticket) {
    unsigned delay=CCPStackRetryDelay(&syncState);
    if (delay) dispatch_after(dispatch_time(DISPATCH_TIME_NOW,delay*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
        reconcile(ticket);
    });
}
static void reconcile(uint64_t ticket) {
    NSDictionary *p=CCActive();
    if (!CCPStackCurrent(syncState,ticket,CCPStackIsOn(p))) return;
    if (CCPDeferForExpansion()) {
        // Leave the previous views and plate intact until iOS closes the
        // expanded controller. The close callback resumes the latest ticket.
        retry(ticket);
        return;
    }
    BOOL enabled=syncState.enabled;
    unsigned mask=0;
    NSArray *rows=@[];
    if (enabled && CCPNativeGridSupported()) {
        if (!needsResolution && registry.rows.count==3) { rows=registry.rows; mask=7; }
        else rows=resolve(p,&mask);
    }
    if (!CCPStackCurrent(syncState,ticket,CCPStackIsOn(CCActive()))) return;
    needsResolution=NO;
    if (![registry.rows isEqual:rows]) {
        registry.rows=rows;
        CCPGroupChange(rows);
    }
    CCPSetGroupAvailability(mask);
    // A missing choice should not cause repeated rebuilds of an unchanged grid.
    BOOL needsApply=CCPStackNeedsApply(enabled,rows.count!=0,emptyApplied);
    BOOL applied=YES;
    if (needsApply) {
        [CATransaction begin]; [CATransaction setDisableActions:YES];
        applying=YES;
        @try {
            applied=CCPApplyStackMembership(rows,previousRows ?: @[]);
            UIView *collection=CCPVisibleModuleCollection();
            if (collection) {
                [collection setNeedsLayout];
                if (collection.window) [collection layoutIfNeeded];
            }
        } @finally {
            applying=NO;
            [CATransaction commit];
        }
        if (enabled && ticket==syncState.generation && CCPVisibleModuleCollection().window)
            CCPGroupRefresh();
    }
    if (ticket!=syncState.generation) return;
    if (applied) {
        previousRows=nil;
        emptyApplied=!rows.count;
    }
    // A synchronous grid rebuild can have supplied the complete live rows.
    if (enabled && registry.rows.count==3) mask=7;
    if (applied && (!enabled || mask==7)) { syncState.pending=false; return; }
    if (enabled && mask!=7)
        CCPReportHealth(CCPNativeGridSupported()?CCPStackResult(true,false,mask):CCPPanelMissing);
    retry(ticket);
}
static void request(BOOL enabled) {
    if (registry.rows.count) {
        NSMutableOrderedSet *old=[NSMutableOrderedSet orderedSetWithArray:previousRows ?: @[]];
        [old addObjectsFromArray:registry.rows];
        previousRows=old.array;
    }
    // Resolve in the coalesced callback. Do not clear valid neighboring
    // rows or expose an empty grid in between two picker edits.
    needsResolution=YES;
    emptyApplied=NO;
    CCPReportHealth(CCPUnknown);
    uint64_t ticket=CCPStackRequest(&syncState,enabled);
    dispatch_async(dispatch_get_main_queue(),^{ reconcile(ticket); });
}
void CCPStartStackRegistration(NSDictionary *preferences) {
    if (!inSpringBoard()) return;
    dispatch_async(dispatch_get_main_queue(),^{
        if (!syncState.generation && CCPStackIsOn(preferences) && CCPStackIsOn(CCActive())) request(YES);
    });
}
void CCPResumeStackRegistration(void) {
    if (NSThread.isMainThread && CCPStackOnPresentation(&syncState,applying))
        reconcile(syncState.generation);
}
void CCPStackCollectionReady(void) {
    if (!NSThread.isMainThread || !CCPStackOnReady(&syncState)) return;
    emptyApplied=NO;
    uint64_t ticket=syncState.generation;
    // Wait until UIKit has finished closing its expanded controller. This
    // callback loses ownership if the user made a newer choice in the meantime.
    dispatch_async(dispatch_get_main_queue(),^{ reconcile(ticket); });
}
void CCPUpdateStackRegistration(NSDictionary *before,NSDictionary *after) {
    if (inSpringBoard() && CCPStackSelectionChanged(before,after)) request(CCPStackIsOn(after));
}
