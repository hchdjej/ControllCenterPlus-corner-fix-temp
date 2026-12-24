#pragma once
#import "Controls.h"
#import "ConnectionTile.h"

@interface CCPConnectionEditor : UITableViewCell
@property(nonatomic,copy) void (^saveOrder)(NSString *order);
@property(nonatomic,copy) void (^resetLayout)(void);
@property(nonatomic,copy) void (^showAll114)(void);
- (void)configure:(NSDictionary *)settings;
@end
UITableViewCell *CCPSizeCell(int index,NSInteger mode,void (^change)(NSInteger value));

