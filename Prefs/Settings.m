#import "Language84.h"
#import "ModuleGallery.h"
#import "MusicRange.h"
#import "Effect110.h"
#import "SpectrumPalette.h"
#import "AlbumMaskPicker.h"
#import "MusicButtons.h"
#import "MusicArtImport.h"
#import "CornerIcon.h"
#import <PhotosUI/PhotosUI.h>
#import "SquareSlider.h"
#import "GlowThickness.h"
#import "CCPIcons.h"
#import <notify.h>
#import "ConnectionEditor.h"
#import "ConnectionTile.h"
#import "VideoStore.h"
#import "StackPicker.h"
#import "VideoGallery.h"
#import "VideoImport.h"
#import "StackHealth.h"
#import "AlbumStatus.h"
#import "BarStylePicker.h"
#import "MusicBars.h"
#import <QuartzCore/QuartzCore.h>

// Supplied by Preferences.framework.
@interface PSViewController : UIViewController
@end
@interface ControllCenterPlusRootController : PSViewController
    <UITableViewDelegate,UITableViewDataSource,UIColorPickerViewControllerDelegate,UISearchBarDelegate,PHPickerViewControllerDelegate>
@property(nonatomic,strong) UITableView *list;
@property(nonatomic,strong) UISearchBar *search;
@property(nonatomic,strong) CCPStackPicker *stackPicker;
@property(nonatomic,weak) CCPConnectionEditor *connectionEditor;
@property(nonatomic,copy) NSArray *sections;
@property(nonatomic,copy) NSString *page;
@property(nonatomic,copy) NSDictionary *settings;
@property(nonatomic,copy) NSArray *themes;
@property(nonatomic) NSUInteger scanID;
@property(nonatomic) NSUInteger gifNameRevision,gifBatchDepth;
@property(nonatomic,copy) NSDictionary<NSString *,NSString *> *gifNames,*pendingGIFNames;
@property(nonatomic,copy) NSString *editingKey;
@property(nonatomic) int healthObserver;
@property(nonatomic) BOOL observingHealth;
@property(nonatomic) BOOL fxExpanded110;
@property(nonatomic) CCPStackHealth health;
@property(nonatomic,strong) NSProgress *cornerTransfer;
@property(nonatomic,copy) NSString *cornerOriginal;
@property(nonatomic,copy) NSString *assetName94;
@property(nonatomic) BOOL pickingCover94;
@property(nonatomic) NSUInteger cornerRevision;
@property(nonatomic) BOOL cornerSaving;
@end

static NSDictionary *schema(void) {
    static NSDictionary *pages;
    static dispatch_once_t once;
    dispatch_once(&once,^{
        NSString *path=[ControllCenterPlusResources() pathForResource:@"Settings" ofType:@"json"];
        NSData *d=path?[NSData dataWithContentsOfFile:path]:nil;
        id model=d?[NSJSONSerialization JSONObjectWithData:d options:0 error:NULL]:nil;
        if ([model isKindOfClass:NSDictionary.class]) pages=model;
    });
    return CCSchema84(pages);
}
// Section positions are not video slots. Only a media row owns a destination.
static NSArray<NSString *> *videoTitles(void) {
    NSMutableArray *names=[NSMutableArray arrayWithCapacity:CCVCount];
    for (NSInteger i=0;i<CCVCount;i++) [names addObject:@""];
    NSDictionary *p=CCRead();
    for (int i=0;i<CCPCount;i++) names[CCVPart112(i)]=CCPFullName(i);
    for (int i=CCVDevice112;i<CCVCount;i++)
        if (CCPValidSystemID(p[CCVSystemKey112(i)])) names[i]=p[CCVSystemKey112(i)];
    for (NSDictionary *group in CCPVideoModules112(schema()[@"Video"],p)) {
        NSArray *rows=group[@"rows"];
        for (NSDictionary *item in rows) {
            if (![item[@"kind"] isEqual:@"video"]) continue;
            NSInteger slot=[item[@"slot"] integerValue];
            if (slot>=0 && slot<CCVCount) names[slot]=rows.firstObject[@"title"] ?: @"";
        }
    }
    return names;
}
static NSArray *availableThemes(void) {
    NSFileManager *fm=NSFileManager.defaultManager;
    NSMutableSet *candidates=[NSMutableSet set];
    for (NSString *root in CCThemeRoots()) {
        NSArray *entries=[fm contentsOfDirectoryAtPath:root error:NULL];
        if (entries) [candidates addObjectsFromArray:entries];
    }
    NSMutableArray *names=[NSMutableArray new];
    for (NSString *n in candidates) {
        NSString *folder=CCThemeFolder(n);
        if (!folder) continue;
        if ([fm isReadableFileAtPath:[folder stringByAppendingPathComponent:CCThemeArchive]]) {
            [names addObject:n];
            continue;
        }
        for (NSString *f in [fm enumeratorAtPath:folder]) {
            NSString *parent=f.stringByDeletingLastPathComponent;
            BOOL caml=[f.lastPathComponent isEqual:@"main.caml"] && [parent.pathExtension.lowercaseString isEqual:@"ca"];
            BOOL png=[f.pathExtension.lowercaseString isEqual:@"png"] &&
                ([parent isEqual:@"diy"] || [parent isEqual:@"AppIcon"] ||
                 [parent isEqual:@"Assets"] || [parent isEqual:@"Symbols"]);
            if ((caml || png) && [fm isReadableFileAtPath:[folder stringByAppendingPathComponent:f]]) {
                [names addObject:n];
                break;
            }
        }
    }
    return [names sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
}
static NSString *folded(NSString *text) {
    NSString *s=[[text ?: @"" stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet]
        stringByFoldingWithOptions:NSDiacriticInsensitiveSearch locale:[NSLocale localeWithLocaleIdentifier:@"vi_VN"]];
    return [s.lowercaseString stringByReplacingOccurrencesOfString:@"đ" withString:@"d"];
}
static UIAlertAction *action(NSString *name,void(^handler)(void)) {
    return [UIAlertAction actionWithTitle:name style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){ handler(); }];
}
static UIAlertAction *cancel(void) {
    return [UIAlertAction actionWithTitle:CCText84(@"Hủy") style:UIAlertActionStyleCancel handler:nil];
}
NSBundle *ControllCenterPlusResources(void) { return [NSBundle bundleForClass:ControllCenterPlusRootController.class]; }
// Visual-only: anime header banner, replacing the gradient title text.
@interface CCPTitleHeader : UIView
@end
@implementation CCPTitleHeader
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.backgroundColor=UIColor.clearColor;
        UIImage *banner=[UIImage imageNamed:@"HeaderBanner" inBundle:ControllCenterPlusResources()
            compatibleWithTraitCollection:nil];
        if (banner) {
            UIImageView *view=[[UIImageView alloc] initWithImage:banner];
            view.contentMode=UIViewContentModeScaleAspectFit;
            view.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
            view.frame=self.bounds;
            [self addSubview:view];
        }
        self.isAccessibilityElement=YES;
        self.accessibilityLabel=@"控制中心合集";
        self.accessibilityTraits=UIAccessibilityTraitHeader;
    }
    return self;
}
@end

// Read UIKit only on main. Suspend background cache construction when
// Control Center covers Settings, when recording, and under power pressure.
static void syncTileWork(BOOL leaving) {
    NSProcessInfo *power=NSProcessInfo.processInfo;
    CCVSetTilesPaused(leaving || UIApplication.sharedApplication.applicationState!=UIApplicationStateActive ||
        UIScreen.mainScreen.isCaptured || power.lowPowerModeEnabled ||
        power.thermalState>=NSProcessInfoThermalStateSerious);
}
static void observeTileWork(void) {
    static dispatch_once_t once;
    dispatch_once(&once,^{
        for (NSString *name in @[UIApplicationWillResignActiveNotification,UIApplicationDidEnterBackgroundNotification,
            UIApplicationDidBecomeActiveNotification,UIScreenCapturedDidChangeNotification,
            NSProcessInfoPowerStateDidChangeNotification,NSProcessInfoThermalStateDidChangeNotification]) {
            [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:NSOperationQueue.mainQueue
                usingBlock:^(NSNotification *note) {
                    syncTileWork([note.name isEqual:UIApplicationWillResignActiveNotification] ||
                                 [note.name isEqual:UIApplicationDidEnterBackgroundNotification]);
                }];
        }
        syncTileWork(NO);
    });
}
static NSDictionary *CCFXSlider110(NSString *key,NSString *title,CCFXRange110 r) {
    BOOL position=r.base==0;
    return @{@"kind":@"musicRange",@"key":key,@"title":title,@"default":@(r.base),
        @"min":@(r.low),@"max":@(r.high),@"step":@(r.step),@"decimals":@0,
        @"unit":position?@" pt":@"%",@"axis110":@(position)};
}

@implementation ControllCenterPlusRootController
- (void)configureLanguage84 {
    BOOL zh=CCChinese84();
    __weak typeof(self) weakSelf=self;
    NSMutableArray *actions=[NSMutableArray array];
    for (NSString *name in @[@"Tiếng Việt",@"Tiếng Trung · 简体中文"]) {
        BOOL chinese=actions.count==1;
        UIAction *item=[UIAction actionWithTitle:name image:nil identifier:nil handler:^(UIAction *sender){
            typeof(self) page=weakSelf;
            if (!page || CCChinese84()==chinese) return;
            if (!CCMutate(^(NSMutableDictionary *values){values[CCLanguage84]=@(chinese);})) {
                [page alert:CCText84(@"Không thể lưu") message:CCText84(@"Vui lòng thử lại.")];
                return;
            }
            [page reload];
            [page configureLanguage84];
        }];
        item.state=chinese==zh?UIMenuElementStateOn:UIMenuElementStateOff;
        [actions addObject:item];
    }
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc]
        initWithTitle:zh?@"语言":@"Ngôn Ngữ" menu:[UIMenu menuWithTitle:@"" children:actions]];
}
- (void)viewDidLoad {
    [super viewDidLoad];
    if (!_page) _page=@"Root";
    self.settings=CCRead();
    observeTileWork();
    if ([_page isEqual:@"ModuleGIF"]) {
        __weak typeof(self) weak=self;
        CCGIFAddImport(self,^(NSArray *tokens){[weak reload];});
    }
    if ([_page isEqual:@"Root"]) self.title=@"控制中心合集";
    self.navigationItem.largeTitleDisplayMode=UINavigationItemLargeTitleDisplayModeNever;
    if ([_page isEqual:@"Video"] || [_page isEqual:@"Connectivity"]) {
        if ([_page isEqual:@"Video"]) self.navigationItem.backButtonTitle=CCText84(@"Quay lại");
        else self.navigationItem.backButtonDisplayMode=UINavigationItemBackButtonDisplayModeMinimal;
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(tileWorkChanged:)
            name:CCVTileActivity object:nil];
        [self tileWorkChanged:nil];
    }
    else self.navigationItem.backButtonDisplayMode=UINavigationItemBackButtonDisplayModeMinimal;
    self.view.backgroundColor=UIColor.systemGroupedBackgroundColor;
    self.list=[[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleInsetGrouped];
    self.list.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    self.list.dataSource=self; self.list.delegate=self;
    self.list.estimatedRowHeight=61;
    self.list.rowHeight=UITableViewAutomaticDimension;
    self.list.sectionHeaderTopPadding=0;
    self.list.keyboardDismissMode=UIScrollViewKeyboardDismissModeOnDrag;
    self.list.delaysContentTouches=NO;
    [self.view addSubview:self.list];
    if ([_page isEqual:@"Root"]) {
        [self configureLanguage84];
        CGFloat width=self.list.bounds.size.width;
        UIView *footer=[[UIView alloc] initWithFrame:CGRectMake(0,0,width,116)];
        footer.autoresizingMask=UIViewAutoresizingFlexibleWidth;
        UIImage *author=[UIImage imageNamed:@"AuthorCard" inBundle:ControllCenterPlusResources()
            compatibleWithTraitCollection:nil];
        if (author) {
            UIImageView *card=[[UIImageView alloc] initWithImage:author];
            card.contentMode=UIViewContentModeScaleAspectFit;
            card.frame=CGRectMake(0,4,width,68);
            card.autoresizingMask=UIViewAutoresizingFlexibleWidth;
            [footer addSubview:card];
        }
        UILabel *credit=[[UILabel alloc] initWithFrame:CGRectMake(8,80,width-16,25)];
        credit.autoresizingMask=UIViewAutoresizingFlexibleWidth;
        credit.textAlignment=NSTextAlignmentCenter;
        credit.font=[UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
        credit.adjustsFontSizeToFitWidth=YES;
        credit.textColor=UIColor.secondaryLabelColor;
        credit.text=@"©2026 saoqiang · 控制中心合集";
        [footer addSubview:credit];
        self.list.tableFooterView=footer;
        UIImage *icon=[UIImage imageNamed:@"icon" inBundle:ControllCenterPlusResources()
            compatibleWithTraitCollection:self.traitCollection];
        if (icon) {
            UIView *holder=[[UIView alloc] initWithFrame:CGRectMake(0,0,32,32)];
            UIImageView *mark=[[UIImageView alloc] initWithImage:icon];
            mark.contentMode=UIViewContentModeScaleAspectFit;
            mark.frame=holder.bounds;
            mark.isAccessibilityElement=NO;
            [holder addSubview:mark];
            self.navigationItem.titleView=holder;
        }
        self.list.tableHeaderView=[[CCPTitleHeader alloc] initWithFrame:CGRectMake(0,0,self.list.bounds.size.width,88)];
    }
    if ([_page isEqual:@"Theme"]) {
        UIBarButtonItem *refresh=[[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"arrow.clockwise"]
            style:UIBarButtonItemStylePlain target:self action:@selector(refreshTheme)];
        refresh.accessibilityLabel=CCText84(@"Làm mới chủ đề");
        self.navigationItem.rightBarButtonItem=refresh;
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(themeForeground:)
            name:UIApplicationDidBecomeActiveNotification object:nil];
    }
    if ([_page isEqual:@"MusicPlus"] || [_page isEqual:@"MusicAlbum"] || [_page isEqual:@"MusicSpectrum"]) {
        __weak typeof(self) weakSelf=self;
        _observingHealth=notify_register_dispatch(FMReportName,&_healthObserver,
            dispatch_get_main_queue(),^(__unused int token) {
                typeof(self) page=weakSelf;
                // A status message must not replace a slider under the finger.
                if (page.viewIfLoaded.window && !page.list.hasUncommittedUpdates &&
                    !CCPMusicRangeTracking110(page.list))
                    [UIView performWithoutAnimation:^{
                        if ([page.page isEqual:@"MusicSpectrum"] || [page.page isEqual:@"MusicPlus"]) {
                            if (!page.list.dragging && !page.list.tracking && !page.presentedViewController)
                                [page buildSections];
                        } else [page.list reloadData];
                    }];
            })==NOTIFY_STATUS_OK;
    }
    if ([_page isEqual:@"Stack"]) {
        __weak typeof(self) weakSelf=self;
        _observingHealth=notify_register_dispatch(CCPHealthChannel,&_healthObserver,
            dispatch_get_main_queue(),^(int token) {
                typeof(self) page=weakSelf;
                if (!page.viewIfLoaded.window || !CCPStackIsOn(page.settings)) return;
                CCPStackHealth health=CCPReadHealth();
                if (page.health==health) return;
                page.health=health;
                if (!page.list.hasUncommittedUpdates) [page.list reloadData];
            })==NOTIFY_STATUS_OK;
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(stackForeground:)
            name:UIApplicationDidBecomeActiveNotification object:nil];
    }
    if ([_page isEqual:@"Layout"] || [_page isEqual:@"ModuleGIF"] || [_page isEqual:@"Video"]) {
        _search=[[UISearchBar alloc] initWithFrame:CGRectMake(0,0,self.view.bounds.size.width,56)];
        _search.searchBarStyle=UISearchBarStyleMinimal;
        _search.delegate=self;
        _search.placeholder=CCText84(@"Tìm mô-đun");
        _search.autocorrectionType=UITextAutocorrectionTypeNo;
        _search.autocapitalizationType=UITextAutocapitalizationTypeNone;
        _search.autoresizingMask=UIViewAutoresizingFlexibleWidth;
        self.list.tableHeaderView=_search;
    }
}
- (void)dealloc {
    [_cornerTransfer cancel];
    if (_observingHealth) notify_cancel(_healthObserver);
}
- (void)tileWorkChanged:(NSNotification *)note {
    if (!CCVPreparingTiles() || ([_page isEqual:@"Connectivity"] && !CCVSplitActive112(_settings))) {
        self.navigationItem.rightBarButtonItem=nil;
        return;
    }
    UIActivityIndicatorView *indicator=[[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    indicator.accessibilityLabel=CCText84(@"Đang tạo bản video nhẹ");
    indicator.isAccessibilityElement=YES;
    [indicator startAnimating];
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithCustomView:indicator];
}
- (void)stackForeground:(NSNotification *)note {
    if (self.viewIfLoaded.window && !_list.hasUncommittedUpdates && CCPStackIsOn(_settings)) {
        CCPStackHealth value=CCPReadHealth();
        if (self.health==value) return;
        self.health=value;
        [self.list reloadData];
    }
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if ([_page isEqual:@"ModuleGIF"] || [_page isEqual:@"Video"]) {
        __weak typeof(self) weakPage=self;
        CCPFetchModules(^{
            typeof(self) page=weakPage;
            if (page.isViewLoaded && !page.list.hasUncommittedUpdates) [page reload];
        });
    }
    if ([_page isEqual:@"Stack"]) {
        self.health=CCPReadHealth();
        __weak typeof(self) weakPage=self;
        CCPFetchModules(^{
            typeof(self) page=weakPage;
            if (page.viewIfLoaded.window && !page.list.hasUncommittedUpdates) [page.list reloadData];
        });
    }
    [self reload];
    if ([_page isEqual:@"Theme"]) [self scanThemes];
    if ([_page isEqual:@"Root"] || [_page isEqual:@"Video"] || [_page isEqual:@"Connectivity"]) CCVPrepareSelectedTiles(self.settings);
}
- (void)themeForeground:(NSNotification *)notification {
    if (self.viewIfLoaded.window) [self scanThemes];
}
- (void)refreshTheme {
    self.navigationItem.rightBarButtonItem.enabled=NO;
    notify_post(CCThemeRefresh);
    [self scanThemes];
}
- (void)scanThemes {
    notify_post("com.saoqiang.controllcenter.theme-assets");
    // A large folder copied in Filza must not block the Settings UI.
    NSUInteger request=++_scanID;
    __weak typeof(self) weakSelf=self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
        NSArray *names=availableThemes();
        dispatch_async(dispatch_get_main_queue(),^{
            typeof(self) owner=weakSelf;
            if (!owner || request!=owner.scanID) return;
            owner.navigationItem.rightBarButtonItem.enabled=YES;
            owner.themes=names;
            [owner reload];
        });
    });
}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (!schema()) [self alert:CCText84(@"Không thể mở ControllCenter Plus") message:CCText84(@"Thiếu dữ liệu cài đặt. Hãy cài lại gói ControllCenter Plus.")];
}
- (void)searchBar:(UISearchBar *)bar textDidChange:(NSString *)text {
    [self buildSections];
    [self.list setContentOffset:CGPointMake(0,-self.list.adjustedContentInset.top) animated:NO];
}
- (void)searchBarSearchButtonClicked:(UISearchBar *)bar { [bar resignFirstResponder]; }
- (NSString *)summary:(NSDictionary *)row {
    NSString *key=row[@"key"];
    NSDictionary *p=self.settings;
    if ([key isEqual:@"Radius"] && [p[@"ccbRadiusEnabled"] boolValue])
        return [NSString stringWithFormat:@"%g pt",CCNumber(p[@"ccbRadiusValue"],19,0,38)];
    if ([key isEqual:@"Focus"] && [p[@"ccbFocusTitleEnabled"] boolValue])
        return [p[@"ccbFocusTitle"] description] ?: CCText84(@"Tập trung");
    if ([key isEqual:@"GlowStyles"]) {
        NSArray *names=schema()[@"GlowStyles"][0][@"rows"][0][@"values"];
        NSUInteger index=CCGSelection(p);
        if (index<names.count) return names[index];
    }
    return row[@"note"];
}
// Read each selected title once per visit, including currently collapsed
// controls. A search, scroll or toggle then uses only this snapshot.
- (void)applyGIFNames {
    if (!_pendingGIFNames || _gifBatchDepth || self.list.hasUncommittedUpdates) return;
    NSDictionary *before=_gifNames;
    self.gifNames=_pendingGIFNames;
    self.pendingGIFNames=nil;
    NSMutableArray *paths=[NSMutableArray new];
    // Include prefetched rows that may already contain the previous title.
    for (NSUInteger section=0;section<_sections.count;section++) {
        NSArray *rows=_sections[section][@"rows"];
        for (NSUInteger index=0;index<rows.count;index++) {
            NSDictionary *row=rows[index];
            if (![row[@"kind"] isEqual:@"moduleGIF"]) continue;
            NSString *token=CCGIFToken(_settings[row[@"key"]]);
            if (token && ![before[token] isEqual:_gifNames[token]])
                [paths addObject:[NSIndexPath indexPathForRow:index inSection:section]];
        }
    }
    if (paths.count) [UIView performWithoutAnimation:^{
        [self.list reloadRowsAtIndexPaths:paths withRowAnimation:UITableViewRowAnimationNone];
    }];
}
- (void)scanGIFNames {
    NSUInteger revision=++_gifNameRevision;
    self.pendingGIFNames=nil;
    NSDictionary *snapshot=_settings;
    __weak typeof(self) weak=self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
        @autoreleasepool {
            NSMutableDictionary *names=[NSMutableDictionary new];
            for (NSString *key in snapshot) {
                if (![key hasPrefix:@"ccbModuleGIF"] || ![key hasSuffix:@"Asset"]) continue;
                NSString *token=CCGIFToken(snapshot[key]);
                if (token && !names[token]) names[token]=CCGIFName(token)?:@"";
            }
            dispatch_async(dispatch_get_main_queue(),^{
                typeof(self) page=weak;
                if (!page || page.gifNameRevision!=revision || [page.gifNames isEqual:names]) return;
                page.pendingGIFNames=names;
                [page applyGIFNames];
            });
        }
    });
}
- (void)reload {
    self.settings=CCRead();
    if ([_page isEqual:@"ModuleGIF"]) [self scanGIFNames];
    [self buildSections];
}
- (void)buildSections {
    NSMutableArray *groups=[NSMutableArray new];
    NSString *filter=folded(_search.text);
    BOOL hideVideoItems=[_page isEqual:@"Video"] && ![_settings[CCVVideoMaster] boolValue];
    NSArray *source=schema()[_page];
    if ([_page isEqual:@"ModuleGIF"]) source=CCPGIFModules(source,_settings);
    else if ([_page isEqual:@"Video"]) source=CCPVideoModules112(source,_settings);
    else if ([_page isEqual:@"Connectivity"] && [source.lastObject[@"rows"][0][@"key"] isEqual:CCVSplitGate112]) {
        NSMutableArray *ordered=[source mutableCopy];
        [ordered removeLastObject];
        [ordered insertObject:source.lastObject atIndex:1];
        source=ordered;
    }
    for (NSDictionary *group in source) {
        if (hideVideoItems && ![group[@"rows"][0][@"key"] isEqual:CCVVideoMaster]) continue;
        if (group[@"split"] && [group[@"split"] boolValue]!=[_settings[CCPSplitEnabled] boolValue]) continue;
        NSMutableArray *visible=[NSMutableArray new];
        // Reuse the original compact control and its preference, including
        // previously saved values. Only the title changes on the size page.
        if ([_page isEqual:@"MusicCoverSize"] && !groups.count) {
            for (NSDictionary *section in schema()[@"MusicPositions"]) {
                for (NSDictionary *item in section[@"rows"]) {
                    if (![item[@"key"] isEqual:@"ccbMusicArtworkScale"]) continue;
                    NSMutableDictionary *compact=[item mutableCopy];
                    compact[@"title"]=CCText84(@"Khi thu gọn");
                    [visible addObject:compact];
                }
            }
        }
        if ([_page isEqual:@"Theme"] && ![group[@"rows"] count]) {
            [visible addObject:@{@"kind":@"theme",@"key":@"",@"title":CCText84(@"Hệ thống")}];
            NSString *selected=CCSafeName(_settings[CCTheme]);
            if (selected && ![self.themes containsObject:selected]) {
                NSString *note=self.themes?CCText84(@"Tạm dùng giao diện hệ thống. Chủ đề sẽ trở lại khi có đủ tệp."):CCText84(@"Đang kiểm tra thư mục…");
                [visible addObject:@{@"kind":@"theme",@"key":selected,@"title":selected,@"note":note}];
            }
            for (NSString *name in self.themes) {
                [visible addObject:@{@"kind":@"theme",@"key":name,@"title":name}];
            }
        }
        NSArray *renderRows=group[@"rows"];
        if ([_page isEqual:@"Video"] && renderRows.count==2) {
            NSMutableDictionary *toggle=[renderRows[0] mutableCopy];
            toggle[@"children"]=@[renderRows[1]];
            renderRows=@[toggle];
        }
        for (NSDictionary *row in renderRows) {
            if ([_page isEqual:@"MusicSpectrum"] &&
                [_settings[@"ccbMusicSpectrumEffect"] integerValue]>0 &&
                [(_settings[@"ccbMusicSpectrumPreset"] ?: @YES) boolValue] &&
                [row[@"key"] hasPrefix:@"ccbMusicSpectrum"] &&
                ![row[@"key"] isEqual:@"ccbMusicSpectrumEffect"] &&
                ![row[@"key"] isEqual:@"ccbMusicSpectrumPreset"] &&
                ![row[@"key"] isEqual:@"ccbMusicSpectrumEnabled"]) continue;
            BOOL matches=YES;
            for (NSDictionary *condition in row[@"conditions"]) {
                id value=_settings[condition[@"key"]] ?: condition[@"default"];
                if ([value integerValue]!=[condition[@"equals"] integerValue]) { matches=NO; break; }
            }
            if (!matches) continue;
            if (row[@"requires"] && ![(_settings[row[@"requires"]] ?: row[@"requiresDefault"]) boolValue]) continue;
            if ([row[@"orbit94"] boolValue] && !MBUsesOrbit(MBStyle(CCNumber(_settings[@"ccbMusicRhythmBarStyle"],0,0,MBStoredMax+1)))) continue;
            if ([row[@"kind"] isEqual:@"albumMask"] && CCPMArtToken(_settings[CCPMCover94])) continue;
            if (row[@"when"] && [_settings[row[@"when"]] integerValue]!=1) continue;
            if (filter.length && ![row[@"key"] isEqual:CCVVideoMaster] && ((!row[@"offer114"] && ![row[@"kind"] isEqual:@"toggle"]) ||
                ![folded(row[@"title"]) containsString:filter])) continue;
            if ([row[@"kind"] isEqual:@"glowChoices"]) {
                NSArray *names=row[@"values"];
                for (NSUInteger i=0;i<MIN(names.count,(NSUInteger)CCGStyleCount);i++)
                    [visible addObject:@{@"kind":@"glowStyle",@"key":CCGStyle,
                        @"title":names[i],@"index":@(i)}];
                continue;
            }
            if ([row[@"key"] isEqual:@"ccbSliderLandscapeMode"] &&
                ![_settings[CCPSquareEnabled] boolValue] && ![_settings[@"ccbSliderLandscapeEnabled"] boolValue]) continue;
            [visible addObject:row];
            // Insert after the corresponding picker, independent of color mode.
            if ([row[@"key"] isEqual:@"ccbMusicSpectrumEffect"]) {
                unsigned style=(unsigned)CCNumber(_settings[row[@"key"]],0,0,5);
                if (style) {
                    [visible addObject:@{@"kind":@"choice",@"key":@"fxMode110",
                        @"title":CCText84(@"Trạng thái trình phát"),
                        @"values":@[CCText84(@"Thu gọn"),CCText84(@"Mở rộng")],
                        @"default":@(_fxExpanded110)}];
                    NSArray *titles=@[CCText84(@"Chiều rộng phổ"),CCText84(@"Chiều cao phổ"),
                        CCText84(@"Vị trí ngang"),CCText84(@"Vị trí dọc"),
                        CCText84(@"Biên độ đập"),CCText84(@"Tốc độ đập")];
                    for (unsigned i=0;i<FXCount110;++i)
                        [visible addObject:CCFXSlider110(CCFXKey110(style,_fxExpanded110,i),titles[i],CCFXRanges110[i])];
                    [visible addObject:@{@"kind":@"action",@"key":@"resetFX110",
                        @"title":CCText84(@"Đặt lại phổ đang chỉnh"),
                        @"note":_fxExpanded110?CCText84(@"Chỉ áp dụng khi mở rộng"):CCText84(@"Chỉ áp dụng khi thu gọn")}];
                }
            } else if ([row[@"key"] isEqual:@"ccbMusicRhythmBarStyle"]) {
                unsigned style=MBStored(MBStyle(CCNumber(_settings[row[@"key"]],0,0,MBStoredMax+1)));
                [visible addObject:CCFXSlider110(CCZoomKey110(style,NO),
                    style?CCText84(@"Cỡ thanh nhạc · Thu gọn"):CCText84(@"Cỡ hạt · Thu gọn"),CCZoomRange110)];
                [visible addObject:CCFXSlider110(CCZoomKey110(style,YES),
                    style?CCText84(@"Cỡ thanh nhạc · Mở rộng"):CCText84(@"Cỡ hạt · Mở rộng"),CCZoomRange110)];
            }
            if (row[@"children"] && [_settings[row[@"key"]] boolValue])
                [visible addObjectsFromArray:row[@"children"]];
        }
        if (!visible.count) continue;
        NSMutableDictionary *g=[group mutableCopy]; g[@"rows"]=visible;
        // Always visible on the MusicPlus landing page, even if the
        // spectrum page has no enabled switches or the mixer never replied.
        if ([_page isEqual:@"MusicPlus"] && groups.count==0) {
            NSString *status=[_settings[CCMaster] boolValue] ? CCPMStatusText() :
                CCText84(@"Hãy bật Trung Tâm Điều Khiển để dùng MusicPlus.");
            g[@"footer"]=[CCText84(@"Tín hiệu gần nhất · ") stringByAppendingString:status];
        }
        if ([_page isEqual:@"MusicSpectrum"] && groups.count==0) {
            if (![_settings[CCMaster] boolValue])
                g[@"footer"]=CCText84(@"Bật Trung Tâm Điều Khiển ở trang chính để áp dụng vào ô Music Plus.");
            else if (UIAccessibilityIsReduceMotionEnabled())
                g[@"footer"]=CCText84(@"Giảm chuyển động đang bật. Cột phổ và hạt tạm dừng.");
            else if ([_settings[@"ccbMusicSpectrumEnabled"] boolValue])
                g[@"footer"]=[CCText84(@"Tín hiệu gần nhất · ") stringByAppendingString:CCPMStatusText()];
        }
        if ([_page isEqual:@"Theme"] && ![group[@"rows"] count] && !self.themes.count)
            g[@"footer"]=self.themes?CCText84(@"Trong ControllCenter Plus, tạo một thư mục cho mỗi chủ đề. Đặt ảnh PNG vào thư mục con diy hoặc thêm gói .ca chứa main.caml."):CCText84(@"Đang tìm chủ đề…");
        if ([_page isEqual:@"Connectivity"] && [_settings[CCPSplitEnabled] boolValue] &&
            [visible.firstObject[@"key"] isEqual:@"ccbConnectivityHideMaskEnabled"])
            g[@"footer"]=CCText84(@"Các ô dùng chung cài đặt Bo góc. Muốn thấy màu khi bật, hãy giữ vòng tròn.");
        if ([visible.firstObject[@"key"] isEqual:@"ccbSliderLandscapeEnabled"] && [_settings[CCPSquareEnabled] boolValue])
            g[@"footer"]=CCText84(@"Tắt 1x1 để dùng lại bố cục đã chọn ở trên. Thanh nằm trong nhóm 2×3 vẫn dùng trọn một hàng.");
        [groups addObject:g];
    }
    if ([_page isEqual:@"Glow"] && ![_settings[CCMaster] boolValue] && groups.count) {
        NSMutableDictionary *first=[groups[0] mutableCopy];
        first[@"footer"]=CCText84(@"Bật Trung Tâm Điều Khiển ở trang chính để áp dụng viền sáng.");
        groups[0]=first;
    }
    self.sections=groups;
    BOOL onlyMaster=groups.count==1 && [groups.firstObject[@"rows"][0][@"key"] isEqual:CCVVideoMaster];
    if ((!groups.count || onlyMaster) && filter.length) {
        UILabel *l=ControllCenterPlusLabel(16,UIFontWeightMedium,UIColor.secondaryLabelColor);
        l.textAlignment=NSTextAlignmentCenter;
        l.numberOfLines=0;
        l.text=hideVideoItems?CCText84(@"Bật công tắc tổng để tìm mô-đun video."):CCText84(@"Không tìm thấy mô-đun phù hợp.");
        self.list.backgroundView=l;
    } else self.list.backgroundView=nil;
    [self.list reloadData];
}
// Keep the active switch or segmented control alive while its dependent rows move.
- (void)updateChildren:(NSDictionary *)parent {
    NSArray *children=parent[@"children"];
    if (!children.count) return;
    if (UIAccessibilityIsReduceMotionEnabled() || self.list.hasUncommittedUpdates) {
        [self buildSections];
        return;
    }
    NSString *key=parent[@"key"];
    BOOL expand=[self.settings[key] boolValue];
    for (NSUInteger i=0;i<self.sections.count;i++) {
        NSDictionary *group=self.sections[i];
        NSArray *rows=group[@"rows"];
        NSUInteger index=[rows indexOfObjectPassingTest:^BOOL(NSDictionary *item,NSUInteger idx,BOOL *stop){
            return [item[@"key"] isEqual:key];
        }];
        if (index==NSNotFound) continue;
        NSRange range=NSMakeRange(index+1,children.count);
        BOOL open=NSMaxRange(range)<=rows.count && [[rows subarrayWithRange:range] isEqualToArray:children];
        if (open==expand) return;
        NSMutableArray *paths=[NSMutableArray new];
        for (NSUInteger j=range.location;j<NSMaxRange(range);j++)
            [paths addObject:[NSIndexPath indexPathForRow:j inSection:i]];
        NSMutableArray *updated=[rows mutableCopy];
        if (expand) [updated insertObjects:children atIndexes:[NSIndexSet indexSetWithIndexesInRange:range]];
        else [updated removeObjectsInRange:range];
        NSMutableDictionary *section=[group mutableCopy];
        section[@"rows"]=updated;
        NSMutableArray *groups=[self.sections mutableCopy];
        groups[i]=section;
        BOOL gifPage=[_page isEqual:@"ModuleGIF"];
        if (gifPage) _gifBatchDepth++;
        [self.list performBatchUpdates:^{
            self.sections=groups;
            if (expand) [self.list insertRowsAtIndexPaths:paths withRowAnimation:UITableViewRowAnimationFade];
            else [self.list deleteRowsAtIndexPaths:paths withRowAnimation:UITableViewRowAnimationFade];
        } completion:^(BOOL finished) {
            if (gifPage) {
                self.gifBatchDepth--;
                [self applyGIFNames];
            }
            if (![key isEqual:CCPStackToggle] || !finished || self.list.hasUncommittedUpdates ||
                i>=self.sections.count) return;
            UITableViewHeaderFooterView *footer=[self.list footerViewForSection:i];
            if (!footer) return;
            NSString *title=[self tableView:self.list titleForFooterInSection:i];
            UIListContentConfiguration *content=[UIListContentConfiguration groupedFooterConfiguration];
            content.text=title;
            content.textProperties.numberOfLines=0;
            footer.contentConfiguration=content;
            [UIView performWithoutAnimation:^{ [self.list beginUpdates]; [self.list endUpdates]; }];
        }];
        return;
    }
    [self buildSections];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)table { return _sections.count; }
- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)i { return [_sections[i][@"rows"] count]; }
- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)i {
    NSString *title=_sections[i][@"title"];
    return title.length?title:nil;
}
- (void)tableView:(UITableView *)t willDisplayHeaderView:(UIView *)view forSection:(NSInteger)i {
    if (![view isKindOfClass:UITableViewHeaderFooterView.class]) return;
    UITableViewHeaderFooterView *header=(UITableViewHeaderFooterView *)view;
    UIListContentConfiguration *c=[UIListContentConfiguration groupedHeaderConfiguration];
    c.text=_sections[i][@"title"];
    c.textProperties.transform=UIListContentTextTransformNone;
    c.textProperties.numberOfLines=0;
    c.textProperties.font=[UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    c.textProperties.color=CCColor(@"2B6FD6",nil);
    header.contentConfiguration=c;
}
- (CGFloat)tableView:(UITableView *)t heightForHeaderInSection:(NSInteger)i {
    if (![_sections[i][@"title"] length]) return i?16:10;
    UIFont *font=[UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    CGFloat width=MAX(1,t.bounds.size.width-t.safeAreaInsets.left-t.safeAreaInsets.right-80);
    CGRect text=[_sections[i][@"title"] boundingRectWithSize:CGSizeMake(width,CGFLOAT_MAX)
        options:NSStringDrawingUsesLineFragmentOrigin attributes:@{NSFontAttributeName:font} context:nil];
    return ceil(MAX(text.size.height,font.lineHeight))+24;
}
- (NSString *)tableView:(UITableView *)t titleForFooterInSection:(NSInteger)i {
    NSString *s=_sections[i][@"footer"];
    if ([_page isEqual:@"ModuleGIF"] && !i && ![_settings[CCMaster] boolValue])
        return CCText84(@"Bật Trung Tâm Điều Khiển ở trang chính để áp dụng GIF.");
    if ([_page isEqual:@"MusicAlbum"] && i==2) return CCPMAlbumFooter(_settings);
    if ([_page isEqual:@"MusicAlbum"] && i==0 && ![_settings[CCMaster] boolValue]) return CCText84(@"Bật Trung Tâm Điều Khiển ở trang chính để dùng hiệu ứng.");
    if ([_page isEqual:@"MusicMisc"] && i==0 && ![_settings[CCMaster] boolValue])
        return [CCText84(@"Bật công tắc tổng của ControllCenter Plus để áp dụng. ") stringByAppendingString:s ?: @""];
    if ([_page isEqual:@"Video"] && i==0 && ![_settings[CCMaster] boolValue])
        return CCText84(@"Để hiển thị ảnh và video nền, hãy bật Trung Tâm Điều Khiển ở trang chính và Công Tắc Tổng tại đây.");
    if ([_page isEqual:@"Stack"]) {
        if (![_settings[CCMaster] boolValue]) return CCText84(@"Bật công tắc tổng Trung Tâm Điều Khiển ở trang chính để dùng nhóm 2x3.");
        if ([_settings[CCPStackToggle] boolValue]) {
            switch (_health) {
                case CCPRowOneLarge: case CCPRowTwoLarge: case CCPRowThreeLarge: {
                    int row=(int)_health-CCPRowOneLarge;
                    return [NSString stringWithFormat:CCText84(@"Hàng %d cần nhiều chỗ hơn một hàng 2×1. Chọn nút khác thay cho %@ để ghép nhóm."),row+1,CCPDisplayModule(CCPStackRead(_settings)[row])];
                }
                case CCPPanelMissing:
                    return CCText84(@"Chưa ghép được ba ô. Các nút vẫn giữ bố cục gốc. Hãy kiểm tra tweak khác đang chỉnh lưới.");
                case CCPGridOnly:
                    return CCText84(@"Đã xếp ba ô gốc theo chiều dọc. iOS đang giữ khoảng cách giữa các ô.");
                case CCPAllMissing:
                    return CCText84(@"Chưa tìm thấy các mô-đun đã chọn trên thiết bị. Hãy kiểm tra trong Cài đặt → Trung tâm điều khiển.");
                case CCPRowOneMissing: case CCPRowTwoMissing: case CCPRowThreeMissing: {
                    int row=(int)_health-CCPRowOneMissing;
                    return [NSString stringWithFormat:CCText84(@"Hàng %d chưa có %@. Thêm nút này trong Cài đặt → Trung tâm điều khiển hoặc chọn nút khác. Các ô còn lại được giữ nguyên."),row+1,CCPDisplayModule(CCPStackRead(_settings)[row])];
                }
                case CCPUnknown: return CCText84(@"Mở Trung tâm điều khiển để xem ba nút gốc trong cùng một nhóm. Tắt 2x3 để trở về bố cục cũ.");
                case CCPPanelReady: return CCText84(@"Đã ghép ba nút gốc. Đổi chủ đề trong Trung Tâm Điều Khiển Không Cần Mount để thay giao diện cả nhóm.");
            }
        }
    }
    return s.length?s:nil;
}
- (CGFloat)tableView:(UITableView *)t heightForFooterInSection:(NSInteger)i {
    if ([_page isEqual:@"MusicAlbum"] && i==2) return CCPMAlbumFooter(_settings).length?UITableViewAutomaticDimension:CGFLOAT_MIN;
    if ([_page isEqual:@"MusicAlbum"] && !i && ![_settings[CCMaster] boolValue]) return UITableViewAutomaticDimension;
    return [_sections[i][@"footer"] length]?UITableViewAutomaticDimension:CGFLOAT_MIN;
}
- (NSDictionary *)row:(NSIndexPath *)ip { return _sections[ip.section][@"rows"][ip.row]; }
- (BOOL)save:(NSString *)key value:(id)value {
    NSString *systemID=nil,*systemKey=nil;
    if ([_page isEqual:@"ModuleGIF"] || [_page isEqual:@"Video"]) for (NSDictionary *group in _sections) {
        NSDictionary *row=[group[@"rows"] firstObject];
        if ([row[@"key"] isEqual:key] && (CCPValidSystemID(row[@"systemID"]) || [row[@"systemID"] isEqual:@"CCVPN"])) {
            systemID=row[@"systemID"];
            int slot=[row[@"systemSlot"] intValue];
            systemKey=[_page isEqual:@"Video"]?CCVSystemKey112(slot):CCGIFKey(slot,@"System");break;
        }
    }
    BOOL ok=CCMutate(^(NSMutableDictionary *p){
        if (systemKey) {
            if (p[systemKey] && ![p[systemKey] isEqual:systemID]) return;
            p[systemKey]=systemID;
        }
        if (value) p[key]=value;
        else [p removeObjectForKey:key];
    });
    self.settings=CCRead();
    if (!ok || (systemKey && ![self.settings[systemKey] isEqual:systemID]) || (value?![self.settings[key] isEqual:value]:self.settings[key]!=nil)) {
        [self alert:CCText84(@"Không thể lưu") message:CCText84(@"Kiểm tra quyền ghi cài đặt của ControllCenter Plus rồi thử lại.")];
        [self buildSections];
        return NO;
    }
    if ([key hasPrefix:@"ccbVideo"] || [key isEqual:CCMaster] || [key isEqual:CCPSplitEnabled] ||
        [key hasPrefix:@"ccbConnectivitySize"]) CCVPrepareSelectedTiles(self.settings);
    return YES;
}
- (void)refreshEditor:(BOOL)resize {
    CCPConnectionEditor *editor=self.connectionEditor;
    if (!editor.window) return;
    [editor configure:self.settings];
    if (resize) {
        if (UIAccessibilityIsReduceMotionEnabled())
            [UIView performWithoutAnimation:^{ [self.list beginUpdates]; [self.list endUpdates]; }];
        else { [self.list beginUpdates]; [self.list endUpdates]; }
    }
    [UIView animateWithDuration:UIAccessibilityIsReduceMotionEnabled()?0:.27 delay:0
        options:UIViewAnimationOptionBeginFromCurrentState|UIViewAnimationOptionAllowUserInteraction
        animations:^{[editor.contentView layoutIfNeeded];} completion:nil];
}
- (void)resetConnections {
    UIAlertController *a=[UIAlertController alertControllerWithTitle:CCText84(@"Đặt lại các ô kết nối?")
      message:CCText84(@"Khôi phục thứ tự ban đầu và cỡ 2 × 1 cho cả sáu ô. Giữ nguyên màu sắc và bố cục nhóm.")
      preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:cancel()];
    [a addAction:action(CCText84(@"Đặt lại"),^{
        BOOL ok=CCMutate(^(NSMutableDictionary *p){
            [p removeObjectForKey:CCPSplitOrder];
            for(int i=0;i<CCPCount;i++) [p removeObjectForKey:CCPSizeKey(i)];
        });
        if (ok) { [self reload];CCVPrepareSelectedTiles(self.settings); }
        else [self alert:CCText84(@"Không thể lưu") message:CCText84(@"Không đặt lại được bố cục Kết nối.")];
    })];
    [self presentViewController:a animated:YES completion:nil];
}
- (UISwipeActionsConfiguration *)tableView:(UITableView *)table trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)ip {
    NSDictionary *row=[self row:ip];
    NSString *key=row[@"key"];
    if (!row[@"part112"] || !CCVID(_settings[key])) return nil;
    __weak typeof(self) weak=self;
    UIContextualAction *clear=[UIContextualAction contextualActionWithStyle:UIContextualActionStyleNormal
        title:CCText84(@"Bỏ nền") handler:^(UIContextualAction *action,UIView *view,void (^done)(BOOL)) {
            typeof(self) page=weak;
            BOOL ok=[page save:key value:nil];
            done(ok);
            if (ok) [page.list reloadData];
        }];
    clear.backgroundColor=UIColor.systemOrangeColor;
    UISwipeActionsConfiguration *actions=[UISwipeActionsConfiguration configurationWithActions:@[clear]];
    actions.performsFirstActionWithFullSwipe=NO;
    return actions;
}
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    NSMutableDictionary *r=[[self row:ip] mutableCopy];
    NSString *kind=r[@"kind"],*k=r[@"key"];
    __weak typeof(self) w=self;
    id value=_settings[k] ?: r[@"default"];
    if ([k isEqual:@"ccbFocusTitle"] && !_settings[k]) value=CCText84(r[@"default"]);
    UIView *accessory=nil;
    if ([kind isEqual:@"musicBarStyle"]) {
        NSUInteger index=MBStyle(CCNumber(value,0,0,MBStoredMax+1));
        NSArray *names=r[@"values"];
        if(index<names.count)r[@"note"]=names[index];
        return ControllCenterPlusRow(r,nil);
    }
    if ([kind isEqual:@"cornerGIF"]) {
        BOOL has=CCPMArtToken(value)!=nil;
        UITableViewCell *cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
        if (!has) {
            UIListContentConfiguration *config=[UIListContentConfiguration cellConfiguration];
            config.text=r[@"title"];
            config.image=CCPIconForRow(r);
            config.imageProperties.maximumSize=CGSizeMake(30,30);
            config.imageProperties.reservedLayoutSize=CGSizeMake(30,30);
            config.textProperties.color=UIColor.systemBlueColor;
            cell.contentConfiguration=config;
        }
        if (has) {
            CCPMAddCornerIcon(cell,value);
            UIButton *remove=[UIButton buttonWithType:UIButtonTypeSystem];
            remove.frame=CGRectMake(0,0,44,44);
            remove.accessibilityLabel=CCText84(@"Xóa GIF");
            remove.tintColor=UIColor.systemRedColor;
            [remove setImage:[UIImage systemImageNamed:@"trash"] forState:UIControlStateNormal];
            [remove addTarget:self action:@selector(removeCornerGIF) forControlEvents:UIControlEventTouchUpInside];
            cell.accessoryView=remove;
        } else cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }
    if ([kind isEqual:@"cover94"]) r[@"note"]=CCPMArtToken(value)?CCText84(@"Đã thay bìa · Chạm để đổi hoặc xoá"):CCText84(@"Chọn từ Ảnh");
    if ([kind isEqual:@"albumMask"]) r[@"note"]=CCPMArtToken(value)?CCText84(@"Đã chọn • Chạm để đổi hoặc xoá"):CCText84(@"Chọn từ Ảnh");
    if ([kind isEqual:@"musicRange"]) return CCPMusicRangeCell(r,[value doubleValue],^(double n){ [w save:k value:@(n)]; });
    if ([kind isEqual:@"stepper"])
        return CCGThicknessRow(r,CCGThickness(_settings),^(int level){ [w save:k value:@(level)]; });
    if ([kind isEqual:@"glowStyle"]) {
        UITableViewCell *cell=ControllCenterPlusRow(r,nil);
        BOOL chosen=[r[@"index"] intValue]==CCGSelection(_settings);
        cell.accessoryType=chosen?UITableViewCellAccessoryCheckmark:UITableViewCellAccessoryNone;
        if (chosen) cell.accessibilityTraits|=UIAccessibilityTraitSelected;
        return cell;
    }
    if ([k isEqual:@"GlowStyles"]) r[@"note"]=[self summary:r];
    if ([k isEqual:@"GlowStyles"] && t.bounds.size.width>=390 &&
        !UIContentSizeCategoryIsAccessibilityCategory(t.traitCollection.preferredContentSizeCategory)) {
        UITableViewCell *cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
        UIListContentConfiguration *cfg=[UIListContentConfiguration subtitleCellConfiguration];
        cfg.text=r[@"title"];cfg.secondaryText=r[@"note"];
        cfg.textProperties.font=[UIFont systemFontOfSize:16.5];
        cfg.secondaryTextProperties.font=[UIFont systemFontOfSize:14];
        cfg.secondaryTextProperties.color=UIColor.secondaryLabelColor;
        cfg.image=CCPIconForRow(r);
        cfg.imageProperties.maximumSize=CGSizeMake(30,30);
        cfg.imageProperties.reservedLayoutSize=CGSizeMake(30,30);
        cfg.directionalLayoutMargins=NSDirectionalEdgeInsetsMake(10,16,10,10);
        cell.contentConfiguration=cfg;
        cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }
    if ([kind isEqual:@"stackSlot"]) {
        for (int slot=0;slot<CCPStackRows;slot++) {
            if (![k isEqual:CCPStackKey(slot)]) continue;
            r[@"note"]=CCPDisplayModule(CCPStackRead(_settings)[slot]);
            return ControllCenterPlusRow(r,nil);
        }
    }
    if ([kind isEqual:@"grid"]) {
        CCPConnectionEditor *editor=[[CCPConnectionEditor alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
        self.connectionEditor=editor;
        editor.saveOrder=^(NSString *order){
            if ([w save:CCPSplitOrder value:order]) [w refreshEditor:NO];
        };
        editor.resetLayout=^{ [w resetConnections]; };
        editor.showAll114=^{
            BOOL ok=CCMutate(^(NSMutableDictionary *p){
                if (!CCPGridEmpty114(CCPGridForOptions(p))) return;
                for (int i=0;i<CCPCount;i++) p[CCPSizeKey(i)]=@0;
            });
            [w reload];
            if (ok) CCVPrepareSelectedTiles(w.settings);
            else [w alert:CCText84(@"Không thể lưu") message:CCText84(@"Không đặt lại được bố cục Kết nối.")];
        };
        [editor configure:_settings];return editor;
    }
    if ([kind isEqual:@"size"]) {
        for(int i=0;i<CCPCount;i++) if ([CCPSizeKey(i) isEqual:k])
            return CCPSizeCell(i,lround(CCNumber(value,1,-1,1)),^(NSInteger mode){
                CCPGrid before=CCPGridForOptions(w.settings);
                NSMutableDictionary *next=[w.settings mutableCopy];
                next[k]=@(mode);
                if (mode<0 && !CCPGridEmpty114(before) && CCPGridEmpty114(CCPGridForOptions(next))) {
                    UIAlertController *a=[UIAlertController alertControllerWithTitle:CCText84(@"Ẩn nút cuối cùng?")
                        message:CCText84(@"iOS vẫn dành một hàng trống cho nhóm Kết nối. Bạn có thể hiện lại các nút trong khung xem trước.")
                        preferredStyle:UIAlertControllerStyleAlert];
                    [a addAction:[UIAlertAction actionWithTitle:CCText84(@"Giữ nút") style:UIAlertActionStyleCancel
                        handler:^(UIAlertAction *action){[w buildSections];}]];
                    [a addAction:action(CCText84(@"Để hàng trống"),^{
                        if ([w save:k value:@(mode)]) [w buildSections];
                    })];
                    [w presentViewController:a animated:YES completion:nil];
                    return;
                }
                if ([w save:k value:@(mode)]) [w refreshEditor:before.rows!=CCPGridForOptions(w.settings).rows];
            });
    }
    if (r[@"part112"]) {
        UITableViewCell *cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
        UIListContentConfiguration *c=[UIListContentConfiguration subtitleCellConfiguration];
        int part=[r[@"part112"] intValue];
        BOOL selected=CCVID(value)!=nil;
        c.text=CCPFullName(part);
        c.image=CCPIconForRow(r) ?: CCPConnectionGlyph(part);
        c.imageProperties.maximumSize=CGSizeMake(30,30);
        c.imageProperties.reservedLayoutSize=CGSizeMake(30,30);
        c.imageProperties.tintColor=selected?t.tintColor:UIColor.secondaryLabelColor;
        c.secondaryText=selected?CCText84(@"Đã chọn nền"):CCText84(@"Chọn video");
        c.secondaryTextProperties.color=selected?t.tintColor:UIColor.secondaryLabelColor;
        c.directionalLayoutMargins=NSDirectionalEdgeInsetsMake(10,16,10,16);
        cell.contentConfiguration=c;
        cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }
    if (([kind isEqual:@"video"] || [kind isEqual:@"musicBackground"]) && [value isKindOfClass:NSString.class] && [value length])
        r[@"note"]=CCText84(@"Đã chọn nền");
    if ([kind isEqual:@"moduleGIF"]) {
        int slot=[r[@"slot"] intValue];
        int mode=[r[@"mode"] intValue];
        BOOL fallback=mode%3 && CCGIFToken(_settings[CCGIFVariant(slot,mode-mode%3,@"Asset")]);
        NSString *token=CCGIFToken(value);
        NSString *title=token?(_gifNames[token]?:@"GIF"):nil;
        r[@"note"]=title.length?title:(fallback?CCText84(@"Dùng GIF mặc định"):CCText84(@"Chọn GIF"));
    }
    if ([kind isEqual:@"page"]) r[@"note"]=[self summary:r];
    if ([kind isEqual:@"toggle"]) {
        accessory=ControllCenterPlusSwitch(r[@"title"],[value boolValue],^(BOOL on){
            if (![w save:k value:@(on)]) return;
            if (r[@"systemID"] || [k isEqual:CCPMCornerEnabled] || [w.page isEqual:@"MusicInfo"] || [w.page isEqual:@"MusicSpectrum"] || [w.page isEqual:@"MusicAlbum"] || [k isEqual:CCVVideoMaster]) {
                [w buildSections];
            } else if ([k isEqual:CCPStackToggle]) {
                w.health=CCPUnknown;
                [w updateChildren:r];
            } else if (([k isEqual:CCPSplitEnabled] || [k isEqual:CCPSquareEnabled]) && !UIAccessibilityIsReduceMotionEnabled()) {
                [UIView transitionWithView:w.list duration:.23 options:UIViewAnimationOptionTransitionCrossDissolve|
                    UIViewAnimationOptionAllowAnimatedContent animations:^{[w buildSections];[w.list layoutIfNeeded];}
                    completion:nil];
            } else if ([k isEqual:CCPSplitEnabled] || [k isEqual:CCPSquareEnabled]) [w buildSections];
            else [w updateChildren:r];
        });
    } else if ([kind isEqual:@"choice"]) {
        BOOL layout=[k isEqual:@"ccbSliderLandscapeEnabled"];
        UITableViewCell *choice=ControllCenterPlusChoice(r,CCNumber(value,[r[@"default"] doubleValue],0,[r[@"values"] count]-1),^(NSInteger index){
            if ([k isEqual:@"fxMode110"]) {
                w.fxExpanded110=index!=0;
                [w buildSections];
                return;
            }
            if (![w save:k value:@(index)]) return;
            if (layout || [w.page isEqual:@"MusicInfo"] || [w.page isEqual:@"MusicSpectrum"] || [w.page isEqual:@"MusicAlbum"]) [w buildSections];else [w updateChildren:r];
        });
        if (layout && [_settings[CCPSquareEnabled] boolValue]) {
            choice.userInteractionEnabled=NO;
            choice.contentView.alpha=.47;
            choice.accessibilityElementsHidden=YES;
        }
        return choice;
    } else if ([kind isEqual:@"number"]) {
        double v=CCNumber(value,[r[@"default"] doubleValue],[r[@"min"] doubleValue],[r[@"max"] doubleValue]);
        __block NSTimeInterval lastWrite=0;
        return ControllCenterPlusRange(r,v,^(double n,BOOL commit){
            NSTimeInterval now=NSProcessInfo.processInfo.systemUptime;
            if (commit || now-lastWrite>=.06) {
                lastWrite=now;
                if (![w.settings[k] isEqual:@(n)]) [w save:k value:@(n)];
            }
        },^{ [w edit:r]; });
    } else if ([kind isEqual:@"color"]) {
        NSString *s=CCStoredColor(_settings,k,r[@"default"]);
        NSArray *parts=[s componentsSeparatedByString:@"/"];
        r[@"note"]=[NSString stringWithFormat:@"%@  ·  %@%%",parts.firstObject,parts.count>1?parts[1]:@"100"];
        accessory=[[UIView alloc] initWithFrame:CGRectMake(0,0,32,32)];
        accessory.layer.cornerRadius=16;
        accessory.backgroundColor=CCColor(s,nil);
        accessory.layer.shadowColor=UIColor.blackColor.CGColor;
        accessory.layer.shadowOffset=CGSizeMake(0,1);
        accessory.layer.shadowRadius=3;
        accessory.layer.shadowOpacity=.18;
    } else if ([kind isEqual:@"text"]) {
        r[@"note"]=[value description].length?[value description]:r[@"hint"];
    }
    UITableViewCell *cell=ControllCenterPlusRow(r,accessory);
    NSString *selected=CCSafeName(_settings[CCTheme]);
    if ([kind isEqual:@"theme"] && [(selected ?: @"") isEqual:k]) {
        cell.accessoryType=UITableViewCellAccessoryCheckmark;
        cell.accessibilityTraits|=UIAccessibilityTraitSelected;
    }
    return cell;
}
// One picker and at most one import per page. A cancellation or invalid
// selection never publishes a token, so the previous animation remains usable.
- (void)chooseCornerGIF {
    self.pickingCover94=NO;
    [self pickMedia94];
}
- (void)pickMedia94 {
    if (_cornerTransfer || _cornerSaving || self.presentedViewController || !self.viewIfLoaded.window) return;
    self.cornerOriginal=CCPMArtToken(self.settings[self.pickingCover94?CCPMCover94:CCPMCornerAsset]);
    PHPickerConfiguration *config=[PHPickerConfiguration new];
    config.filter=PHPickerFilter.imagesFilter;
    config.selectionLimit=1;
    config.preferredAssetRepresentationMode=PHPickerConfigurationAssetRepresentationModeCurrent;
    PHPickerViewController *picker=[[PHPickerViewController alloc] initWithConfiguration:config];
    picker.delegate=self;
    [self presentViewController:picker animated:YES completion:nil];
}
- (void)finishCornerGIF:(NSString *)failure {
    _cornerTransfer=nil;
    _cornerSaving=NO;
    self.cornerOriginal=nil;
    self.navigationItem.rightBarButtonItem=nil;
    self.navigationItem.prompt=nil;
    self.list.userInteractionEnabled=YES;
    [self reload];
    if (failure && self.viewIfLoaded.window && !self.presentedViewController)
        [self alert:CCText84(self.pickingCover94?@"Không thể lưu bìa":@"Không thể lưu GIF") message:failure];
}
- (void)cancelCornerGIF {
    if (_cornerSaving) return;
    ++_cornerRevision;
    [_cornerTransfer cancel];
    [self finishCornerGIF:nil];
}
- (void)storeCornerGIF:(NSData *)data {
    NSString *expected=_cornerOriginal;
    BOOL cover=self.pickingCover94;
    NSString *name=self.assetName94;
    NSUInteger ticket=++_cornerRevision;
    _cornerSaving=YES;
    _cornerTransfer=nil;
    self.navigationItem.rightBarButtonItem=nil;
    self.list.userInteractionEnabled=NO;
    __weak typeof(self) owner=self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
        BOOL saved=cover?CCPMCommitCover94(expected,data):CCPMCommitCorner(expected,data);
        if (saved && !cover && !data && expected)
            [NSFileManager.defaultManager removeItemAtURL:[CCPMCornerURL(expected) URLByAppendingPathExtension:@"txt"] error:nil];
        if (saved && !cover && data && name.length && name.length<=160) {
            NSString *token=CCPMArtToken(CCRead()[CCPMCornerAsset]);
            if (token) [name writeToURL:[CCPMCornerURL(token) URLByAppendingPathExtension:@"txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
        }
        dispatch_async(dispatch_get_main_queue(),^{
            typeof(self) page=owner;
            if (page && ticket==page.cornerRevision)
                [page finishCornerGIF:saved?nil:CCText84(@"Dữ liệu đã thay đổi hoặc máy không đủ dung lượng. Hãy thử lại.")];
        });
    });
}
- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    NSItemProvider *provider=results.firstObject.itemProvider;
    [picker dismissViewControllerAnimated:YES completion:^{
        if (!provider || !self.viewIfLoaded.window) return;
        NSUInteger ticket=++self->_cornerRevision;
        self.list.userInteractionEnabled=NO;
        self.navigationItem.prompt=CCText84(self.pickingCover94?@"Đang nhập bìa…":@"Đang nhập GIF…");
        self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
            target:self action:@selector(cancelCornerGIF)];
        __weak typeof(self) owner=self;
        self.assetName94=provider.suggestedName.lastPathComponent.stringByDeletingPathExtension;
        self.cornerTransfer=(self.pickingCover94?CCPMImportCover94:CCPMImportCorner)(provider,^(NSData *data,NSString *failure) {
            typeof(self) page=owner;
            if (!page || page.cornerRevision!=ticket) return;
            if (data) [page storeCornerGIF:data];
            else [page finishCornerGIF:failure];
        });
    }];
}
- (void)removeCornerGIF {
    if (_cornerTransfer || _cornerSaving || self.presentedViewController) return;
    self.cornerOriginal=CCPMArtToken(self.settings[CCPMCornerAsset]);
    self.pickingCover94=NO;
    if (!_cornerOriginal) return;
    UIAlertController *q=[UIAlertController alertControllerWithTitle:CCText84(@"Xóa GIF khỏi MusicPlus?")
        message:CCText84(@"Ảnh gốc vẫn được giữ trong Album.") preferredStyle:UIAlertControllerStyleAlert];
    [q addAction:[UIAlertAction actionWithTitle:CCText84(@"Hủy") style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) owner=self;
    [q addAction:[UIAlertAction actionWithTitle:CCText84(@"Xóa GIF") style:UIAlertActionStyleDestructive
        handler:^(__unused UIAlertAction *action){[owner storeCornerGIF:nil];}]];
    [self presentViewController:q animated:YES completion:nil];
}
// Revalidate the link inside the preferences transaction. Removing an
// association never removes a file or renumbers any other slot.
- (void)setLink114:(NSString *)next video:(BOOL)video slot:(int)i expected:(NSString *)old {
    NSString *system=video?CCVSystemKey112(i):CCGIFKey(i,@"System");
    __block BOOL changed=NO;
    BOOL ok=CCMutate(^(NSMutableDictionary *p){
        NSArray *slots=CCPExtraSlots114(p,video);
        if (![slots containsObject:@(i)] || (old?![old isEqual:p[system]]:p[system]!=nil)) return;
        if (next) {
            if (!CCPValidSystemID(next)) return;
            for (NSNumber *n in slots)
                if ([next isEqual:p[video?CCVSystemKey112(n.intValue):CCGIFKey(n.intValue,@"System")]]) return;
        }
        if (video) {
            [p removeObjectForKey:CCVKey(i,YES)];
            [p removeObjectForKey:CCVKey(i,NO)];
        } else {
            for (NSString *field in @[@"Enabled",@"Asset",@"Scale",@"X",@"Y"])
                [p removeObjectForKey:CCGIFKey(i,field)];
        }
        if (next) p[system]=next;
        else [p removeObjectForKey:system];
        changed=YES;
    });
    [self reload];
    if (!ok || !changed || (next?![next isEqual:self.settings[system]]:self.settings[system]!=nil))
        [self alert:CCText84(@"Không thể lưu") message:CCText84(@"Kiểm tra lại liên kết và thử lại.")];
    else if (video) CCVPrepareSelectedTiles(self.settings);
}
- (void)manageLinks114:(NSString *)next {
    BOOL video=[self.page isEqual:@"Video"];
    NSDictionary *p=CCRead();
    NSArray *slots=CCPExtraSlots114(p,video);
    NSString *target=next?CCPDisplayModule(next):CCText84(@"Gỡ liên kết");
    UIAlertController *picker=[UIAlertController alertControllerWithTitle:target
        message:next?CCText84(@"Chọn vị trí trống hoặc liên kết cần thay thế."):CCText84(@"Chọn liên kết cần gỡ. Tệp trong thư viện sẽ được giữ lại.")
        preferredStyle:UIAlertControllerStyleAlert];
    BOOL offered=NO;
    for (NSNumber *number in slots) {
        int i=number.intValue;
        NSString *old=p[video?CCVSystemKey112(i):CCGIFKey(i,@"System")];
        if (!CCPValidSystemID(old)) {
            if (!next || offered || old) continue;
            offered=YES;
            [picker addAction:action(CCText84(@"Dùng vị trí trống"),^{
                [self setLink114:next video:video slot:i expected:nil];
            })];
            continue;
        }
        NSString *name=CCPDisplayModule(old);
        [picker addAction:action(name,^{
            NSString *title=next?[NSString stringWithFormat:@"%@ → %@",name,target]:name;
            UIAlertController *confirm=[UIAlertController alertControllerWithTitle:title
                message:CCText84(@"Gỡ lựa chọn và tùy chỉnh của vị trí này? Các tệp trong thư viện và các ô khác được giữ nguyên.")
                preferredStyle:UIAlertControllerStyleAlert];
            [confirm addAction:cancel()];
            [confirm addAction:[UIAlertAction actionWithTitle:next?CCText84(@"Thay liên kết"):CCText84(@"Gỡ liên kết")
                style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a){
                    [self setLink114:next video:video slot:i expected:old];
                }]];
            [self presentViewController:confirm animated:YES completion:nil];
        })];
    }
    [picker addAction:cancel()];
    [self presentViewController:picker animated:YES completion:nil];
}
- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    NSDictionary *row=[self row:ip];
    NSString *k=row[@"key"],*kind=row[@"kind"];
    if ([kind isEqual:@"musicBarStyle"]) {
        if (self.navigationController.topViewController!=self || self.navigationController.transitionCoordinator) return;
        NSUInteger selected=MBStyle(CCNumber(_settings[k],0,0,MBStoredMax+1));
        UIViewController *picker=CCPMStylePicker(row[@"values"],selected,^BOOL(NSUInteger index){
            if (index>=MBModeCount) return NO;
            BOOL ok=CCMutate(^(NSMutableDictionary *values){ values[k]=@(MBStored(index)); });
            return ok && [CCRead()[k] isEqual:@(MBStored(index))];
        });
        if (picker) [self.navigationController pushViewController:picker animated:YES];
        return;
    }
    if ([kind isEqual:@"glowStyle"]) {
        int index=[row[@"index"] intValue];
        if (index!=CCGSelection(_settings) && [self save:CCGStyle value:@(CCGStoredStyle(index))])
            [tv reloadData];
        return;
    }
    if ([kind isEqual:@"moduleGIF"]) {
        int slot=[row[@"slot"] intValue],mode=[row[@"mode"] intValue];
        NSString *title=row[@"title"];
        if (CCGIFStateful(slot) || mode>=CCGIFRightDefault) {
            NSArray *items=_sections[ip.section][@"rows"];
            for (NSInteger j=ip.row-1;j>=0;j--) {
                NSDictionary *parent=items[j];
                if (![parent[@"kind"] isEqual:@"toggle"]) continue;
                title=[NSString stringWithFormat:@"%@ · %@",parent[@"title"],title];
                break;
            }
        }
        UIViewController *v=CCGIFGallery(slot,mode,title);
        if (v && self.navigationController.topViewController==self && !self.navigationController.transitionCoordinator)
            [self.navigationController pushViewController:v animated:YES];
        return;
    }
    if ([kind isEqual:@"stackSlot"]) {
        for (int slot=0;slot<CCPStackRows;slot++) {
            if (![k isEqual:CCPStackKey(slot)]) continue;
            if (self.navigationController.topViewController!=self || self.navigationController.transitionCoordinator) return;
            if (!_stackPicker) _stackPicker=[[CCPStackPicker alloc] initWithStyle:UITableViewStyleInsetGrouped];
            [_stackPicker prepareForRow:slot];
            [self.navigationController pushViewController:_stackPicker animated:YES];
            return;
        }
    } else if ([kind isEqual:@"musicBackground"]) {
        if (self.navigationController.topViewController!=self || self.navigationController.transitionCoordinator) return;
        [self.navigationController pushViewController:[[CCPVideoGallery alloc] initForMusicPlus] animated:YES];
    } else if ([kind isEqual:@"video"]) {
        NSInteger slot=[row[@"slot"] integerValue];
        if (slot<0 || slot>=CCVCount || self.navigationController.topViewController!=self) return;
        NSArray *titles=videoTitles();
        CCPVideoGallery *gallery=[[CCPVideoGallery alloc] initWithSlot:slot title:titles[slot]];
        gallery.destinations=titles;
        [self.navigationController pushViewController:gallery animated:YES];
    } else if ([kind isEqual:@"cornerGIF"]) {
        __weak typeof(self) weakSelf=self;
        [self.navigationController pushViewController:CCPMLibrary94(^{[weakSelf chooseCornerGIF];}) animated:YES];
    } else if ([kind isEqual:@"cover94"]) {
        self.pickingCover94=YES;
        NSString *token=CCPMArtToken(_settings[CCPMCover94]);
        if (!token) { [self pickMedia94]; return; }
        UIAlertController *menu=[UIAlertController alertControllerWithTitle:row[@"title"] message:nil preferredStyle:UIAlertControllerStyleAlert];
        [menu addAction:action(CCText84(@"Chọn từ Ảnh"),^{[self pickMedia94];})];
        [menu addAction:[UIAlertAction actionWithTitle:CCText84(@"Khôi phục bìa gốc") style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a){
            self.cornerOriginal=token;
            [self storeCornerGIF:nil];
        }]];
        [menu addAction:cancel()];
        [self presentViewController:menu animated:YES completion:nil];
    } else if ([kind isEqual:@"albumMask"]) {
        __weak typeof(self) w=self;
        CCPMPickMask(self, CCPMArtToken(_settings[k]), ^BOOL(NSString *token){
            if (!w || ![w save:k value:token]) return NO;
            [w buildSections]; return YES;
        });
    } else if ([kind isEqual:@"musicButtons"]) {
        if (self.navigationController.topViewController!=self || self.navigationController.transitionCoordinator) return;
        CCPMButtonGallery *gallery=[[CCPMButtonGallery alloc] initWithStyle:UITableViewStyleInsetGrouped];
        [self.navigationController pushViewController:gallery animated:YES];
    } else if ([kind isEqual:@"page"] && schema()[k]) {
        ControllCenterPlusRootController *c=[ControllCenterPlusRootController new]; c.page=k;
        c.title=[k isEqual:@"Theme"]?CCText84(@"Không Cần Mount"):row[@"title"];
        [self.navigationController pushViewController:c animated:YES];
    } else if ([kind isEqual:@"theme"]) {
        if ([(_settings[CCTheme] ?: @"") isEqual:k]) [self refreshTheme];
        else if ([self save:CCTheme value:k.length?k:nil]) [self buildSections];
    } else if ([kind isEqual:@"toggle"]) {
        UISwitch *s=(UISwitch *)[tv cellForRowAtIndexPath:ip].accessoryView;
        [s setOn:!s.on animated:YES];
        [s sendActionsForControlEvents:UIControlEventValueChanged];
    } else if ([kind isEqual:@"action"]) {
        if ([k isEqual:@"manage114"] || [k isEqual:@"offer114"]) { [self manageLinks114:row[@"offer114"]];return; }
        if ([k isEqual:@"folder"]) [self openFolder:CCThemeRoot()];
        if ([k isEqual:@"reset"]) [self resetLayout];
        if ([k isEqual:@"resetFX110"]) {
            unsigned style=(unsigned)CCNumber(_settings[@"ccbMusicSpectrumEffect"],0,0,5);
            BOOL expanded=_fxExpanded110;
            if (!style) return;
            BOOL ok=CCMutate(^(NSMutableDictionary *p){
                for (unsigned i=0;i<FXCount110;i++)
                    [p removeObjectForKey:CCFXKey110(style,expanded,i)];
            });
            [self reload];
            if (!ok) [self alert:CCText84(@"Không thể lưu")
                message:CCText84(@"Kiểm tra quyền ghi cài đặt của ControllCenter Plus rồi thử lại.")];
            return;
        }
        if ([k isEqual:@"resetCoverSizes"]) {
            // One notification for the pair. Explicit defaults also replace
            // legacy settings when this is the first write after migration.
            BOOL ok=CCMutate(^(NSMutableDictionary *p){
                p[@"ccbMusicArtworkScale"]=@0.8;
                p[@"ccbMusicExpandedArtworkScale"]=@1.0;
            });
            [self reload];
            if (!ok) [self alert:CCText84(@"Không thể lưu")
                message:CCText84(@"Kiểm tra quyền ghi cài đặt của ControllCenter Plus rồi thử lại.")];
        }
    } else if ([kind isEqual:@"text"]) [self edit:row];
    else if ([kind isEqual:@"color"]) [self pickColor:row];
}
- (void)edit:(NSDictionary *)row {
    BOOL numeric=[row[@"kind"] isEqual:@"number"];
    NSString *k=row[@"key"];
    UIAlertController *a=[UIAlertController alertControllerWithTitle:row[@"title"] message:numeric?
        [NSString stringWithFormat:CCText84(@"Từ %@ đến %@ pt. Để trống để dùng %@ pt."),row[@"min"],row[@"max"],row[@"default"]]:row[@"hint"]
        preferredStyle:UIAlertControllerStyleAlert];
    [a addTextFieldWithConfigurationHandler:^(UITextField *f){
        BOOL focus=[k isEqual:@"ccbFocusTitle"];
        f.text=[self.settings[k] description] ?: (focus?@"":[row[@"default"] description]);
        f.clearButtonMode=UITextFieldViewModeAlways;
        f.placeholder=focus?CCText84(row[@"default"]):[row[@"default"] description];
        if (numeric) f.keyboardType=UIKeyboardTypeNumbersAndPunctuation;
    }];
    __weak UIAlertController *wa=a;
    [a addAction:cancel()];
    [a addAction:action(CCText84(@"Lưu"),^{
        NSString *s=[wa.textFields.firstObject.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        id v=s.length?s:([k isEqual:@"ccbFocusTitle"]?nil:row[@"default"]);
        if (numeric) {
            NSScanner *sc=[NSScanner scannerWithString:[([v description] ?: @"") stringByReplacingOccurrencesOfString:@"," withString:@"."]];
            double x;
            if (![sc scanDouble:&x] || !sc.isAtEnd || !isfinite(x) || x<[row[@"min"] doubleValue] || x>[row[@"max"] doubleValue]) {
                [self alert:CCText84(@"Giá trị không hợp lệ") message:[NSString stringWithFormat:CCText84(@"Nhập số từ %@ đến %@."),row[@"min"],row[@"max"]]]; return;
            }
            v=@(x);
        } else if (s.length>128) { [self alert:CCText84(@"Văn bản quá dài") message:CCText84(@"Tối đa 128 ký tự.")];return; }
        if ([self save:k value:v]) [self buildSections];
    })];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)pickColor:(NSDictionary *)r {
    if ([_page isEqual:@"MusicSpectrum"] || [_page isEqual:@"MusicInfo"]) {
        __weak typeof(self) w=self;
        NSString *key=r[@"key"],*initial=CCStoredColor(_settings,key,r[@"default"]);
        UIViewController *palette=CCPMSwatchSheet(r[@"title"],initial,^(NSString *color){
            if (![initial isEqual:color] && [w save:key value:color]) [w buildSections];
        });
        [self presentViewController:palette animated:YES completion:nil];
        return;
    }
    self.editingKey=r[@"key"];
    UIColorPickerViewController *c=[UIColorPickerViewController new];
    c.selectedColor=CCColor(CCStoredColor(_settings,_editingKey,r[@"default"]),nil);
    c.supportsAlpha=YES; c.delegate=self;
    c.sheetPresentationController.detents=@[UISheetPresentationControllerDetent.mediumDetent,UISheetPresentationControllerDetent.largeDetent];
    [self presentViewController:c animated:YES completion:nil];
}
- (void)colorPickerViewController:(UIColorPickerViewController *)c didSelectColor:(UIColor *)color continuously:(BOOL)continuous {
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(commitColor:) object:c];
    [self performSelector:@selector(commitColor:) withObject:c afterDelay:continuous?.06:0];
}
- (void)colorPickerViewControllerDidFinish:(UIColorPickerViewController *)c {
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(commitColor:) object:c];
    [self commitColor:c];
    self.editingKey=nil;
}
- (void)commitColor:(UIColorPickerViewController *)c {
    if (!_editingKey || !c.selectedColor) return;
    NSString *value=CCColorString(c.selectedColor);
    if (![_settings[_editingKey] isEqual:value] && [self save:_editingKey value:value]) [self buildSections];
}
- (void)alert:(NSString *)title message:(NSString *)body {
    UIAlertController *a=[UIAlertController alertControllerWithTitle:title message:body preferredStyle:1];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:0 handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)resetLayout {
    UIAlertController *a=[UIAlertController alertControllerWithTitle:CCText84(@"Đặt lại bố cục") message:CCText84(@"Các mô-đun sẽ trở về kích thước mặc định. Các tùy chọn khác được giữ nguyên.") preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:cancel()];
    [a addAction:action(CCText84(@"Đặt lại"),^{
        if (CCMutate(^(NSMutableDictionary *p) {
            for (NSString *k in p.allKeys) if ([k hasPrefix:@"ccb2x1_"]) [p removeObjectForKey:k];
        })) { [self reload]; [self.list setContentOffset:CGPointMake(0,-self.list.adjustedContentInset.top) animated:YES]; }
        else [self alert:CCText84(@"Không thể ghi cấu hình") message:CCFile];
    })];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)openFolder:(NSString *)path {
    NSFileManager *fm=NSFileManager.defaultManager;
    BOOL directory=NO;
    if (![fm fileExistsAtPath:path isDirectory:&directory]) {
        directory=[fm createDirectoryAtPath:path withIntermediateDirectories:YES attributes:nil error:NULL];
    }
    if (!directory || ![fm isReadableFileAtPath:path]) {
        [self alert:CCText84(@"Không thể truy cập thư mục") message:path];
        return;
    }
    NSURLComponents *components=[NSURLComponents componentsWithString:@"filza://view"];
    components.path=path;
    NSURL *url=components.URL;
    if (!url) {
        [self alert:CCText84(@"Đường dẫn không hợp lệ") message:path];
        return;
    }
    // Break at directory boundaries in the alert only. Filza receives the original path.
    NSString *display=[path stringByReplacingOccurrencesOfString:@"/.jbroot-" withString:@"\n/.jbroot-"];
    display=[display stringByReplacingOccurrencesOfString:@"/Library/" withString:@"\n/Library/"];
    display=[display stringByReplacingOccurrencesOfString:@"/ControllCenter Plus" withString:@"\n/ControllCenter Plus"];
    UIAlertController *a=[UIAlertController alertControllerWithTitle:CCText84(@"Mở thư mục") message:display preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:cancel()]; [a addAction:action(CCText84(@"Mở trong Filza"),^{
        [UIApplication.sharedApplication openURL:url options:@{} completionHandler:^(BOOL ok) {
            if (!ok) [self alert:CCText84(@"Không mở được Filza") message:path];
        }];
    })]; [self presentViewController:a animated:YES completion:nil];
}
@end
