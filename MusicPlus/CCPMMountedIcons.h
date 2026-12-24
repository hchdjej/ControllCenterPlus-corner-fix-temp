#pragma once
#import <UIKit/UIKit.h>

// Read the glyphs of the modules the user has mounted in Control Center and
// reuse them when a transport button has no custom artwork. The scan only
// inspects the existing view tree; it never moves, hides or configures a
// system module. Returns YES when the cached set changed.
BOOL CCPMMountedIconsRefresh(UIView *panel);
UIImage *CCPMMountedIconForSlot(NSUInteger slot);
