#pragma once
#import <Foundation/Foundation.h>
@interface CCPMLyrics : NSObject
@property(nonatomic,copy,readonly) NSString *source;
@property(nonatomic,readonly) BOOL timed;
- (instancetype)initWithString:(NSString *)source;
- (NSString *)lineAt:(NSTimeInterval)seconds;
@end
