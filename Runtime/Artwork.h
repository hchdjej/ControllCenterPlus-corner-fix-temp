#pragma once
#import <UIKit/UIKit.h>

uint64_t CCArtworkRevision119(void);
void CCWarmArtwork119(NSString *folder,uint64_t revision);
NSDictionary *CCArtworkContents119(NSString *folder,uint64_t revision);
NSString *CCPackedPackage(NSDictionary *archive,NSString *relative);
UIImage *CCPackedImage(NSDictionary *archive,NSString *filename,CGFloat scale);
BOOL CCIsArtworkCache(NSString *path);
void CCResetArtwork(void);
