#import "Language84.h"
#import "MusicButtons.h"
#import "MusicRange.h"
#import "MusicArtImport.h"
#import <PhotosUI/PhotosUI.h>

static NSString *nameForSlot(CCPMArtSlot slot) {
    return @[CCText84(@"Bài trước"),CCText84(@"Phát"),CCText84(@"Tạm dừng"),CCText84(@"Bài sau")][slot];
}
@interface CCPMButtonCell : UITableViewCell
- (void)showSlot:(CCPMArtSlot)slot token:(NSString *)token;
@end

@implementation CCPMButtonCell {
    UIImageView *_icon;
    UILabel *_status;
    CCPMButtonArt *_art;
    UILabel *_name;
    NSString *_token;
}
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)identifier {
    if (!(self=[super initWithStyle:style reuseIdentifier:identifier])) return nil;
    _icon=[UIImageView new];
    _icon.contentMode=UIViewContentModeScaleAspectFit;
    _icon.clipsToBounds=YES;
    _icon.layer.cornerRadius=8;
    _icon.tintColor=UIColor.systemBlueColor;
    _name=[UILabel new];_status=[UILabel new];
    _name.font=[UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    _status.font=[UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    _status.textColor=UIColor.secondaryLabelColor;
    _name.adjustsFontForContentSizeCategory=_status.adjustsFontForContentSizeCategory=YES;
    _name.numberOfLines=_status.numberOfLines=0;
    UIStackView *labels=[[UIStackView alloc] initWithArrangedSubviews:@[_name,_status]];
    labels.axis=UILayoutConstraintAxisVertical;labels.spacing=4;
    UIStackView *row=[[UIStackView alloc] initWithArrangedSubviews:@[_icon,labels]];
    row.spacing=14;
    row.alignment=UIStackViewAlignmentCenter;
    row.translatesAutoresizingMaskIntoConstraints=NO;
    [self.contentView addSubview:row];
    UILayoutGuide *guide=self.contentView.layoutMarginsGuide;
    [NSLayoutConstraint activateConstraints:@[
        [_icon.widthAnchor constraintEqualToConstant:42],[_icon.heightAnchor constraintEqualToConstant:42],
        [row.leadingAnchor constraintEqualToAnchor:guide.leadingAnchor],
        [row.trailingAnchor constraintEqualToAnchor:guide.trailingAnchor],
        [row.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:13],
        [row.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-13]
    ]];
    self.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
    self.isAccessibilityElement=YES;
    self.accessibilityTraits=UIAccessibilityTraitButton;
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(motionChanged:)
        name:UIAccessibilityReduceMotionStatusDidChangeNotification object:nil];
    return self;
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    [self motionChanged:nil];
}
- (void)motionChanged:(NSNotification *)note {
    [_art applyTo:_icon animate:self.window!=nil && !UIAccessibilityIsReduceMotionEnabled()];
}
- (void)showStatus:(NSString *)text {
    _status.text=text;
    self.accessibilityValue=text;
}
- (void)showSlot:(CCPMArtSlot)slot token:(NSString *)token {
    _token=token;
    _art=nil;
    [CCPMButtonArt stopOn:_icon];
    _icon.backgroundColor=UIColor.clearColor;
    _name.text=self.accessibilityLabel=nameForSlot(slot);
    NSString *symbol=@[@"backward.fill",@"play.fill",@"pause.fill",@"forward.fill"][slot];
    _icon.image=[UIImage systemImageNamed:symbol withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:19]];
    [self showStatus:token?CCText84(@"Đang tải…"):CCText84(@"Chọn từ Ảnh")];
    if (!token) return;
    __weak typeof(self) weakSelf=self;
    [CCPMButtonArt loadToken:token completion:^(CCPMButtonArt *art) {
        CCPMButtonCell *cell=weakSelf;
        if (!cell || ![cell->_token isEqual:token]) return;
        cell->_art=art;
        if (art) cell->_icon.backgroundColor=[UIColor colorWithWhite:.22 alpha:1];
        [cell showStatus:art?(art.animated?CCText84(@"GIF đã chọn · Đổi ảnh"):CCText84(@"Ảnh đã chọn · Đổi ảnh")):CCText84(@"Không đọc được · Chọn lại")];
        [cell motionChanged:nil];
    }];
}
@end

@interface CCPMButtonGallery () <PHPickerViewControllerDelegate>
@end
@implementation CCPMButtonGallery {
    NSDictionary *_prefs;
    NSProgress *_progress;
    NSUInteger _revision;
    BOOL _busy;
    CCPMArtSlot _slot;
    NSString *_original;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title=CCText84(@"Ảnh cho từng nút");
    self.tableView.estimatedRowHeight=76;
    self.tableView.rowHeight=UITableViewAutomaticDimension;
    [self.tableView registerClass:CCPMButtonCell.class forCellReuseIdentifier:@"button"];
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    _prefs=CCRead();
    [self.tableView reloadData];
}
- (void)dealloc { [_progress cancel]; }
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return CCPMArtCount; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return CCPMArtToken(_prefs[CCPMArtKey((CCPMArtSlot)section)])?3:1;
}
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section!=CCPMArtCount-1) return nil;
    return CCText84(@"Chọn ảnh hoặc GIF từ album cho từng nút. Chạm lại vào nút đã chọn để đổi ảnh hoặc khôi phục mặc định.");
}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)path {
    CCPMArtSlot slot=(CCPMArtSlot)path.section;
    if (path.row) {
        BOOL x=path.row==2;
        NSString *key=CCPMTransformKey(slot,x);
        NSDictionary *spec=@{@"title":CCText84(x?@"Vị trí ngang":@"Kích thước"),@"key":key,@"min":x?@(-40):@50,
            @"max":x?@40:@180,@"step":@1,@"unit":x?@" pt":@"%",@"decimals":@0,@"default":x?@0:@100};
        __weak typeof(self) weakSelf=self;
        return CCPMusicRangeCell(spec,CCNumber(_prefs[key],x?0:100,x?-40:50,x?40:180),^(double n){
            BOOL ok=CCMutate(^(NSMutableDictionary *p){p[key]=@(n);});
            CCPMButtonGallery *page=weakSelf;
            if(page) {page->_prefs=CCRead(); if(!ok)[page finish:CCText84(@"Không thể lưu lựa chọn")];}
        });
    }
    CCPMButtonCell *cell=[tableView dequeueReusableCellWithIdentifier:@"button" forIndexPath:path];
    [cell showSlot:(CCPMArtSlot)path.section token:CCPMArtToken(_prefs[CCPMArtKey((CCPMArtSlot)path.section)])];
    return cell;
}
- (void)choose {
    if (_busy || !self.viewIfLoaded.window) return;
    PHPickerConfiguration *config=[PHPickerConfiguration new];
    config.filter=PHPickerFilter.imagesFilter;
    config.selectionLimit=1;
    config.preferredAssetRepresentationMode=PHPickerConfigurationAssetRepresentationModeCurrent;
    PHPickerViewController *picker=[[PHPickerViewController alloc] initWithConfiguration:config];
    picker.delegate=self;
    [self presentViewController:picker animated:YES completion:nil];
}
- (void)setWorking:(BOOL)working {
    _busy=working;
    self.tableView.userInteractionEnabled=!working;
    if (working) {
        self.navigationItem.prompt=[NSString stringWithFormat:CCText84(@"Đang nhập ảnh cho nút %@"),nameForSlot(_slot)];
        self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
            target:self action:@selector(cancelImport)];
    } else {
        _progress=nil;
        self.navigationItem.prompt=nil;
        self.navigationItem.rightBarButtonItem=nil;
    }
}
- (void)cancelImport {
    ++_revision;
    [_progress cancel];
    [self setWorking:NO];
}
- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    if (_busy && (self.isMovingFromParentViewController || !self.navigationController)) [self cancelImport];
}
- (void)finish:(NSString *)failure {
    [self setWorking:NO];
    _prefs=CCRead();
    [self.tableView reloadData];
    if (!failure || !self.viewIfLoaded.window) return;
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:CCText84(@"Không thể đổi ảnh") message:failure
                                                        preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)save:(NSData *)replacement {
    CCPMArtSlot slot=_slot;
    NSString *original=_original;
    [self setWorking:YES];
    NSUInteger revision=++_revision;
    __weak typeof(self) weakSelf=self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
        BOOL ok=CCPMCommitButton(slot,original,replacement);
        dispatch_async(dispatch_get_main_queue(),^{
            CCPMButtonGallery *page=weakSelf;
            if (!page || revision!=page->_revision) return;
            [page finish:ok?nil:CCText84(@"Hãy kiểm tra dung lượng trống và thử chọn lại ảnh.")];
        });
    });
    self.navigationItem.rightBarButtonItem=nil;
}
- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    NSItemProvider *provider=results.firstObject.itemProvider;
    [picker dismissViewControllerAnimated:YES completion:^{
        if (!provider || !self.viewIfLoaded.window) return;
        [self setWorking:YES];
        NSUInteger revision=++self->_revision;
        __weak typeof(self) weakSelf=self;
        self->_progress=CCPMImportButton(provider,^(NSData *data,NSString *failure) {
            CCPMButtonGallery *page=weakSelf;
            if (!page || revision!=page->_revision) return;
            if (data) [page save:data];
            else [page finish:failure];
        });
    }];
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)path {
    [tableView deselectRowAtIndexPath:path animated:YES];
    if (_busy || self.presentedViewController) return;
    if(path.row) return;
    _slot=(CCPMArtSlot)path.section;
    _original=CCPMArtToken(_prefs[CCPMArtKey(_slot)]);
    if (!_original) { [self choose]; return; }
    UIAlertController *menu=[UIAlertController alertControllerWithTitle:nameForSlot(_slot) message:nil
                                                        preferredStyle:UIAlertControllerStyleActionSheet];
    [menu addAction:[UIAlertAction actionWithTitle:CCText84(@"Chọn từ Ảnh") style:UIAlertActionStyleDefault
                                          handler:^(UIAlertAction *a){ [self choose]; }]];
    [menu addAction:[UIAlertAction actionWithTitle:CCText84(@"Khôi phục mặc định") style:UIAlertActionStyleDestructive
                                          handler:^(UIAlertAction *a){ [self save:nil]; }]];
    [menu addAction:[UIAlertAction actionWithTitle:CCText84(@"Hủy") style:UIAlertActionStyleCancel handler:nil]];
    menu.popoverPresentationController.sourceView=tableView;
    menu.popoverPresentationController.sourceRect=[tableView rectForRowAtIndexPath:path];
    [self presentViewController:menu animated:YES completion:nil];
}
@end
