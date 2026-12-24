#import "Runtime.h"
#import "Split.h"
#import "VideoBackdrop.h"
#import "ThemeIndex119.h"
#import "Artwork.h"
#import <notify.h>

// All snapshots are immutable after publication on the main queue. Avoid
// enumerating, allocating stamps and comparing dictionaries on stable pulls.
@interface CCThemeSnapshot119 : NSObject
@property(nonatomic,copy) NSDictionary *files;
@property(nonatomic,copy) NSData *index;
@property(nonatomic) CFTimeInterval scanned;
@end
@implementation CCThemeSnapshot119
@end

// Only one metadata walk at a time. All UIKit changes are on main.
static uint64_t epoch;
static BOOL running,pending,visible;
static NSString *previousName;
static CCThemeSnapshot119 *previousFiles,*candidate;
static __weak UIView *panel;

static BOOL record119(NSMutableData *index,const char *path,CCDIYStamp stamp) {
    if (!index || !path) return NO;
    size_t n=strlen(path)+1;
    if (index.length+sizeof stamp+n>CCThemeIndexBudget119) return NO;
    [index appendBytes:&stamp length:sizeof stamp];
    [index appendBytes:path length:n];
    return YES;
}
static CCThemeSnapshot119 *snapshot(NSString *name,CCThemeSnapshot119 *known) {
    NSString *folder=CCThemeFolder(name);
    CFTimeInterval now=CACurrentMediaTime();
    if (folder && [folder isEqual:known.files[@"."]] && now-known.scanned<30 &&
        CCThemeIndexFresh119(known.index.bytes,known.index.length)) return known;
    CCThemeSnapshot119 *result=[CCThemeSnapshot119 new];
    if (!folder) {result.files=@{};return result;}
    NSMutableData *index=[NSMutableData data];
    struct stat root;
    const char *base=folder.fileSystemRepresentation;
    if (!base || lstat(base,&root) || !S_ISDIR(root.st_mode) ||
        !record119(index,base,CCDIYFileStamp(&root))) index=nil;
    NSDirectoryEnumerator *it=[NSFileManager.defaultManager enumeratorAtPath:folder];
    if (!it) return nil;
    NSMutableDictionary *map=[NSMutableDictionary dictionaryWithObject:folder forKey:@"."];
    for (NSString *file in it) {
        @autoreleasepool {
            NSString *path=[folder stringByAppendingPathComponent:file];
            const char *fs=path.fileSystemRepresentation;
            struct stat st;
            if (!fs || lstat(fs,&st)) {index=nil;continue;}
            if (S_ISDIR(st.st_mode)) {
                if (!record119(index,fs,CCDIYFileStamp(&st))) index=nil;
                continue;
            }
            if (!S_ISREG(st.st_mode)) continue;
            NSString *ext=file.pathExtension.lowercaseString;
            if (!([ext isEqual:@"png"] || [ext isEqual:@"caml"] || [ext isEqual:@"plist"] ||
                  [ext isEqual:@"xml"] || [ext isEqual:@"car"])) continue;
            CCDIYStamp stamp=CCDIYFileStamp(&st);
            if (!record119(index,fs,stamp)) index=nil;
            map[file]=[NSData dataWithBytes:&stamp length:sizeof stamp];
        }
    }
    result.files=map;result.index=index;result.scanned=now;
    return result;
}
static BOOL enabled(void) {
    NSDictionary *p=CCActive();
    return CCFlag(p,@"ccbMountlessEnabled") || CCFlag(p,@"ccbDIYIconEnabled");
}
static void refreshViews(void) {
    CCInvalidateThemeFiles();
    UIView *v=panel;
    BOOL shown=visible && v.window && !v.window.hidden;
    CCRefreshPanelSliders(shown?v:nil,NO);
    if (shown) {
        if (CCPUseSplit(CCActive())) CCPSplitRefresh();
        [v setNeedsLayout];
        CCVRecognitionRefresh();
    }
}
static void scan(void) {
    NSString *name=CCSafeName(CCActive()[CCTheme]);
    if (!name || !enabled()) return;
    if (running) {pending=YES;return;}
    running=YES;
    uint64_t ticket=epoch;
    BOOL same=[previousName isEqual:name];
    CCThemeSnapshot119 *prior=same?previousFiles:nil,*trial=candidate;
    uint64_t revision=CCArtworkRevision119();
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY,0),^{
        CCThemeSnapshot119 *result=snapshot(name,trial ?: prior);
        BOOL changed=prior && result!=prior && ![result.files isEqual:prior.files];
        BOOL stable=trial && (result==trial || [result.files isEqual:trial.files]);
        // Prime the initial cache only. A memory-pressure purge should
        // never be undone by a periodic check while the theme is idle.
        if (!prior && !trial && result.files[CCThemeArchive])
            CCWarmArtwork119(result.files[@"."],revision);
        dispatch_async(dispatch_get_main_queue(),^{
            running=NO;
            BOOL valid=result && enabled() && [name isEqual:CCActive()[CCTheme]];
            CCDIYAction action=CCDIYResolve(valid,ticket==epoch,same,changed,stable);
            if (action==CCDIYCheckAgain) {
                // Do not display half a package while a file manager is copying it.
                candidate=result;
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW,180*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
                    if (ticket==epoch && candidate==result) scan();
                });
            } else if (action==CCDIYBaseline || action==CCDIYApply) {
                previousName=name;previousFiles=result;candidate=nil;
                if (action==CCDIYApply) {
                    refreshViews();
                    if ([NSProcessInfo.processInfo.processName isEqual:@"SpringBoard"])
                        notify_post("com.saoqiang.controllcenter.theme-assets");
                }
            }
            if (pending) {pending=NO;if (action!=CCDIYCheckAgain) scan();}
        });
    });
}
static void monitor(uint64_t ticket) {
    if (!visible || ticket!=epoch || !enabled() || !CCSafeName(CCActive()[CCTheme])) return;
    scan();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,3*NSEC_PER_SEC),dispatch_get_main_queue(),^{
        if (!visible || ticket!=epoch) return;
        if (!panel.window || panel.window.hidden) {CCWatchTheme(nil,NO);return;}
        monitor(ticket);
    });
}
void CCWatchTheme(UIView *view,BOOL showing) {
    if (!NSThread.isMainThread || (visible==showing && panel==view)) return;
    panel=view;visible=showing;
    epoch++;candidate=nil;pending=NO;
    if (showing) {
        CCThemeBeginPresentation();
        monitor(epoch);
    }
}
void CCCheckTheme(void) {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(),^{CCCheckTheme();});return; }
    static dispatch_once_t once;
    dispatch_once(&once,^{
        int token;
        notify_register_dispatch("com.saoqiang.controllcenter.theme-assets",&token,dispatch_get_main_queue(),^(int t){
            scan();
        });
        notify_register_dispatch(CCThemeRefresh,&token,dispatch_get_main_queue(),^(int t){
            if (!enabled()) return;
            refreshViews();
            previousFiles=nil;previousName=nil;
            CCCheckTheme();
        });
    });
    epoch++;candidate=nil;pending=NO;
    if (visible) monitor(epoch);
    else scan();
}
