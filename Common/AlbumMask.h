#pragma once
#import "MusicArt.h"
static inline NSURL *CCPMMaskURL(NSString *token) {
    if (!CCPMArtToken(token)) return nil;
    NSURL *dir=[CCPMArtFolder().URLByDeletingLastPathComponent URLByAppendingPathComponent:@"Masks" isDirectory:YES];
    return [dir URLByAppendingPathComponent:[token stringByAppendingPathExtension:@"png"]];
}
