// Optional Foundation/MediaPlayer smoke test for an actual iOS runtime.
// No hook libraries are loaded. No songs, settings or files are changed.
#import "CCPMMetadata.h"
#import "CCPMLyrics.h"
// Adapted from the supplied R6 fixtures. Link CCPMMetadata.m and CCPMLyrics.m with UIKit, Foundation, MediaPlayer.
#import <stdio.h>

#define VERIFY(x) do { if (!(x)) { fprintf(stderr, "Failed at line %d: %s\n", __LINE__, #x); return 1; } } while (0)
int main(void) {
    @autoreleasepool {
        NSDictionary *input = @{@"Title": @" Song  A ", @"Artist": @"A", @"album": @"B",
                                @"Duration": @180.25, @"trackID": @20, @"ElapsedTime": @17,
                                @"lyrics": [@"one\n two" dataUsingEncoding:NSUTF8StringEncoding]};
        CCPMMetadata *a = [CCPMMetadata metadata:input bundle:@"com.apple.Music" sodaFix:YES includeLyrics:YES];
        VERIFY([a.identifier isEqual:@"pid:20"]);
        CCPMMetadata *hidden = [CCPMMetadata metadata:input bundle:@"com.apple.Music" sodaFix:YES includeLyrics:NO];
        VERIFY(!hidden.lyrics.length && [a.identifier isEqual:hidden.identifier]);
        NSMutableData *mutableArt = [NSMutableData dataWithLength:128];
        CCPMMetadata *frozen = [CCPMMetadata metadata:@{@"artworkData":mutableArt} bundle:@"" sodaFix:NO includeLyrics:YES];
        mutableArt.length = 0;
        VERIFY([frozen.artwork length] == 128);
        VERIFY([CCPMMetadata metadata:@{@"artwork":@123} bundle:@"" sodaFix:NO includeLyrics:YES] == nil);
        VERIFY([[a stableSignatureWithDuration:a.duration] isEqual:@"Song A|A|B|180"]);
        VERIFY(a.elapsed==17 && a.duration==180.25);
        CCPMLyrics *words = [[CCPMLyrics alloc] initWithString:a.lyrics];
        VERIFY([[words lineAt:0] isEqual:@"one two"]);
        CCPMLyrics *line = [[CCPMLyrics alloc] initWithString:@"   Nhạc  Việt   "];
        VERIFY([[line lineAt:0] isEqual:@"Nhạc  Việt"]);
        CCPMLyrics *multi = [[CCPMLyrics alloc] initWithString:@"[Chorus]\r\n\r\n Nhạc  Việt  "];
        VERIFY([[multi lineAt:2] isEqual:@"[Chorus] Nhạc  Việt"]);
        CCPMLyrics *lrc = [[CCPMLyrics alloc] initWithString:@"[offset:+100]\n[00:00.50][00:11.00]A\n[00:04.50]B"];
        VERIFY([[lrc lineAt:.39] isEqual:@""]);
        VERIFY([[lrc lineAt:.4] isEqual:@"A"]);
        VERIFY([[lrc lineAt:5] isEqual:@"B"]);
        VERIFY([[lrc lineAt:11] isEqual:@"A"]);
        NSMutableDictionary *song = [input mutableCopy];
        song[@"trackID"] = @21;
        song[@"Title"] = @"Song A";
        CCPMMetadata *b = [CCPMMetadata metadata:song bundle:@"com.apple.Music" sodaFix:YES includeLyrics:YES];
        VERIFY(![a.identifier isEqual:b.identifier]);
        VERIFY([[a stableSignatureWithDuration:a.duration] isEqual:[b stableSignatureWithDuration:b.duration]]);
        song[@"Artist"] = @"Different artist";
        CCPMMetadata *c = [CCPMMetadata metadata:song bundle:@"com.apple.Music" sodaFix:YES includeLyrics:YES];
        VERIFY(![[a stableSignatureWithDuration:a.duration] isEqual:[c stableSignatureWithDuration:c.duration]]);
        CCPMMetadata *soda = [CCPMMetadata metadata:song bundle:@"com.soda.music" sodaFix:YES includeLyrics:YES];
        VERIFY([soda.identifier isEqual:@"soda_uid:21"]);
        VERIFY([[soda stableSignatureWithDuration:180] isEqual:@"soda_uid:21|180"]);
        // MediaRemote can send several aliases at once. Reject wrong types
        // without suppressing later fields of the expected type.
        NSDictionary *aliases = @{@"kMRMediaRemoteNowPlayingInfoTitle":@12, @"Title":@"Song   A",
            @"kMRMediaRemoteNowPlayingInfoDuration":@"invalid", @"Duration":@183,
            @"kMRMediaRemoteNowPlayingInfoUniqueIdentifier":@"transient", @"trackID":@42,
            @"lyrics":@23, @"Lyric":[[NSAttributedString alloc] initWithString:@"real lyric"]};
        CCPMMetadata *typed = [CCPMMetadata metadata:aliases bundle:@"" sodaFix:NO includeLyrics:YES];
        VERIFY([typed.title isEqual:@"Song   A"] && typed.duration == 183);
        VERIFY([typed.identifier isEqual:@"pid:42"] && [typed.lyrics isEqual:@"real lyric"]);
        NSDictionary *stringTrack = @{@"title":@"Song", @"trackID":@"abc"};
        VERIFY([[[CCPMMetadata metadata:stringTrack bundle:@"" sodaFix:YES includeLyrics:YES] identifier] hasPrefix:@"meta:"]);
        VERIFY([[[CCPMMetadata metadata:stringTrack bundle:@"com.soda.music" sodaFix:YES includeLyrics:YES] identifier]
                 isEqual:@"soda_uid:abc"]);
        uint8_t bytes[17];
        for (uint8_t i=0;i<sizeof(bytes);i++) bytes[i]=i;
        NSDictionary *sodaCover = @{@"title":@"Song  \n A", @"artworkData":[NSData dataWithBytes:bytes length:16],
                                    @"ArtworkData":[NSData dataWithBytes:bytes length:17]};
        CCPMMetadata *tagged = [CCPMMetadata metadata:sodaCover bundle:@"com.soda.music" sodaFix:YES includeLyrics:YES];
        VERIFY([tagged.identifier isEqual:@"soda_meta:Song A|17-030201000b0a0908100f0e0d"]);
        CCPMMetadata *partial = [CCPMMetadata metadata:@{@"artist":@"Singer"} bundle:@"com.soda.music" sodaFix:YES includeLyrics:YES];
        VERIFY(partial.missingSodaIdentifier && ![partial.identifier hasPrefix:@"soda_"]);
        NSDictionary *encoded = @{@"Title":@"X", @"lyrics":[@"Nhạc" dataUsingEncoding:NSUTF16StringEncoding]};
        CCPMMetadata *utf16 = [CCPMMetadata metadata:encoded bundle:@"" sodaFix:YES includeLyrics:YES];
        VERIFY([utf16.lyrics isEqual:@"Nhạc"]);

        // Exercise bridge matching without modifying any preferences.
        NSMutableDictionary *bridge = [@{@"TrackID":@"pid:20", @"Lyrics":@"  lời  ",
                                         @"Title":@"Song  A", @"Artist":@"A", @"TS":@100} mutableCopy];
        VERIFY([[a bridgeLyricsFromSnapshot:bridge now:130] isEqual:@"lời"]);
        VERIFY(![a bridgeLyricsFromSnapshot:bridge now:130.001]);
        VERIFY(![a bridgeLyricsFromSnapshot:bridge now:97.999]);
        VERIFY([[a bridgeLyricsFromSnapshot:bridge now:98] isEqual:@"lời"]);
        bridge[@"TrackID"] = @"pid:21";
        VERIFY(![a bridgeLyricsFromSnapshot:bridge now:105]);
        a.identifier = @"";
        VERIFY([[a bridgeLyricsFromSnapshot:bridge now:105] isEqual:@"lời"]);
        bridge[@"Artist"] = @"Other artist";
        VERIFY(![a bridgeLyricsFromSnapshot:bridge now:105]);
        bridge[@"Artist"] = @"A";
        bridge[@"TrackID"] = @21;
        VERIFY(![a bridgeLyricsFromSnapshot:bridge now:105]);
        bridge[@"TrackID"] = @"pid:21";
        bridge[@"Lyrics"] = @123;
        VERIFY(![a bridgeLyricsFromSnapshot:bridge now:105]);
        VERIFY([CCPMMetadata metadata:@{} bundle:@"" sodaFix:NO includeLyrics:YES] == nil);
        NSDictionary *stream=@{@"title":@"Radio", @"isLiveStream":@YES, @"duration":@86400,
            @"albumArtist":@"Station", @"timestamp":@1776307211000, @"syncedLyrics":@"[00:01]Test"};
        CCPMMetadata *radio=[CCPMMetadata metadata:stream bundle:@"radio" sodaFix:YES includeLyrics:YES];
        VERIFY(radio.live && radio.duration==0 && radio.timestamp==798000011);
        VERIFY([radio.artist isEqual:@"Station"] && [radio.lyrics isEqual:@"[00:01]Test"]);
        NSDictionary *episode=@{@"externalContentIdentifier":@"ep1", @"playbackDuration":@250, @"playbackProgress":@.5};
        CCPMMetadata *pod=[CCPMMetadata metadata:episode bundle:@"pod" sodaFix:YES];
        VERIFY([pod.contentID isEqual:@"ep1"] && pod.duration==250 && pod.progress==.5);
        CCPMMetadata *delta=[CCPMMetadata metadata:@{@"elapsedPlaybackTime":@17} bundle:@"pod" sodaFix:YES];
        VERIFY(delta.elapsed==17 && [delta mergeFrom:pod sameApp:YES skipping:NO]);
        VERIFY([delta.contentID isEqual:@"ep1"]);
        CCPMLyrics *check=[[CCPMLyrics alloc] initWithString:@"[00:02.00]Sau\n[00:00.01]Đầu 🎼\n[00:02.00]Cuối\n[00:03]"];
        VERIFY(check.timed);
        VERIFY([[check lineAt:2] isEqual:@"Cuối"]);
        VERIFY([[check lineAt:.01] isEqual:@"Đầu 🎼"]);
        VERIFY([[check lineAt:3] isEqual:@""]);
        puts("PASS MusicPlus metadata, LRC, UTF and bridge snapshots");
    }
    return 0;
}
