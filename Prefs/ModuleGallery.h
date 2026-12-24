#pragma once
#import "ModuleGIF.h"
void CCGIFAddImport(UIViewController *owner,void (^finished)(NSArray<NSString *> *tokens));
UIViewController *CCGIFGallery(int slot,int mode,NSString *title);
NSString *CCGIFName(NSString *token);
