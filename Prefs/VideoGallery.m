#import "Language84.h"
#import "VolumeHealth.h"
#import "PanelHealth.h"
#import "VideoStatus.h"
#import "VideoImage.h"
#import "VideoGallery.h"
#import "VideoImport.h"
#import "VideoSplitCache113.h"
#import <PhotosUI/PhotosUI.h>
#import <AVKit/AVKit.h>

// Use the same video-only path in the Music Plus gallery. Do not set a
// process-wide audio category in Settings or in the Control Center host.
#import "CCPMFramePump.h"
@interface CCPMMoviePreview : UIViewController
@property(nonatomic,strong) NSURL *movie;
@end
@implementation CCPMMoviePreview {
    AVSampleBufferDisplayLayer *_screen;
    CCPMFramePump *_reader;
    dispatch_queue_t _queue;
    BOOL _presented,_paused;
    double _position;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor=UIColor.blackColor;
    _screen=[AVSampleBufferDisplayLayer layer];
    _screen.videoGravity=AVLayerVideoGravityResizeAspect;
    [self.view.layer addSublayer:_screen];
    _queue=dispatch_queue_create("com.saoqiang.musicplus.preview",DISPATCH_QUEUE_SERIAL);
    NSNotificationCenter *c=NSNotificationCenter.defaultCenter;
    [c addObserver:self selector:@selector(suspendPreview:) name:UIApplicationWillResignActiveNotification object:nil];
    [c addObserver:self selector:@selector(resumePreview:) name:UIApplicationDidBecomeActiveNotification object:nil];
    [self.view addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(toggle)]];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [CATransaction begin];[CATransaction setDisableActions:YES];
    _screen.frame=self.view.bounds;
    [CATransaction commit];
}
- (void)suspendPreview:(NSNotification *)note {
    if (!_reader) return;
    _position=_reader.position;[_reader stop];_reader=nil;
}
- (void)resumePreview:(NSNotification *)note {
    if (!_presented || _paused || _reader || !self.viewIfLoaded.window) return;
    _reader=[[CCPMFramePump alloc] initWithURL:_movie layer:_screen queue:_queue offset:_position];
    __weak typeof(self) weakSelf=self;
    [_reader start:^(CCPMFramePump *pump,BOOL ok){
        CCPMMoviePreview *owner=weakSelf;
        if (ok || !owner || owner->_reader!=pump) return;
        [owner suspendPreview:nil];
        owner->_paused=YES;
        owner.navigationItem.rightBarButtonItem=nil;
        owner.navigationItem.prompt=CCText84(@"Không đọc được video. Hãy thử nhập lại.");
    }];
}
- (void)updateButton {
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:
        _paused?UIBarButtonSystemItemPlay:UIBarButtonSystemItemPause target:self action:@selector(toggle)];
}
- (void)toggle {
    _paused=!_paused;
    self.navigationItem.prompt=nil;
    if (_paused) [self suspendPreview:nil];else [self resumePreview:nil];
    [self updateButton];
}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];_presented=YES;[self updateButton];[self resumePreview:nil];
}
- (void)viewWillDisappear:(BOOL)animated {
    _presented=NO;[self suspendPreview:nil];[super viewWillDisappear:animated];
}
- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [_reader stop];
}
@end

static NSString *disabledVideoHint(NSDictionary *prefs) {
    if (![prefs[CCMaster] boolValue]) return CCText84(@"Hãy bật Trung Tâm Điều Khiển ở trang chính của tweak.");
    if (![prefs[CCVVideoMaster] boolValue]) return CCText84(@"Hãy bật Công Tắc Tổng trong Video Trung Tâm Điều Khiển.");
    return nil;
}

@interface CCVCell : UICollectionViewCell
@property(nonatomic,strong) UIImageView *photo,*badge,*movie;
@property(nonatomic,strong) UILabel *name;
@property(nonatomic,copy) NSString *token;
@end
@implementation CCVCell
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.isAccessibilityElement=YES;
        _photo=[UIImageView new]; _photo.contentMode=UIViewContentModeScaleAspectFill;
        _photo.layer.cornerRadius=14;_photo.layer.cornerCurve=kCACornerCurveContinuous;
        _photo.clipsToBounds=YES; _photo.backgroundColor=UIColor.tertiarySystemFillColor;
        _name=[UILabel new];_name.font=[UIFont systemFontOfSize:12];_name.lineBreakMode=NSLineBreakByTruncatingMiddle;
        _badge=[[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"checkmark.circle.fill"]];
        _badge.tintColor=UIColor.systemBlueColor;_badge.backgroundColor=UIColor.whiteColor;
        _badge.layer.cornerRadius=11; _badge.clipsToBounds=YES;
        _movie=[[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"video.fill"]];
        _movie.contentMode=UIViewContentModeCenter;_movie.tintColor=UIColor.whiteColor;
        _movie.backgroundColor=[UIColor colorWithWhite:0 alpha:.61];_movie.layer.cornerRadius=5;
        _movie.preferredSymbolConfiguration=[UIImageSymbolConfiguration configurationWithPointSize:13];
        for (UIView *v in @[_photo,_name,_badge,_movie]) [self.contentView addSubview:v];
    }
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w=self.bounds.size.width;
    _photo.frame=CGRectMake(0,0,w,w);
    _badge.frame=CGRectMake(w-29,7,22,22);
    _movie.frame=CGRectMake(7,w-26,24,19);
    _name.frame=CGRectMake(0,w+3,w,20);
}
@end

// A listing can repair interrupted deletes. Serialize it with rename/delete
// even when a second gallery is pushed while the first is closing.
static dispatch_queue_t libraryQueue114(void) {
    static dispatch_queue_t q;
    static dispatch_once_t once;
    dispatch_once(&once,^{
        q=dispatch_queue_create("com.saoqiang.controllcenter.video-library",
            dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL,QOS_CLASS_USER_INITIATED,0));
    });
    return q;
}

@interface CCPVideoGallery () <UICollectionViewDataSource,UICollectionViewDelegate,PHPickerViewControllerDelegate>
@property(nonatomic) NSInteger slot;
@property(nonatomic) BOOL musicLibrary;
@property(nonatomic,strong) UICollectionView *grid;
@property(nonatomic,strong) UICollectionViewFlowLayout *layout;
@property(nonatomic,strong) UIStackView *actions;
@property(nonatomic,strong) UILabel *empty;
@property(nonatomic,strong) NSCache *thumbs;
@property(nonatomic,strong) NSOperationQueue *loader;
@property(nonatomic,copy) NSArray *items;
@property(nonatomic,copy) NSString *picked;
@property(nonatomic) BOOL busy,refreshing;
@property(nonatomic,strong) CCVImportTask *task;
@property(nonatomic) BOOL stopping;
@property(nonatomic) NSUInteger revision;
@end
@implementation CCPVideoGallery
- (instancetype)initWithSlot:(NSInteger)slot title:(NSString *)title {
    if ((self=[super initWithNibName:nil bundle:nil])) {
        _slot=slot; self.title=title;
        self.navigationItem.largeTitleDisplayMode=UINavigationItemLargeTitleDisplayModeNever;
        _thumbs=[NSCache new];_thumbs.totalCostLimit=12*1024*1024;
        _loader=[NSOperationQueue new];_loader.maxConcurrentOperationCount=2;_loader.qualityOfService=NSQualityOfServiceUtility;
    }
    return self;
}
- (instancetype)initForMusicPlus {
    if ((self=[self initWithSlot:NSNotFound title:CCText84(@"Chọn Hình Nền")])) _musicLibrary=YES;
    return self;
}
- (void)panelInfo {
    if (self.presentedViewController || _busy) return;
    NSDictionary *prefs=CCRead();
    NSString *detail=nil;
    if (!CCVPlaybackEnabled(prefs)) detail=disabledVideoHint(prefs);
    else if (![prefs[CCVKey(0,YES)] boolValue]) detail=CCText84(@"Hãy bật Video Trung Tâm Điều Khiển.");
    else if (!CCVSelection(prefs,0)) detail=CCText84(@"Chọn một video hoặc ảnh nền trong thư viện.");
    else {
        CCPanelStatus v=CCPanelRead();
        switch (v.state) {
            case CCPanelMovie:
                detail=[NSString stringWithFormat:CCText84(@"Từ lúc bắt đầu mở đến khi gửi khung hình đầu tiên cho iOS mất khoảng %u ms. Thời điểm hiển thị thực tế có thể muộn hơn."),v.ms];break;
            case CCPanelFile: detail=CCText84(@"Không đọc được ảnh đại diện. Hãy nhập lại tệp.");break;
            case CCPanelHost: detail=CCText84(@"Chưa tìm thấy vùng đặt nền. Thử mở bảng đầy đủ rồi đóng lại.");break;
            case CCPanelStatic: detail=CCText84(@"Mục đã chọn là ảnh tĩnh.");break;
            case CCPanelReduced: detail=CCText84(@"Đang dùng ảnh tĩnh vì bạn đã bật Giảm chuyển động.");break;
            case CCPanelHot: detail=CCText84(@"Đang dùng ảnh tĩnh do nhiệt độ thiết bị cao.");break;
            case CCPanelMissingMovie: detail=CCText84(@"Thiếu tệp video. Đã dùng ảnh tĩnh thay thế. Hãy nhập lại video.");break;
            case CCPanelFailed: detail=CCText84(@"Không thể phát video. Hãy xem trước hoặc thử nhập lại.");break;
            case CCPanelPoster: detail=CCText84(@"Đã chuẩn bị ảnh đại diện nhưng chưa gửi được khung hình video. Thử giữ bảng mở lâu hơn.");break;
            case CCPanelPreparing: detail=CCText84(@"Chưa kịp tải nền. Hãy mở bảng trong vài giây rồi đóng lại.");break;
            default: detail=CCText84(@"Mở Trung tâm điều khiển, đợi vài giây, vuốt đóng rồi nhấn lại ⓘ.");break;
        }
        if (v.state!=CCPanelUnknown)
            detail=[detail stringByAppendingString:v.removed?CCText84(@"\n\nĐã gỡ lớp nền và dừng bộ phát."):CCText84(@"\n\nChưa ghi nhận việc gỡ lớp nền.")];
    }
    UIAlertController *info=[UIAlertController alertControllerWithTitle:CCText84(@"Nền lần mở gần nhất") message:detail preferredStyle:UIAlertControllerStyleAlert];
    [info addAction:[UIAlertAction actionWithTitle:CCText84(@"Đóng") style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:info animated:YES completion:nil];
}
- (void)addPreparation114:(UIAlertController *)alert prefs:(NSDictionary *)p {
    if (_musicLibrary || _slot<=0 || !CCVEnabled112(p,(int)_slot)) return;
    if (!CCVVisible114((int)_slot,CCVHidden114(p))) {
        alert.message=CCText84(@"Ô này đang ẩn. Hiện lại ô để chuẩn bị và phát video.");
        return;
    }
    NSString *key=CCVSelection(p,_slot);
    if (!key) return;
    NSString *note=nil;
    BOOL retry=NO;
    switch (CCVTileStatus114(key)) {
        case CCVTQueued: note=CCText84(@"Đang chờ tạo bản nhẹ.");break;
        case CCVTRunning: note=CCText84(@"Đang tạo bản video nhẹ");break;
        case CCVTReady: note=CCText84(@"Bản nhẹ đã sẵn sàng cho lần mở tiếp theo.");break;
        case CCVTSmall: note=CCText84(@"Video gốc đã đủ nhẹ.");break;
        case CCVTSpace: note=CCText84(@"Cần tối thiểu 128 MiB dung lượng trống để tạo bản nhẹ.");retry=YES;break;
        case CCVTFailed: note=CCText84(@"Không tạo được bản nhẹ. Kiểm tra dung lượng và định dạng video.");retry=YES;break;
        case CCVTSize: note=CCText84(@"Bản nhẹ vượt 16 MiB. Hãy chọn video ngắn hơn.");break;
        case CCVTIncomplete: note=CCText84(@"Bản nhẹ bị thiếu khung hình hoặc sai định dạng. Video gốc vẫn được giữ.");retry=YES;break;
        case CCVTWrite: note=CCText84(@"Không lưu được bản nhẹ. Kiểm tra quyền ghi thư viện.");retry=YES;break;
        case CCVTInvalid: note=CCText84(@"Không đọc được video gốc. Hãy nhập lại tệp.");break;
        case CCVTPaused: note=CCText84(@"Đã tạm dừng. Giữ Cài đặt mở, dừng ghi màn hình, tắt nguồn điện thấp và chờ máy nguội.");break;
        default: break;
    }
    if (note) alert.message=[alert.message stringByAppendingFormat:@"\n\n%@",note];
    if (retry) [alert addAction:[UIAlertAction actionWithTitle:CCText84(@"Thử tạo lại bản nhẹ")
        style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){
            NSDictionary *current=CCRead();
            if ([key isEqual:CCVSelection(current,self.slot)]) CCVPrepareSelectedTiles(current);
        }]];
}
- (void)moduleInfo {
    if (self.presentedViewController || _busy) return;
    NSDictionary *prefs=CCRead();
    NSString *detail=nil;
    if (![prefs[CCMaster] boolValue] || (!CCVPlaybackEnabled(prefs) && !CCVIsSplit112((int)_slot))) detail=disabledVideoHint(prefs);
    else if (!CCVEnabled112(prefs,(int)_slot)) detail=CCText84(@"Hãy bật công tắc video của ô này.");
    else if (!CCVSelection(prefs,_slot)) detail=CCText84(@"Hãy chọn ảnh hoặc video.");
    else switch (CCVReadCode((int)_slot)) {
        case CCVNoHost: detail=CCText84(@"Chưa tìm thấy ô đang hiển thị. Hãy mở Trung tâm điều khiển và cuộn đến ô này.");break;
        case CCVWaiting: detail=CCText84(@"Đang chờ khung hình. Hãy giữ bảng mở vài giây rồi kiểm tra lại.");break;
        case CCVPhoto: detail=CCText84(@"Bạn đã chọn ảnh tĩnh.");break;
        case CCVTooHot: detail=CCText84(@"Đang hiện ảnh tĩnh do máy nóng.");break;
        case CCVReduced: detail=CCText84(@"Đang hiện ảnh tĩnh vì bạn đã bật Giảm chuyển động.");break;
        case CCVSourceLimit114: detail=CCText84(@"Đã dùng đủ 15 nguồn video. Hãy dùng chung video cho nhiều ô hoặc tắt bớt ô.");break;
        case CCVNeedsTile: detail=CCText84(@"Đang hiện ảnh đầu vì đã có bốn nguồn video lớn. Hãy mở trang Video khi không quay màn hình và tắt chế độ nguồn điện thấp để tạo bản nhẹ.");break;
        case CCVBadFile: detail=CCText84(@"Không đọc được video hoặc ảnh đại diện. Hãy thử xem trước hoặc nhập lại.");break;
        case CCVBlocked: detail=CCText84(@"iOS tạm ngừng nhận khung hình của ô này. Tweak đã yêu cầu khôi phục riêng lớp video.");break;
        case CCVSmallFrames: detail=CCText84(@"Đã gửi ít nhất hai khung hình từ bản video nhẹ cho iOS. Độ mượt thực tế cần kiểm tra bằng mắt.");break;
        case CCVFullFrames: detail=CCText84(@"Đã gửi ít nhất hai khung hình từ clip trong thư viện cho iOS. Độ mượt thực tế cần kiểm tra bằng mắt.");break;
        default: detail=CCText84(@"Hãy mở Trung tâm điều khiển, đợi vài giây rồi đóng lại và nhấn ⓘ.");break;
    }
    UIAlertController *a=[UIAlertController alertControllerWithTitle:CCText84(@"Lần mở gần nhất") message:detail preferredStyle:UIAlertControllerStyleAlert];
    [self addPreparation114:a prefs:prefs];
    [a addAction:[UIAlertAction actionWithTitle:CCText84(@"Đóng") style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)volumeInfo {
    if (self.presentedViewController || _busy) return;
    NSDictionary *prefs=CCRead();
    NSString *detail=nil;
    if (!CCVPlaybackEnabled(prefs)) detail=disabledVideoHint(prefs);
    else if (![prefs[CCVKey(3,YES)] boolValue]) detail=CCText84(@"Hãy bật Video Volume rồi mở lại Trung tâm điều khiển.");
    else if (!CCVSelection(prefs,3)) detail=CCText84(@"Chọn video muốn dùng cho thanh âm lượng.");
    else {
        switch (CCVolumeRead()) {
            case CCVolumeMissing: detail=CCText84(@"Chưa tìm thấy thanh âm lượng đang hiện. Hãy thử mở ô âm lượng rồi thu gọn.");break;
            case CCVolumeFile: detail=CCText84(@"Không đọc được ảnh nền của mục đã chọn. Hãy nhập lại video từ Ảnh.");break;
            case CCVolumeStill: detail=CCText84(@"Đang dùng ảnh tĩnh. Nếu đã chọn video, hãy kiểm tra bằng Xem trước rồi nhập lại nếu cần.");break;
            case CCVolumeBudget: detail=CCText84(@"Đang hiện ảnh đầu clip. Kiểm tra Giảm chuyển động và nhiệt độ thiết bị.");break;
            case CCVolumePreparing: detail=CCText84(@"Chưa gửi được khung hình đầu tiên. Mở Trung tâm điều khiển trong vài giây rồi kiểm tra lại.");break;
            case CCVolumeWide: detail=CCText84(@"Đã gửi khung hình đến thanh âm lượng ngang.");break;
            case CCVolumeNative: detail=CCText84(@"Đã gửi khung hình đến thanh âm lượng của iOS.");break;
            case CCVolumeService: detail=CCText84(@"Đã gửi khung hình đến thanh âm lượng trong MediaRemoteUI.");break;
            case CCVolumeBlend: detail=CCText84(@"Đã tách video khỏi vạch âm lượng. Khi thu gọn, chữ và biểu tượng loa nằm trên video.");break;
            case CCVolumeReaderError: detail=CCText84(@"Không giải mã được video. Thử nhập lại clip hoặc chọn video khác.");break;
            default: detail=CCText84(@"Mở Trung tâm điều khiển, chờ vài giây rồi quay lại đây để kiểm tra.");break;
        }
    }
    BOOL manual=[prefs[CCVolumePreferTile] boolValue];
    BOOL canSwitch=CCVPlaybackEnabled(prefs) && (manual || ([prefs[CCVKey(3,YES)] boolValue] &&
                               CCVSelection(prefs,3)!=nil));
    if (canSwitch) {
        NSString *hint=manual ? CCText84(@"Ô thu gọn đang dùng lớp hiển thị riêng. Nếu mức âm lượng không khớp, hãy chọn Trở về tự động.") :
            CCText84(@"Nếu video bị che, hãy thử lớp dự phòng. Ô thu gọn ưu tiên hiệu ứng chủ đề, sau đó đến ảnh DIY và biểu tượng loa hệ thống. Các tùy chỉnh chữ vẫn được giữ.");
        detail=[detail stringByAppendingFormat:@"\n\n%@",hint];
    }
    UIAlertController *a=[UIAlertController alertControllerWithTitle:CCText84(@"Trạng thái Video Volume") message:detail
                                                     preferredStyle:UIAlertControllerStyleAlert];
    [self addPreparation114:a prefs:prefs];
    if (canSwitch) {
        NSString *title=manual?CCText84(@"Trở về tự động"):CCText84(@"Dùng lớp dự phòng");
        [a addAction:[UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){
            BOOL saved=CCMutate(^(NSMutableDictionary *p){
                if (manual) [p removeObjectForKey:CCVolumePreferTile];
                else p[CCVolumePreferTile]=@YES;
            });
            if (saved) CCVolumeWrite(CCVolumeUnknown);
            else dispatch_async(dispatch_get_main_queue(),^{ [self warn:CCText84(@"Không thể lưu chế độ Video Volume.")]; });
        }]];
    }
    [a addAction:[UIAlertAction actionWithTitle:CCText84(@"Đóng") style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor=UIColor.systemBackgroundColor;
    UIBarButtonItem *importItem=[[UIBarButtonItem alloc] initWithTitle:(_musicLibrary?CCText84(@"Thêm"):CCText84(@"Nhập")) style:UIBarButtonItemStylePlain target:self action:@selector(pick)];
    if (_musicLibrary) self.navigationItem.rightBarButtonItem=importItem;
    else {
        UIBarButtonItem *info=[[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"info.circle"]
            style:UIBarButtonItemStylePlain target:self action:(_slot==0?@selector(panelInfo):_slot==3?@selector(volumeInfo):@selector(moduleInfo))];
        info.accessibilityLabel=CCText84(@"Trạng thái video lần mở gần nhất");
        self.navigationItem.rightBarButtonItems=@[importItem,info];
    }
    _layout=[UICollectionViewFlowLayout new];_layout.minimumInteritemSpacing=8;_layout.minimumLineSpacing=14;
    _layout.sectionInset=UIEdgeInsetsMake(10,10,12,10);
    _grid=[[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:_layout];
    _grid.alwaysBounceVertical=YES; _grid.backgroundColor=UIColor.clearColor;
    [_grid registerClass:CCVCell.class forCellWithReuseIdentifier:@"media"];
    _grid.delegate=self;_grid.dataSource=self;
    _empty=[UILabel new];_empty.numberOfLines=0;_empty.textAlignment=NSTextAlignmentCenter;_empty.textColor=UIColor.secondaryLabelColor;
    _empty.font=[UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
    _empty.text=_musicLibrary?CCText84(@"Chưa có ảnh hoặc video\nNhấn Thêm để chọn từ Album."):CCText84(@"Chưa có ảnh hoặc video\nNhấn Nhập để chọn từ thư viện Ảnh.");
    _grid.backgroundView=_empty;
    _actions=[UIStackView new];_actions.distribution=UIStackViewDistributionFillEqually;
    NSArray *labels=_musicLibrary?@[CCText84(@"Xem Trước"),CCText84(@"Đổi Tên"),CCText84(@"Xoá")]:@[CCText84(@"Xem trước"),CCText84(@"Đổi tên"),CCText84(@"Xóa")];
    for (NSInteger i=0;i<3;i++) {
        UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];b.tag=i;
        [b setTitle:labels[i] forState:UIControlStateNormal];
        b.titleLabel.font=[UIFont systemFontOfSize:15];b.titleLabel.adjustsFontSizeToFitWidth=YES;
        if (i==2) b.tintColor=UIColor.systemRedColor;
        [b addTarget:self action:@selector(action:) forControlEvents:UIControlEventTouchUpInside];
        [_actions addArrangedSubview:b];
    }
    for (UIView *v in @[_grid,_actions]) {v.translatesAutoresizingMaskIntoConstraints=NO;[self.view addSubview:v];}
    UILayoutGuide *safe=self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [_grid.topAnchor constraintEqualToAnchor:safe.topAnchor],
        [_grid.leftAnchor constraintEqualToAnchor:safe.leftAnchor],
        [_grid.rightAnchor constraintEqualToAnchor:safe.rightAnchor],
        [_grid.bottomAnchor constraintEqualToAnchor:_actions.topAnchor],
        [_actions.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor],
        [_actions.leftAnchor constraintEqualToAnchor:safe.leftAnchor],
        [_actions.rightAnchor constraintEqualToAnchor:safe.rightAnchor],
        [_actions.heightAnchor constraintEqualToConstant:52]]];
    [self stateChanged];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat width=CGRectGetWidth(_grid.bounds);
    if (width<=48) return;
    int n=width>580?5:3;
    CGFloat w=floor((width-20-8*(n-1))/n);
    if (_layout.itemSize.width!=w) _layout.itemSize=CGSizeMake(w,w+24);
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if (!_busy) [self refresh];
}
- (void)didReceiveMemoryWarning {
    [super didReceiveMemoryWarning];
    [_thumbs removeAllObjects];
    if (!self.viewIfLoaded.window) [_loader cancelAllOperations];
}
- (NSDictionary *)selection {
    for (NSDictionary *item in _items) if ([item[@"id"] isEqual:_picked]) return item;
    return nil;
}
- (void)stateChanged {
    _empty.hidden=_items.count>0 || _busy || _refreshing;
    _grid.allowsSelection=!_busy && !_refreshing;
    self.navigationItem.rightBarButtonItem.enabled=(_task && !_stopping) || !_busy;
    self.navigationItem.rightBarButtonItem.title=_task?CCText84(@"Dừng"):(_musicLibrary?CCText84(@"Thêm"):CCText84(@"Nhập"));
    BOOL enabled=!_busy && !_refreshing && [self selection]!=nil;
    for (UIButton *b in _actions.arrangedSubviews) b.enabled=enabled;
}
- (void)refresh {
    _refreshing=YES;
    NSUInteger rev=++_revision;
    BOOL music=_musicLibrary;
    NSInteger slot=_slot;
    [self stateChanged];
    dispatch_async(libraryQueue114(),^{
        NSArray *library=CCVLibrary(music);
        NSString *picked=CCVID(CCRead()[CCPMediaKey(music,slot)]);
        dispatch_async(dispatch_get_main_queue(),^{
            if (self.revision!=rev) return;
            self.picked=picked;self.items=library;[self.grid reloadData];
            self.refreshing=NO;[self stateChanged];
        });
    });
}
- (void)warn:(NSString *)message {
    if (!self.viewIfLoaded.window || self.presentedViewController) return;
    UIAlertController *a=[UIAlertController alertControllerWithTitle:CCText84(@"Video nền") message:message preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:CCText84(@"Đóng") style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
- (NSInteger)collectionView:(UICollectionView *)grid numberOfItemsInSection:(NSInteger)section {return _items.count;}
- (UICollectionViewCell *)collectionView:(UICollectionView *)grid cellForItemAtIndexPath:(NSIndexPath *)path {
    CCVCell *cell=[grid dequeueReusableCellWithReuseIdentifier:@"media" forIndexPath:path];
    NSDictionary *e=_items[path.item];NSString *token=e[@"id"];
    cell.token=token;cell.name.text=[e[@"missing"] boolValue]?CCText84(@"Thiếu video · Ảnh tĩnh"):e[@"title"];cell.badge.hidden=![token isEqual:_picked];cell.movie.hidden=![e[@"movie"] boolValue] || [e[@"missing"] boolValue];
    cell.accessibilityLabel=cell.name.text;cell.accessibilityTraits=UIAccessibilityTraitButton|(cell.badge.hidden?0:UIAccessibilityTraitSelected);
    cell.photo.image=[_thumbs objectForKey:token];
    if (!cell.photo.image) {
        __weak CCVCell *weak=cell; NSCache *cache=_thumbs;BOOL music=_musicLibrary;
        [_loader addOperationWithBlock:^{
            NSString *dir=CCPMediaDirectory(music,token);
            if (!dir) return;
            id pixels=CCVDecodeImage(CCVURL(dir,@"thumb.jpg"),360) ?:
                CCVDecodeImage(CCVURL(dir,@"poster.jpg"),360);
            if (!pixels) return;
            dispatch_async(dispatch_get_main_queue(),^{
                CGImageRef cg=(__bridge CGImageRef)pixels;
                UIImage *image=[UIImage imageWithCGImage:cg scale:1 orientation:UIImageOrientationUp];
                if (!image) return;
                [cache setObject:image forKey:token cost:CGImageGetBytesPerRow(cg)*CGImageGetHeight(cg)];
                CCVCell *live=weak;
                if ([live.token isEqual:token]) live.photo.image=image;
            });
        }];
    }
    return cell;
}
- (BOOL)selectToken:(NSString *)token {
    NSString *key=CCPMediaKey(_musicLibrary,_slot);
    NSString *dir=CCPMediaDirectory(_musicLibrary,token);
    if (!dir) return NO;
    __block BOOL exists=NO;
    BOOL saved=CCMutate(^(NSMutableDictionary *p){
        NSFileManager *fm=NSFileManager.defaultManager;
        exists=[fm isReadableFileAtPath:CCVURL(dir,@"info.plist").path] &&
               [fm isReadableFileAtPath:CCVURL(dir,@"poster.jpg").path];
        if (exists) p[key]=token;
    });
    if (!exists || !saved) return NO;
    if (!_musicLibrary && _slot>0) CCVPrepareSelectedTiles(CCRead());
    if (_slot==3 && ![_picked isEqual:token]) CCVolumeWrite(CCVolumeUnknown);
    self.picked=token;[self stateChanged];
    for (CCVCell *cell in self.grid.visibleCells) {
        cell.badge.hidden=![cell.token isEqual:token];
        cell.accessibilityTraits=UIAccessibilityTraitButton|(cell.badge.hidden?0:UIAccessibilityTraitSelected);
    }
    return YES;
}
- (void)collectionView:(UICollectionView *)grid didSelectItemAtIndexPath:(NSIndexPath *)path {
    if (!_busy && !_refreshing && (NSUInteger)path.item<_items.count && ![self selectToken:_items[path.item][@"id"]])
        [self warn:CCText84(@"Không thể lưu lựa chọn. Hãy thử lại.")];
}
- (void)stopImport {
    if (!_task) return;
    _stopping=YES;[_task cancel];
    self.navigationItem.prompt=CCText84(@"Đang dừng nhập…");
    [self stateChanged];
}
- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    if (!self.navigationController || self.isMovingFromParentViewController) {
        [self stopImport];[_loader cancelAllOperations];++_revision;
    }
}
- (void)pick {
    if (_task) {[self stopImport];return;}
    if (_busy || self.presentedViewController) return;
    PHPickerConfiguration *config=[PHPickerConfiguration new];
    config.filter=[PHPickerFilter anyFilterMatchingSubfilters:@[PHPickerFilter.imagesFilter,PHPickerFilter.videosFilter]];
    config.selectionLimit=0;config.selection=PHPickerConfigurationSelectionOrdered;
    config.preferredAssetRepresentationMode=PHPickerConfigurationAssetRepresentationModeCurrent;
    PHPickerViewController *picker=[[PHPickerViewController alloc] initWithConfiguration:config];
    picker.delegate=self;[self presentViewController:picker animated:YES completion:nil];
}
- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    [picker dismissViewControllerAnimated:YES completion:^{
        if (!results.count) return;
        self.busy=YES;[self stateChanged];
        [self importItems:results index:0 failed:0 first:nil];
    }];
}
- (void)importItems:(NSArray<PHPickerResult *> *)results index:(NSUInteger)i failed:(NSUInteger)errors first:(NSString *)first {
    if (i==results.count || _stopping) {
        BOOL cancelled=_stopping;
        self.task=nil;self.stopping=NO;
        self.navigationItem.prompt=nil;self.busy=NO;
        BOOL selected=YES;
        if (first && !cancelled && self.navigationController.topViewController==self) selected=[self selectToken:first];
        [self refresh];
        if (errors) [self warn:[NSString stringWithFormat:CCText84(@"Không nhập được %lu tệp. Kiểm tra iCloud, dung lượng trống hoặc định dạng tệp."),(unsigned long)errors]];
        else if (!selected) [self warn:CCText84(@"Đã nhập tệp nhưng chưa lưu được lựa chọn.")];
        return;
    }
    self.navigationItem.prompt=[NSString stringWithFormat:CCText84(@"Đang nhập %lu/%lu"),(unsigned long)(i+1),(unsigned long)results.count];
    self.task=[CCVImportTask new];self.task.musicLibrary=_musicLibrary;[self stateChanged];
    [self.task start:results[i].itemProvider done:^(NSString *token){
        [self importItems:results index:i+1 failed:errors+((token||self.stopping)?0:1) first:first?:token];
    }];
}
- (void)preview:(NSDictionary *)item {
    NSString *dir=CCPMediaDirectory(_musicLibrary,item[@"id"]);BOOL movie=[item[@"movie"] boolValue] && ![item[@"missing"] boolValue];
    NSURL *url=CCVURL(dir,movie?@"clip.mp4":@"poster.jpg");
    if (![NSFileManager.defaultManager isReadableFileAtPath:url.path]) { [self warn:CCText84(@"Tệp không còn khả dụng.")];[self refresh];return; }
    if (movie && _musicLibrary) {
        CCPMMoviePreview *vc=[CCPMMoviePreview new];vc.movie=url;vc.title=item[@"title"];
        [self.navigationController pushViewController:vc animated:YES];
    } else if (movie) {
        AVPlayerViewController *vc=[AVPlayerViewController new];
        vc.player=[AVPlayer playerWithURL:url];vc.player.muted=YES;
        [self presentViewController:vc animated:YES completion:^{[vc.player play];}];
    } else {
        UIViewController *vc=[UIViewController new];vc.title=item[@"title"];
        UIImageView *photo=[UIImageView new];photo.backgroundColor=UIColor.blackColor;photo.contentMode=UIViewContentModeScaleAspectFit;
        vc.view=photo;[self.navigationController pushViewController:vc animated:YES];
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
            id pixels=CCVDecodeImage(url,2048);
            dispatch_async(dispatch_get_main_queue(),^{
                if (pixels) photo.image=[UIImage imageWithCGImage:(__bridge CGImageRef)pixels
                    scale:1 orientation:UIImageOrientationUp];
                else if (vc.navigationController.topViewController==vc) {
                    [vc.navigationController popViewControllerAnimated:NO];
                    [self warn:CCText84(@"Không đọc được ảnh. Hãy nhập lại tệp này.")];
                }
            });
        });
    }
}
- (void)action:(UIButton *)button {
    NSDictionary *item=[self selection];if (!item || _busy || _refreshing) return;
    BOOL music=_musicLibrary;
    NSString *token=item[@"id"],*dir=CCPMediaDirectory(music,token);if (!dir) return;
    if (!button.tag) { [self preview:item];return; }
    BOOL rename=button.tag==1;
    NSMutableArray *using=[NSMutableArray array];NSDictionary *settings=CCRead();
    if (!music) for (NSInteger i=0;i<CCVCount;i++) if ([CCVSelection(settings,i) isEqual:token])
        [using addObject:i<(NSInteger)_destinations.count?_destinations[i]:@(i+1).stringValue];
    NSString *warning=[NSString stringWithFormat:CCText84(@"Tệp đang được chọn ở mục %@. Xóa bản nhập và bỏ chọn ở các mục đó? Bản gốc trong Ảnh vẫn được giữ."),[using componentsJoinedByString:@", "]];
    if (music) warning=CCText84(@"Xoá nền này khỏi Music Plus? Bản gốc trong Album vẫn được giữ.");
    UIAlertController *a=[UIAlertController alertControllerWithTitle:rename?CCText84(@"Đổi tên"):CCText84(@"Xóa khỏi thư viện?")
        message:rename?nil:warning preferredStyle:UIAlertControllerStyleAlert];
    if (rename) [a addTextFieldWithConfigurationHandler:^(UITextField *f){f.text=[item[@"title"] stringByDeletingPathExtension];f.clearButtonMode=UITextFieldViewModeAlways;}];
    [a addAction:[UIAlertAction actionWithTitle:CCText84(@"Hủy") style:UIAlertActionStyleCancel handler:nil]];
    __weak UIAlertController *prompt=a;
    [a addAction:[UIAlertAction actionWithTitle:rename?CCText84(@"Lưu"):CCText84(@"Xóa") style:rename?UIAlertActionStyleDefault:UIAlertActionStyleDestructive handler:^(UIAlertAction *action){
        NSString *newName=CCVTitle(prompt.textFields.firstObject.text,[item[@"movie"] boolValue]);
        dispatch_async(dispatch_get_main_queue(),^{
            if (rename && !newName) {[self warn:CCText84(@"Hãy nhập tên hợp lệ.")];return;}
            self.busy=YES;[self stateChanged];
            dispatch_async(libraryQueue114(),^{
                BOOL success=NO,cleanupPending=NO;
                if (rename) {
                    NSMutableDictionary *copy=[item mutableCopy];[copy removeObjectForKey:@"id"];[copy removeObjectForKey:@"missing"];copy[@"title"]=newName;
                    success=[copy writeToURL:CCVURL(dir,@"info.plist") atomically:YES];
                } else {
                    NSFileManager *fm=NSFileManager.defaultManager;
                    NSString *trash=[CCPMediaRoot(music) stringByAppendingPathComponent:[@".delete-" stringByAppendingString:token]];
                    if ([fm moveItemAtPath:dir toPath:trash error:nil]) {
                        success=CCMutate(^(NSMutableDictionary *p){
                            if (music) {
                                if ([p[CCPMBGAsset] isEqual:token]) [p removeObjectForKey:CCPMBGAsset];
                                return;
                            }
                            for (int i=0;i<CCVCount;i++) if ([CCVSelection(p,i) isEqual:token]) [p removeObjectForKey:CCVKey(i,NO)];
                        });
                        if (success) cleanupPending=![fm removeItemAtPath:trash error:nil];
                        else [fm moveItemAtPath:trash toPath:dir error:nil];
                    }
                }
                dispatch_async(dispatch_get_main_queue(),^{
                    self.busy=NO;
                    if (!rename) {
                        [self.thumbs removeObjectForKey:token];
                        if (success) {
                            NSMutableArray *remaining=[self.items mutableCopy];
                            [remaining removeObject:item];
                            self.items=remaining;
                            [self.grid reloadData];
                            if (!music) CCVPrepareSelectedTiles(CCRead());
                        }
                    }
                    [self refresh];
                    if (cleanupPending) [self warn:CCText84(@"Đã xóa khỏi thư viện. Một số tệp tạm chưa được dọn.")];
                    else if (!success) [self warn:CCText84(@"Không thể hoàn tất. Kiểm tra dung lượng và quyền ghi thư viện.")];
                });
            });
        });
    }]];
    [self presentViewController:a animated:YES completion:nil];
}
@end
