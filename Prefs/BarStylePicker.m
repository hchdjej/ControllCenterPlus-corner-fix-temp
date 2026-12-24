#import "Language84.h"
#import "BarStylePicker.h"
#import "MusicBars.h"

@interface CCPMBarStylePicker : UITableViewController
@property(nonatomic,copy) NSArray<NSString *> *names;
@property(nonatomic,copy) BOOL (^commitStyle)(NSUInteger);
@property(nonatomic) NSUInteger current;
@end
@implementation CCPMBarStylePicker
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title=CCText84(@"Kiểu Thanh Nhạc");
    self.tableView.estimatedRowHeight=44;
    self.tableView.rowHeight=UITableViewAutomaticDimension;
}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {return self.names.count;}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)ip {
    static NSString *const identifier=@"CCPMStyle";
    UITableViewCell *cell=[tableView dequeueReusableCellWithIdentifier:identifier];
    if (!cell) cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:identifier];
    UIListContentConfiguration *c=[UIListContentConfiguration cellConfiguration];
    c.text=self.names[ip.row];
    c.textProperties.numberOfLines=0;
    c.textProperties.font=[UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    c.textProperties.adjustsFontForContentSizeCategory=YES;
    cell.contentConfiguration=c;
    BOOL selected=(NSUInteger)ip.row==self.current;
    cell.accessoryType=selected?UITableViewCellAccessoryCheckmark:UITableViewCellAccessoryNone;
    cell.accessibilityTraits=UIAccessibilityTraitButton|(selected?UIAccessibilityTraitSelected:0);
    cell.accessibilityLabel=self.names[ip.row];
    return cell;
}
- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    if(self.navigationController.topViewController!=self || self.navigationController.transitionCoordinator)return;
    NSUInteger index=(NSUInteger)ip.row;
    if(index>=self.names.count || !self.commitStyle)return;
    if(index!=self.current && !self.commitStyle(index)){
        UIAlertController *a=[UIAlertController alertControllerWithTitle:CCText84(@"Không thể lưu lựa chọn") message:CCText84(@"Kiểm tra quyền ghi cài đặt rồi thử lại.") preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:CCText84(@"Đóng") style:UIAlertActionStyleCancel handler:nil]];
        [self presentViewController:a animated:YES completion:nil];return;
    }
    self.current=index;
    [self.navigationController popViewControllerAnimated:YES];
}
@end

UIViewController *CCPMStylePicker(NSArray<NSString *> *titles,NSUInteger selected,BOOL (^commit)(NSUInteger)) {
    if(titles.count!=MBModeCount)return nil;
    CCPMBarStylePicker *p=[[CCPMBarStylePicker alloc] initWithStyle:UITableViewStyleInsetGrouped];
    p.names=titles;p.current=selected;p.commitStyle=commit;
    return p;
}
