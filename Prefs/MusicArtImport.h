#pragma once
#import "MusicArt.h"

// The item provider owns its temporary file only until its callback returns.
NSProgress *CCGIFImportModule(NSItemProvider *provider,void (^completion)(NSData *data,NSString *failure));
NSProgress *CCPMImportButton(NSItemProvider *provider, void (^completion)(NSData *data, NSString *failure));
BOOL CCPMCommitButton(CCPMArtSlot slot, NSString *expectedToken, NSData *replacement);
NSProgress *CCPMImportCorner(NSItemProvider *provider, void (^completion)(NSData *data,NSString *failure));
BOOL CCPMCommitCorner(NSString *expectedToken,NSData *replacement);

NSProgress *CCPMImportCover94(NSItemProvider *provider,void (^completion)(NSData *,NSString *));
BOOL CCPMCommitCover94(NSString *expectedToken,NSData *replacement);
UIViewController *CCPMLibrary94(void (^add)(void));
