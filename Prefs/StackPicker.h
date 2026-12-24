#import "Controls.h"
#import "StackOptions.h"

NSString *CCPDisplayModule(NSString *key);
void CCPFetchModules(void (^ready)(void));

@interface CCPStackPicker : UITableViewController
- (void)prepareForRow:(int)row;
@end
NSArray *CCPCatalogKeys(void);
NSString *CCPCatalogID(NSString *key);
NSString *CCPSizeNote(NSString *key,NSDictionary *options);

NSArray<NSNumber *> *CCPExtraSlots114(NSDictionary *settings,BOOL video);
NSArray *CCPGIFModules(NSArray *base,NSDictionary *settings);

NSArray *CCPVideoModules112(NSArray *base,NSDictionary *settings);
