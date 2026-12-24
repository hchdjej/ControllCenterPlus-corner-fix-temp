#import "MusicArtImport.h"
#import "Language84.h"

// The asset directory is the index, including the active GIF installed by 93.
// List only completed mpGIF files. The cover and compact renditions live separately.
@interface CCPMLibraryController94 : UITableViewController
@property(nonatomic,copy) NSArray<NSString *> *tokens;
@property(nonatomic,copy) void (^add)(void);
@property(nonatomic,copy) NSString *current;
@end
@implementation CCPMLibraryController94
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title=CCText84(@"Thư viện GIF");
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(addGIF)];
    self.current=CCPMArtToken(CCRead()[CCPMCornerAsset]);
    self.tableView.rowHeight=66;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
        NSURL *dir=CCPMCornerURL(NSUUID.UUID.UUIDString).URLByDeletingLastPathComponent;
        NSArray *urls=[NSFileManager.defaultManager contentsOfDirectoryAtURL:dir includingPropertiesForKeys:@[NSURLContentModificationDateKey] options:NSDirectoryEnumerationSkipsHiddenFiles error:nil];
        NSMutableDictionary *dates=[NSMutableDictionary dictionary];
        for (NSURL *url in urls) {
            if (![url.pathExtension isEqual:@"mpgif"]) continue;
            NSString *token=CCPMArtToken(url.URLByDeletingPathExtension.lastPathComponent);
            NSDate *date=nil;
            if (token && [url getResourceValue:&date forKey:NSURLContentModificationDateKey error:nil] && date) dates[token]=date;
        }
        NSArray *keys=[dates keysSortedByValueUsingComparator:^NSComparisonResult(NSDate *a,NSDate *b){return [b compare:a];}];
        dispatch_async(dispatch_get_main_queue(),^{self.tokens=keys;[self.tableView reloadData];});
    });
}
- (void)addGIF {
    void (^action)(void)=self.add;
    [self.navigationController popViewControllerAnimated:NO];
    dispatch_async(dispatch_get_main_queue(),action);
}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.tokens.count+1; }
- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    UIListContentConfiguration *cfg=[UIListContentConfiguration cellConfiguration];
    if(!ip.row) {
        cfg.text=CCText84(@"Nhập GIF mới"); cfg.textProperties.color=UIColor.systemBlueColor;
        cfg.image=[UIImage systemImageNamed:@"plus.circle.fill"];cell.contentConfiguration=cfg;return cell;
    }
    NSString *key=self.tokens[ip.row-1];
    NSString *name=[NSString stringWithContentsOfURL:[CCPMCornerURL(key) URLByAppendingPathExtension:@"txt"] encoding:NSUTF8StringEncoding error:nil];
    cfg.text=name.length?name:[NSString stringWithFormat:@"GIF · %@",[key substringToIndex:6]];
    cfg.image=[UIImage systemImageNamed:@"photo"];
    cfg.imageProperties.maximumSize=CGSizeMake(52,52);cell.contentConfiguration=cfg;
    cell.accessoryType=[self.current isEqual:key]?UITableViewCellAccessoryCheckmark:UITableViewCellAccessoryNone;
    __weak UITableViewCell *weakCell=cell;
    [CCPMButtonArt loadPoster94:key completion:^(CCPMButtonArt *art){
        if (!weakCell || !art) return;
        cfg.image=art.poster;weakCell.contentConfiguration=cfg;
    }];
    return cell;
}
- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    if (!ip.row) { [self addGIF];return; }
    NSString *key=self.tokens[ip.row-1];
    if ([NSFileManager.defaultManager isReadableFileAtPath:CCPMCornerURL(key).path] &&
        ([key isEqual:self.current] || CCMutate(^(NSMutableDictionary *p){p[CCPMCornerAsset]=key;}))) {
        self.current=key;[tv reloadData];[self.navigationController popViewControllerAnimated:YES];
    } else self.navigationItem.prompt=CCText84(@"Không thể lưu lựa chọn");
}
@end
UIViewController *CCPMLibrary94(void (^add)(void)) {
    CCPMLibraryController94 *page=[[CCPMLibraryController94 alloc] initWithStyle:UITableViewStyleInsetGrouped];
    page.add=add;return page;
}
