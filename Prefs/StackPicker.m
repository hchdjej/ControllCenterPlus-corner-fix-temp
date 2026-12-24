#import "Language84.h"
#import "StackPicker.h"

@implementation CCPStackPicker {
    int _row;
    NSUInteger _generation;
    NSArray *_order,*_sections;
    NSDictionary *_options;
}
- (void)prepareForRow:(int)row {
    _row=row;
    self.title=[NSString stringWithFormat:CCText84(@"Chọn mô-đun • Hàng %d"),row+1];
    self.navigationItem.largeTitleDisplayMode=UINavigationItemLargeTitleDisplayModeNever;
}
static NSArray *resolvedOrder(NSDictionary *options) {
    NSArray *raw=CCPStackRead(options);
    return @[CCPCatalogID(raw[0]),CCPCatalogID(raw[1]),CCPCatalogID(raw[2])];
}
- (void)updateRows {
    _options=CCRead();
    _order=resolvedOrder(_options);
    NSMutableArray *available=[NSMutableArray array],*separate=[NSMutableArray array];
    for (NSString *key in CCPCatalogKeys()) {
        NSMutableArray *list=CCPSizeNote(key,_options)?separate:available;
        [list addObject:key];
    }
    _sections=separate.count?@[available,separate]:@[available];
    [self.tableView reloadData];
    NSUInteger index=[available indexOfObject:_order[_row]];
    if (index!=NSNotFound)
        [self.tableView scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:index inSection:0]
                              atScrollPosition:UITableViewScrollPositionNone animated:NO];
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    NSUInteger request=++_generation;
    __weak typeof(self) weakSelf=self;
    CCPFetchModules(^{
        typeof(self) page=weakSelf;
        if (page && page->_generation==request) [page updateRows];
    });
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)table { return _sections.count; }
- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    return [_sections[section] count];
}
- (NSString *)tableView:(UITableView *)table titleForHeaderInSection:(NSInteger)section {
    return section?CCText84(@"Bố cục riêng"):CCText84(@"Mô-đun hệ thống");
}
- (NSString *)tableView:(UITableView *)table titleForFooterInSection:(NSInteger)section {
    return section?nil:CCText84(@"Chọn một nút đã có trong nhóm để đổi chỗ hai hàng. Không cần bật 2×1 cho từng nút.");
}
- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    UITableViewCell *cell=[table dequeueReusableCellWithIdentifier:@"module"];
    if (!cell) cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"module"];
    NSString *key=_sections[path.section][path.row];
    NSUInteger slot=[_order indexOfObject:key];
    UIListContentConfiguration *text=path.section?[UIListContentConfiguration subtitleCellConfiguration]:
        [UIListContentConfiguration valueCellConfiguration];
    text.text=CCPDisplayModule(key);
    text.textProperties.numberOfLines=0;
    if (path.section) {
        text.secondaryText=CCPSizeNote(key,_options);
        text.secondaryTextProperties.numberOfLines=0;
        text.textProperties.color=UIColor.secondaryLabelColor;
    } else if (slot!=NSNotFound && slot!=(NSUInteger)_row)
        text.secondaryText=[NSString stringWithFormat:CCText84(@"Hàng %lu"),(unsigned long)slot+1];
    cell.contentConfiguration=text;
    BOOL selected=slot==(NSUInteger)_row;
    cell.selectionStyle=path.section?UITableViewCellSelectionStyleNone:UITableViewCellSelectionStyleDefault;
    cell.accessoryType=selected?UITableViewCellAccessoryCheckmark:UITableViewCellAccessoryNone;
    cell.accessibilityTraits=(path.section?UIAccessibilityTraitNotEnabled:UIAccessibilityTraitButton) |
        (selected?UIAccessibilityTraitSelected:0);
    return cell;
}
- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    [table deselectRowAtIndexPath:path animated:YES];
    if (path.section || self.navigationController.topViewController!=self || path.row>=(NSInteger)[_sections[0] count]) return;
    NSString *item=_sections[0][path.row];
    if ([_order[_row] isEqual:item]) {
        [self.navigationController popViewControllerAnimated:YES];
        return;
    }
    BOOL ok=CCMutate(^(NSMutableDictionary *options) {
        NSArray *order=resolvedOrder(options),*stored=CCPStackRead(options);
        NSUInteger previous=[order indexOfObject:item];
        for (int row=0;row<CCPStackRows;row++) {
            int source=CCPChoiceSource(row,self->_row,previous==NSNotFound?-1:(int)previous);
            options[CCPStackKey(row)]=source<0?item:stored[source];
        }
    });
    if (ok && [resolvedOrder(CCRead())[_row] isEqual:item]) {
        [self.navigationController popViewControllerAnimated:YES];
        return;
    }
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:CCText84(@"Không thể lưu mô-đun")
        message:CCText84(@"Kiểm tra quyền ghi cài đặt rồi thử lại.") preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}
@end
