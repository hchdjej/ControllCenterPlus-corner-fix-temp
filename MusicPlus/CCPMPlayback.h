#pragma once
#import <UIKit/UIKit.h>

/// All updates are delivered on the main queue. Read elapsed at display time.
@interface CCPMPlayback : NSObject
@property(nonatomic,readonly,copy) NSString *trackSignature, *title, *artist, *album, *bundleIdentifier, *trackID;
@property(nonatomic,readonly,strong) UIImage *artwork;
@property(nonatomic,readonly) NSTimeInterval elapsed, duration;
@property(nonatomic,readonly) double bpm;
@property(nonatomic,readonly) BOOL playing, canSeek, liveStream;
@property(nonatomic,readonly) NSUInteger songRevision;
@property(nonatomic,copy) void (^onChange)(void);
@property(nonatomic,copy) void (^onHealthCheck)(void);
@property(nonatomic,copy) void (^onLyrics)(void);
@property(nonatomic,readonly) BOOL timedLyrics;
- (void)enableLyrics:(BOOL)enabled;
- (NSString *)lyricAt:(double)time;
- (void)start;
- (void)stop;
- (void)refresh;
- (void)captureChanged;
- (void)beginTransition;
- (void)endTransition;
- (void)previous;
- (void)next;
- (void)togglePlay;
- (void)seekTo:(NSTimeInterval)seconds;
- (void)openPlayer;
@end
