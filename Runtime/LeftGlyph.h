#pragma once
#import "Runtime.h"
#import "ModuleGIFLeft.h"
// Collect the two regions before changing either one. Live package children
// are isolated from captions. A flat image may belong to both lists.
BOOL CCPWideGlyphs(UIView *host,UIView *button,NSArray<CALayer *> *known,
                   NSMutableArray<CALayer *> *chosen,CGRect *anchor,
                   NSMutableArray<CALayer *> *badges,CCGIFBox *mark,BOOL catalog);
BOOL CCPWideMasks(CALayer *host,NSArray<CALayer *> *left,NSArray<CALayer *> *right,
                  NSMapTable<CALayer *,CALayer *> *owned,BOOL install);
