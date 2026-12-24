#import "CCPMCompatibility.h"
#import "CCPMLyricPolicy.h"
#import "CCPMMetadata.h"
#import <MediaPlayer/MediaPlayer.h>
#import <dlfcn.h>

void *CCPMRemoteSymbol(const char *symbol) {
    static void *handle;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        handle = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote",
                        RTLD_LAZY | RTLD_LOCAL);
    });
    return handle ? dlsym(handle, symbol) : NULL;
}

NSString *CCPMRemoteKey(NSString *symbol) {
    static NSMutableDictionary *keys;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ keys = [NSMutableDictionary dictionary]; });
    @synchronized(keys) {
        NSString *s = keys[symbol];
        if (!s) {
            CFStringRef *ptr = CCPMRemoteSymbol(symbol.UTF8String);
            s = (ptr && *ptr) ? (__bridge NSString *)*ptr : symbol;
            keys[symbol] = s;
        }
        return s;
    }
}

static NSString *text(id value) {
    if ([value isKindOfClass:NSNumber.class]) return [value stringValue];
    if (![value isKindOfClass:NSString.class]) return @"";
    return [value stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
}

static double number(id value, double fallback) {
    if (![value respondsToSelector:@selector(doubleValue)]) return fallback;
    double result = [value doubleValue];
    return isfinite(result) ? result : fallback;
}

static NSString *lyricsString(id value) {
    if ([value isKindOfClass:NSAttributedString.class]) value = [value string];
    if ([value isKindOfClass:NSString.class] && [value length]>CCPMMaxLyricUnits) return nil;
    if ([value isKindOfClass:NSData.class]) {
        if ([value length]>4*CCPMMaxLyricUnits) return nil;
        NSData *data = value;
        value = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
        if (![value length]) value = [[NSString alloc] initWithData:data encoding:NSUTF16StringEncoding];
    }
    return [value isKindOfClass:NSString.class] && [value length]<=CCPMMaxLyricUnits ? text(value) : nil;
}

static NSString *artworkTag(id data) {
    if (![data isKindOfClass:NSData.class]) return nil;
    NSUInteger n = [data length];
    uint32_t words[3];
    if (!CCPMSodaArtworkSample([data bytes], n, words)) return nil;
    return [NSString stringWithFormat:@"%lu-%08x%08x%08x", (unsigned long)n, words[0], words[1], words[2]];
}

// 0x22874, 0x229c8 and 0x22bf0 use separate searches for numeric,
// string-or-numeric and string fields. Never let a malformed alias hide
// a valid lower-priority one. Resolve both forms of MediaRemote keys.
typedef NS_ENUM(unsigned, CCPMFieldKind) {
    CCPMString, CCPMIdentifier, CCPMPersistentID, CCPMScalar, CCPMTimestamp, CCPMArtwork, CCPMLyricText,
};

static id field(NSDictionary *info, CCPMFieldKind kind, NSArray<NSString *> *keys) {
    id fallback = nil;
    for (NSString *name in keys) {
        NSString *key = name;
        for (;;) {
            id value = info[key];
            if (value && value != NSNull.null) {
                switch (kind) {
                    case CCPMString:
                    case CCPMIdentifier: {
                        if (kind == CCPMString && [value isKindOfClass:NSAttributedString.class]) value = [value string];
                        if (kind == CCPMString && ![value isKindOfClass:NSString.class]) break;
                        NSString *str = text(value);
                        if (str.length) return str;
                        break;
                    }
                    case CCPMPersistentID:
                        if ([value isKindOfClass:NSNumber.class]) return value;
                        break;
                    case CCPMTimestamp:
                        if ([value isKindOfClass:NSDate.class]) return value;
                        // fall through
                    case CCPMScalar:
                        if ([value isKindOfClass:NSNumber.class] && isfinite([value doubleValue])) return value;
                        if (!fallback && [value isKindOfClass:NSString.class]) {
                            NSScanner *scanner = [NSScanner scannerWithString:value];
                            double n = 0;
                            if ([scanner scanDouble:&n] && scanner.isAtEnd && isfinite(n)) fallback = @(n);
                        }
                        break;
                    case CCPMLyricText: {
                        NSString *words=lyricsString(value);
                        if (words.length) return words;
                        break;
                    }
                    case CCPMArtwork:
                        if ([value isKindOfClass:NSData.class] && [value length] > 16) return value;
                        if (!fallback && ([value isKindOfClass:UIImage.class] ||
                                          [value isKindOfClass:MPMediaItemArtwork.class])) fallback = value;
                        break;
                }
            }
            if (key != name || ![name hasPrefix:@"kMR"]) break;
            key = CCPMRemoteKey(name);
            if ([key isEqualToString:name]) break;
        }
    }
    return fallback;
}

static NSString *normalized(NSString *s) {
    // 0x25460: compare metadata with whitespace runs collapsed to one space.
    NSMutableArray *result = [NSMutableArray array];
    for (NSString *element in [s componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet]) {
        if (element.length) [result addObject:element];
    }
    return [result componentsJoinedByString:@" "];
}

@implementation CCPMMetadata
- (NSString *)stableSignatureWithDuration:(NSTimeInterval)duration {
    long long seconds = llround(duration);
    if ([_identifier hasPrefix:@"soda_"]) {
        return [NSString stringWithFormat:@"%@|%lld", _identifier, seconds];
    }
    if (!_title.length && !_artist.length && !_album.length) return @"";
    return [NSString stringWithFormat:@"%@|%@|%@|%lld", normalized(_title), normalized(_artist),
            normalized(_album), seconds];
}

+ (instancetype)metadata:(NSDictionary *)info bundle:(NSString *)fallback sodaFix:(BOOL)fix {
    return [self metadata:info bundle:fallback sodaFix:fix includeLyrics:NO];
}
+ (instancetype)metadata:(NSDictionary *)info bundle:(NSString *)fallback sodaFix:(BOOL)fix includeLyrics:(BOOL)lyrics {
    if (![info isKindOfClass:NSDictionary.class] || !info.count) return nil;
    CCPMMetadata *m = [self new];
    m.lyrics = lyrics ? (field(info, CCPMLyricText, @[MPMediaItemPropertyLyrics,@"kMRMediaRemoteNowPlayingInfoLyrics",
        @"kMRMediaRemoteNowPlayingInfoLyric",@"kMRMediaRemoteNowPlayingInfoLyricsData",
        @"kMRMediaRemoteNowPlayingInfoLyricData",@"lyrics",@"Lyrics",@"_lyrics",@"lyric",@"Lyric",@"_lyric",@"syncedLyrics",@"lrc"]) ?: @"") : @"";
    m.title = field(info, CCPMString, @[@"kMRMediaRemoteNowPlayingInfoTitle",MPMediaItemPropertyTitle,@"title",@"Title"]) ?: @"";
    m.artist = field(info, CCPMString, @[@"kMRMediaRemoteNowPlayingInfoArtist",MPMediaItemPropertyArtist,@"artist",@"Artist",
        @"kMRMediaRemoteNowPlayingInfoAlbumArtist",MPMediaItemPropertyAlbumArtist,@"albumArtist",@"author"]) ?: @"";
    m.album = field(info, CCPMString, @[@"kMRMediaRemoteNowPlayingInfoAlbum",MPMediaItemPropertyAlbumTitle,@"album",@"Album",@"albumTitle"]) ?: @"";
    m.bundle = field(info, CCPMString, @[@"kMRMediaRemoteNowPlayingApplicationBundleIdentifier",
        @"kMRMediaRemoteNowPlayingInfoBundleIdentifier",@"kMRMediaRemoteNowPlayingInfoPlayerBundleID",
        @"kMRMediaRemoteNowPlayingInfoClientBundleIdentifier",@"kMRMediaRemoteNowPlayingClientBundleIdentifier",
        @"clientBundleIdentifier",@"bundleIdentifier",@"BundleIdentifier",@"playerBundleIdentifier"]);
    if (!m.bundle.length) m.bundle = fallback;
    m.artwork = field(info, CCPMArtwork, @[@"kMRMediaRemoteNowPlayingInfoArtworkData",@"kMRMediaRemoteNowPlayingInfoArtwork",
        @"artworkData",@"ArtworkData",@"_artworkData",MPMediaItemPropertyArtwork,@"artwork"]);
    if ([m.artwork isKindOfClass:NSMutableData.class]) m.artwork = [m.artwork copy];
    m.duration = number(field(info,CCPMScalar,@[@"kMRMediaRemoteNowPlayingInfoDuration",MPMediaItemPropertyPlaybackDuration,
                                     @"duration",@"Duration",@"playbackDuration"]),0);
    if (m.duration < .1 || m.duration > 604800) m.duration = 0;
    m.bpm = number(field(info,CCPMScalar,@[@"kMRMediaRemoteNowPlayingInfoBeatsPerMinute",
        MPMediaItemPropertyBeatsPerMinute,@"beatsPerMinute",@"bpm",@"BPM"]),0);
    if (!(m.bpm>=30 && m.bpm<=300)) m.bpm=0;
    m.elapsed = number(field(info,CCPMScalar,@[@"kMRMediaRemoteNowPlayingInfoElapsedTime",MPNowPlayingInfoPropertyElapsedPlaybackTime,
                                    @"elapsedTime",@"ElapsedTime",@"elapsedPlaybackTime"]),-1);
    m.progress = number(field(info,CCPMScalar,@[MPNowPlayingInfoPropertyPlaybackProgress,
        @"kMRMediaRemoteNowPlayingInfoPlaybackProgress",@"playbackProgress"]),-1);
    NSNumber *live = field(info,CCPMScalar,@[MPNowPlayingInfoPropertyIsLiveStream,
        @"kMRMediaRemoteNowPlayingInfoIsLiveStream",@"isLiveStream"]);
    m.hasLiveFlag = live!=nil;
    m.live = live.boolValue;
    if (m.live) m.duration=0;
    m.contentID = field(info,CCPMIdentifier,@[MPNowPlayingInfoPropertyExternalContentIdentifier,
        @"kMRMediaRemoteNowPlayingInfoExternalContentIdentifier",@"externalContentIdentifier",
        @"kMRMediaRemoteNowPlayingInfoContentItemIdentifier",@"contentItemIdentifier",
        @"kMRMediaRemoteNowPlayingInfoItemIdentifier",@"itemIdentifier",@"trackID",@"trackId",MPMediaItemPropertyPersistentID])
        ?: @"";
    if ([m.contentID isEqual:@"0"]) m.contentID=@"";
    id ts = field(info,CCPMTimestamp,@[@"kMRMediaRemoteNowPlayingInfoTimestamp",@"timestamp"]);
    m.timestamp = CCPMStamp102([ts isKindOfClass:NSDate.class] ? [ts timeIntervalSinceReferenceDate] : number(ts,0));
    m.rate = number(field(info,CCPMScalar,@[@"kMRMediaRemoteNowPlayingInfoPlaybackRate",MPNowPlayingInfoPropertyPlaybackRate,@"playbackRate",@"PlaybackRate"]), NAN);
    if (fabs(m.rate) > 16) m.rate = NAN;
    if (!m.title.length && !m.artist.length && !m.album.length && !m.artwork && !m.duration &&
        !m.live && m.elapsed<0 && !(m.progress>=0 && m.progress<=1) && !isfinite(m.rate) &&
        !m.lyrics.length && !m.contentID.length) return nil;
    BOOL soda = fix && [m.bundle isEqualToString:@"com.soda.music"];
    // General and Soda key lists differ in the original (0xef238 / 0xef2c8).
    // A string trackID alone is only a UID for Soda. Numeric IDs can yield
    // pid: for any other player, even if an earlier alias was a string.
    if (soda) {
        NSString *uid = field(info, CCPMIdentifier, @[@"kMRMediaRemoteNowPlayingInfoContentItemIdentifier",
            @"kMRMediaRemoteNowPlayingInfoItemIdentifier",@"kMRMediaRemoteNowPlayingInfoUniqueIdentifier",
            @"contentItemIdentifier",@"itemIdentifier",@"uniqueIdentifier",@"_contentItemIdentifier",
            @"_itemIdentifier",@"trackID",@"_trackID"]);
        if (uid.length) m.identifier = [@"soda_uid:" stringByAppendingString:uid];
        else if (m.title.length) {
            NSString *title = normalized(m.title);
            NSString *tag = artworkTag(m.artwork);
            m.identifier = tag.length ? [NSString stringWithFormat:@"soda_meta:%@|%@",title,tag] :
                                       [@"soda_meta:" stringByAppendingString:title];
        } else m->_missingSodaIdentifier = YES;
    }
    if (!m.identifier.length) {
        NSNumber *pid = field(info, CCPMPersistentID, @[MPMediaItemPropertyPersistentID,
            @"kMRMediaRemoteNowPlayingInfoUniqueIdentifier",@"uniqueIdentifier",@"trackID",@"_trackID"]);
        if (pid && pid.unsignedLongLongValue) m.identifier = [NSString stringWithFormat:@"pid:%@",pid];
        else {
            NSString *uid = field(info, CCPMIdentifier, @[@"kMRMediaRemoteNowPlayingInfoContentItemIdentifier",
                @"kMRMediaRemoteNowPlayingInfoItemIdentifier",@"kMRMediaRemoteNowPlayingInfoUniqueIdentifier",
                @"contentItemIdentifier",@"itemIdentifier",@"uniqueIdentifier",@"_contentItemIdentifier",
                @"_itemIdentifier"]);
            if (!uid.length || [uid isEqual:@"0"]) uid=field(info,CCPMIdentifier,@[
                MPNowPlayingInfoPropertyExternalContentIdentifier,@"externalContentIdentifier",
                @"kMRMediaRemoteNowPlayingInfoExternalContentIdentifier",@"trackId"]);
            m.identifier = uid.length ? [@"uid:" stringByAppendingString:uid] :
                [NSString stringWithFormat:@"meta:%@|%@|%@",m.title,m.artist,m.album];
        }
    }
    return m;
}

static BOOL sameText(NSString *a,NSString *b) {
    return a.length && b.length && ([a isEqual:b] || [normalized(a) isEqual:normalized(b)]);
}
- (BOOL)mergeFrom:(CCPMMetadata *)prior sameApp:(BOOL)sameApp skipping:(BOOL)skipping {
    if (!prior || [_identifier hasPrefix:@"soda_"] || [prior.identifier hasPrefix:@"soda_"]) return NO;
    BOOL sameTitle=sameText(_title,prior.title), sameArtist=sameText(_artist,prior.artist);
    BOOL hasIDs=_contentID.length && prior.contentID.length;
    BOOL sameID=hasIDs ? [_contentID isEqual:prior.contentID] :
        (![_identifier hasPrefix:@"meta:"] && [_identifier isEqual:prior.identifier]);
    CCPMDelta102 d={
        .sameApp=sameApp, .skipping=skipping, .sameID=sameID, .conflictingID=hasIDs && !sameID,
        .sameTitle=sameTitle, .sameArtist=sameArtist, .hasTitle=_title.length>0,
        .conflictingText=(_title.length && prior.title.length && !sameTitle) ||
            (_artist.length && prior.artist.length && !sameArtist) ||
            (_album.length && prior.album.length && !sameText(_album,prior.album)),
        .conflictingDuration=_duration>.1 && prior.duration>.1 && fabs(_duration-prior.duration)>1.,
        .liveChanged=(_hasLiveFlag && _live!=prior.live) || (prior.live && _duration>.1)
    };
    if (!CCPMCanMerge102(d)) return NO;
    if (!_title.length) self.title=prior.title;
    if (!_artist.length) self.artist=prior.artist;
    if (!_album.length) self.album=prior.album;
    if (!_contentID.length) self.contentID=prior.contentID;
    if (!_hasLiveFlag) { self.live=prior.live; self.hasLiveFlag=prior.hasLiveFlag; }
    if (_live) self.duration=0;
    return YES;
}

- (UIImage *)image {
    if ([_artwork isKindOfClass:UIImage.class]) return _artwork;
    if ([_artwork isKindOfClass:NSData.class]) return [UIImage imageWithData:_artwork];
    if ([_artwork isKindOfClass:MPMediaItemArtwork.class])
        return [(MPMediaItemArtwork *)_artwork imageWithSize:CGSizeMake(400,400)];
    return nil;
}

- (NSString *)bridgeLyrics {
    CFStringRef domain = CFSTR("com.binglan.bl23lyricsbridge");
    CFPreferencesAppSynchronize(domain);
    NSArray *keys = @[@"TrackID",@"Lyrics",@"TS",@"Title",@"Artist"];
    // Fetch the five values together so a song change cannot splice the
    // previous TrackID onto the new song's lyrics between individual reads.
    NSDictionary *snapshot = CFBridgingRelease(CFPreferencesCopyMultiple((__bridge CFArrayRef)keys,
        domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost));
    return [self bridgeLyricsFromSnapshot:snapshot now:CFAbsoluteTimeGetCurrent()];
}

- (NSString *)bridgeLyricsFromSnapshot:(NSDictionary *)d now:(double)now {
    if (![d isKindOfClass:NSDictionary.class]) return nil;
    // The bridge payload is stricter than direct MediaRemote metadata.
    // 0x23094–0x232b8 accepts only strings, with an optional CFAbsoluteTime.
    NSString *tid = d[@"TrackID"], *words = d[@"Lyrics"];
    NSString *title = d[@"Title"], *artist = d[@"Artist"];
    NSNumber *ts = d[@"TS"];
    // A generated metadata key is local to this module. Only accept a
    // foreign key for it with a fresh timestamp and both matching labels.
    BOOL localOnly=[_identifier hasPrefix:@"meta2:"] && !_contentID.length;
    BOOL allowLabels=localOnly && [ts isKindOfClass:NSNumber.class] && ts.doubleValue>0 &&
        ![_identifier isEqual:tid];
    CCPMBridgeMatch match = {
        .hasTrackID = [tid isKindOfClass:NSString.class] && tid.length,
        .hasLyrics = [words isKindOfClass:NSString.class] && words.length,
        .localIDKnown = _identifier.length > 0 && !allowLabels,
        .sameID = [_identifier isEqual:tid] || (_contentID.length && [_contentID isEqual:tid] &&
                  [_title isEqual:title] && [_artist isEqual:artist] && _title.length && _artist.length),
        .sameNonemptyTitle = _title.length && [_title isEqual:title],
        .sameNonemptyArtist = _artist.length && [_artist isEqual:artist],
    };
    double stamp = [ts isKindOfClass:NSNumber.class] ? ts.doubleValue : 0;
    if (!CCPMBridgeAccepts(match, stamp, now)) return nil;
    return words.length<=CCPMMaxLyricUnits ? text(words) : nil;
}
@end
