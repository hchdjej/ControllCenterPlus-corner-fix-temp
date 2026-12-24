#pragma once
#import <UIKit/UIKit.h>
#import "MusicExpanded.h"

// Created only for the expanded sheet. The system volume control should
// never live in a hidden compact module and suppress the regular volume HUD.
@interface CCPMOutputs : UIView
@property(nonatomic,readonly) BOOL selecting;
@property(nonatomic,copy) void (^onSelectionEnd)(void);
- (void)showBackground:(BOOL)visible;
- (void)arrange:(CCPMExpanded)layout;
@end

@interface CCPMSourceBadge : UIImageView
- (void)setSource:(NSString *)identifier;
@end
