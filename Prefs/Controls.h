#pragma once
#import "CCPrefs.h"

NSBundle *ControllCenterPlusResources(void);
UILabel *ControllCenterPlusLabel(CGFloat size,UIFontWeight weight,UIColor *color);
UISwitch *ControllCenterPlusSwitch(NSString *title,BOOL on,void (^change)(BOOL));
UITableViewCell *ControllCenterPlusRow(NSDictionary *row,UIView *accessory);
UITableViewCell *ControllCenterPlusChoice(NSDictionary *row,NSInteger index,void (^change)(NSInteger));
UITableViewCell *ControllCenterPlusRange(NSDictionary *row,double value,void (^change)(double,BOOL),void (^edit)(void));
