#import "VideoImport.h"
#import "CCPMFramePolicy.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <AVFoundation/AVFoundation.h>
#import "VideoImage.h"
#import "VideoSplitCache113.h"
#import "VideoPlan.h"

NSString *CCVTitle(NSString *name,BOOL movie) {
    if (![name isKindOfClass:NSString.class]) return nil;
    NSString *trim=[name stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (!trim.length || [trim hasPrefix:@"."] || [trim containsString:@"/"] ||
        [trim rangeOfCharacterFromSet:NSCharacterSet.controlCharacterSet].location!=NSNotFound) return nil;
    if ([@[@"mp4",@"mov",@"jpeg",@"jpg",@"png",@"heic",@"m4v",@"webp"] containsObject:trim.pathExtension.lowercaseString])
        trim=trim.stringByDeletingPathExtension;
    if (trim.length>80) trim=[trim substringWithRange:[trim rangeOfComposedCharacterSequencesForRange:NSMakeRange(0,80)]];
    return trim.length?[trim stringByAppendingPathExtension:movie?@"mp4":@"jpg"]:nil;
}
// Repair interrupted transactions only inside our own Backgrounds directory.
// Deletions are restored when still referenced. Never remove an unknown folder.
static void repairTemporary(NSFileManager *fm,NSString *key,NSDictionary *prefs,BOOL music) {
    BOOL deleting=[key hasPrefix:@".delete-"];
    if (!deleting && ![key hasPrefix:@".import-"]) return;
    NSString *token=CCVID([key substringFromIndex:8]);
    if (!token) return;
    NSString *temp=[CCPMediaRoot(music) stringByAppendingPathComponent:key];
    NSDictionary *attrs=[fm attributesOfItemAtPath:temp error:nil];
    NSDate *modified=attrs.fileModificationDate;
    if (![attrs.fileType isEqual:NSFileTypeDirectory] || !modified) return;
    NSString *dest=CCPMediaDirectory(music,token);
    if ([fm fileExistsAtPath:dest]) return;
    for (int slot=0;slot<(music ? 1 : CCVCount);slot++) if ([prefs[CCPMediaKey(music,slot)] isEqual:token]) {
        if (deleting && [modified timeIntervalSinceNow]<-60 &&
            [fm isReadableFileAtPath:CCVURL(temp,@"info.plist").path])
            [fm moveItemAtPath:temp toPath:dest error:nil];
        return;
    }
    if ([modified timeIntervalSinceNow]>-86400.) return;
    NSArray *files=[fm contentsOfDirectoryAtPath:temp error:nil];
    if (!files) return;
    for (NSString *part in files) {
        if (![@[@"poster.jpg",@"thumb.jpg",@"clip.mp4",@"light.mp4",@"info.plist",CCVTileName,CCVTileWork,CCVSmall113,CCVWide113,CCVWork113,CCVPreviousTile,CCVLegacyTile,@".tile-v31-work.mp4",@".tile-v85-work.mp4"] containsObject:part] &&
            ![part hasPrefix:@"source."]) return;
        NSDictionary *a=[fm attributesOfItemAtPath:[temp stringByAppendingPathComponent:part] error:nil];
        if (![a.fileType isEqual:NSFileTypeRegular] || !a.fileModificationDate ||
            [a.fileModificationDate timeIntervalSinceNow]>-86400.) return;
    }
    [fm removeItemAtPath:temp error:nil];
}
NSArray *CCVLibrary(BOOL music) {
    NSFileManager *fm=NSFileManager.defaultManager;
    NSMutableArray *items=[NSMutableArray array];
    NSDictionary *prefs=CCRead();
    for (NSString *key in [fm contentsOfDirectoryAtPath:CCPMediaRoot(music) error:nil])
        if ([key hasPrefix:@"."]) repairTemporary(fm,key,prefs,music);
    for (NSString *key in [fm contentsOfDirectoryAtPath:CCPMediaRoot(music) error:nil]) {
        NSString *dir=CCPMediaDirectory(music,key);
        if (!dir || ![[fm attributesOfItemAtPath:dir error:nil].fileType isEqual:NSFileTypeDirectory]) continue;
        NSDictionary *info=[NSDictionary dictionaryWithContentsOfURL:CCVURL(dir,@"info.plist")];
        if (![info[@"title"] isKindOfClass:NSString.class] || ![info[@"time"] isKindOfClass:NSNumber.class] ||
            ![info[@"movie"] isKindOfClass:NSNumber.class] || ![fm isReadableFileAtPath:CCVURL(dir,@"poster.jpg").path]) continue;
        NSMutableDictionary *entry=[info mutableCopy]; entry[@"id"]=key;
        if ([info[@"movie"] boolValue]) {
            NSString *path=CCVURL(dir,@"clip.mp4").path;
            NSDictionary *a=[fm attributesOfItemAtPath:path error:nil];
            if (![a.fileType isEqual:NSFileTypeRegular] || !a.fileSize || ![fm isReadableFileAtPath:path])
                entry[@"missing"]=@YES;
        }
        [items addObject:entry];
    }
    [items sortUsingDescriptors:@[[NSSortDescriptor sortDescriptorWithKey:@"time" ascending:NO]]];
    return [items copy];
}
// All output stays in the staging directory until both JPEGs are complete.
static BOOL writeJPEG(id pixels,NSURL *url,CGFloat quality) {
    if (!pixels || !url.isFileURL) return NO;
    CGImageDestinationRef dest=CGImageDestinationCreateWithURL((__bridge CFURLRef)url,
        CFSTR("public.jpeg"),1,NULL);
    if (!dest) return NO;
    NSDictionary *opts=@{(__bridge NSString *)kCGImageDestinationLossyCompressionQuality:@(quality)};
    CGImageDestinationAddImage(dest,(__bridge CGImageRef)pixels,(__bridge CFDictionaryRef)opts);
    BOOL result=CGImageDestinationFinalize(dest);
    CFRelease(dest);
    return result;
}
// Only the video track is copied. The output is silent even if another
// component changes its player's volume. Rotate into the actual display size.
static AVAssetExportSession *converter(NSURL *input,NSURL *output,BOOL compact,BOOL light,BOOL music,unsigned columns) {
    AVURLAsset *asset=[AVURLAsset URLAssetWithURL:input options:nil];
    AVAssetTrack *track=[asset tracksWithMediaType:AVMediaTypeVideo].firstObject;
    if (!track || !CMTIME_IS_NUMERIC(track.timeRange.duration) || CMTimeGetSeconds(track.timeRange.duration)<=0) return nil;
    AVMutableComposition *composition=[AVMutableComposition composition];
    AVMutableCompositionTrack *dst=[composition addMutableTrackWithMediaType:AVMediaTypeVideo preferredTrackID:kCMPersistentTrackID_Invalid];
    if (![dst insertTimeRange:track.timeRange ofTrack:track atTime:kCMTimeZero error:nil]) return nil;
    CGAffineTransform orientation=track.preferredTransform;
    CGRect b=CGRectApplyAffineTransform((CGRect){CGPointZero,track.naturalSize},orientation);
    CGFloat w=CGRectGetWidth(b),h=CGRectGetHeight(b);
    if (w<2 || h<2 || !isfinite(w) || !isfinite(h)) return nil;
    CGFloat longEdge=light?768.:1280.;
    CGFloat shortEdge=light?432.:720.;
    CGFloat factor=MIN(1.,MIN(longEdge/MAX(w,h),shortEdge/MIN(w,h)));
    // A small original already fits both budgets. Keep only one video.
    if (light && factor>=1.) return nil;
    CGSize size=CGSizeMake(MAX(2,floor(w*factor/2)*2),MAX(2,floor(h*factor/2)*2));
    if (compact) {
        BOOL spacious=NSProcessInfo.processInfo.physicalMemory>=5ULL*1024*1024*1024;
        CCVTilePixels tile=columns?CCVSplitPixels113(w,h,columns):CCVTileDimensions(w,h,spacious);
        if (!tile.width || !tile.height) return nil;
        size=CGSizeMake(tile.width,tile.height);
    }
    orientation.tx-=CGRectGetMinX(b);orientation.ty-=CGRectGetMinY(b);
    CGAffineTransform final=CGAffineTransformConcat(orientation,CGAffineTransformMakeScale(size.width/w,size.height/h));
    if (columns) {
        CGFloat scale=MAX(size.width/w,size.height/h);
        final=CGAffineTransformConcat(orientation,CGAffineTransformMakeScale(scale,scale));
        final.tx+=(size.width-w*scale)*.5;
        final.ty+=(size.height-h*scale)*.5;
    }
    AVMutableVideoCompositionLayerInstruction *layer=[AVMutableVideoCompositionLayerInstruction videoCompositionLayerInstructionWithAssetTrack:dst];
    [layer setTransform:final atTime:kCMTimeZero];
    AVMutableVideoCompositionInstruction *instruction=[AVMutableVideoCompositionInstruction videoCompositionInstruction];
    instruction.timeRange=CMTimeRangeMake(kCMTimeZero,composition.duration);
    instruction.layerInstructions=@[layer];
    AVMutableVideoComposition *layout=[AVMutableVideoComposition videoComposition];
    layout.instructions=@[instruction];
    layout.renderSize=size;
    float rate=track.nominalFrameRate;
    int fps=CCPMImportRate93(rate,music,compact);
    layout.frameDuration=CMTimeMake(1,fps);
    AVAssetExportSession *exporter=[[AVAssetExportSession alloc] initWithAsset:composition presetName:AVAssetExportPresetHighestQuality];
    if (![exporter.supportedFileTypes containsObject:AVFileTypeMPEG4]) return nil;
    exporter.videoComposition=layout;
    if (compact) exporter.fileLengthLimit=CCVTileMaxBytes;
    exporter.outputURL=output;
    exporter.outputFileType=AVFileTypeMPEG4;
    return exporter;
}
static id firstFrame(NSURL *url) {
    AVURLAsset *asset=[AVURLAsset URLAssetWithURL:url options:nil];
    if (![asset tracksWithMediaType:AVMediaTypeVideo].count || [asset tracksWithMediaType:AVMediaTypeAudio].count) return nil;
    AVAssetImageGenerator *gen=[AVAssetImageGenerator assetImageGeneratorWithAsset:asset];
    gen.appliesPreferredTrackTransform=YES;
    gen.maximumSize=CGSizeMake(1280,1280);
    CGImageRef image=[gen copyCGImageAtTime:kCMTimeZero actualTime:NULL error:nil];
    if (!image) return nil;
    return CFBridgingRelease(image);
}
static BOOL publish(NSString *staging,NSString *token,NSString *title,id image,BOOL movie,BOOL music) {
    if (!image) return NO;
    NSURL *poster=CCVURL(staging,@"poster.jpg");
    if (!writeJPEG(image,poster,.93)) return NO;
    id thumb=CCVDecodeImage(poster,360);
    if (!writeJPEG(thumb,CCVURL(staging,@"thumb.jpg"),.84)) return NO;
    NSDictionary *meta=@{@"title":title,@"movie":@(movie),@"time":@(NSDate.date.timeIntervalSince1970)};
    if (![meta writeToURL:CCVURL(staging,@"info.plist") atomically:YES]) return NO;
    return [NSFileManager.defaultManager moveItemAtPath:staging toPath:CCPMediaDirectory(music,token) error:nil];
}
@interface CCVImportTask ()
@property(atomic) BOOL cancelled;
@property(atomic,strong) NSProgress *transfer;
@property(atomic,strong) AVAssetExportSession *conversion;
@end
@implementation CCVImportTask
- (void)cancel {
    self.cancelled=YES;
    [self.transfer cancel];
    [self.conversion cancelExport];
}
- (void)start:(NSItemProvider *)provider done:(CCVCompletion)done {
    BOOL music=self.musicLibrary;
    BOOL movie=[provider hasItemConformingToTypeIdentifier:UTTypeMovie.identifier];
    UTType *type=movie?UTTypeMovie:UTTypeImage;
    NSString *title=CCVTitle(provider.suggestedName,movie) ?: (movie?@"Video.mp4":@"Ảnh.jpg");
    NSString *token=NSUUID.UUID.UUIDString;
    NSString *stage=[CCPMediaRoot(music) stringByAppendingPathComponent:[@".import-" stringByAppendingString:token]];
    NSFileManager *fm=NSFileManager.defaultManager;
    dispatch_queue_t q=dispatch_get_global_queue(QOS_CLASS_UTILITY,0);
    void (^finish)(BOOL)=^(BOOL ok){
        self.transfer=nil;self.conversion=nil;
        if (!ok) [fm removeItemAtPath:stage error:nil];
        dispatch_async(dispatch_get_main_queue(),^{done(ok?token:nil);});
    };
    self.transfer=[provider loadFileRepresentationForTypeIdentifier:type.identifier completionHandler:^(NSURL *source,NSError *error){
        // The URL belongs to Photos only for the lifetime of this callback.
        if (self.cancelled || !source.isFileURL || error || ![fm createDirectoryAtPath:stage withIntermediateDirectories:YES
              attributes:@{NSFilePosixPermissions:@0700} error:nil]) {finish(NO);return;}
        NSString *ext=source.pathExtension.lowercaseString;
        if (!ext.length || ext.length>10) ext=movie?@"mov":@"jpg";
        NSURL *input=CCVURL(stage,[@"source" stringByAppendingPathExtension:ext]);
        if (![fm copyItemAtURL:source toURL:input error:nil]) {finish(NO);return;}
        dispatch_async(q,^{
            @autoreleasepool {
                if (self.cancelled) {finish(NO);return;}
                if (!movie) {
                    id photo=CCVDecodeImage(input,2048);
                    BOOL removed=[fm removeItemAtURL:input error:nil];
                    finish(!self.cancelled && removed && publish(stage,token,title,photo,NO,music));return;
                }
                NSURL *out=CCVURL(stage,@"clip.mp4");
                AVAssetExportSession *job=converter(input,out,NO,NO,music,0);
                self.conversion=job;
                if (!job || self.cancelled) {finish(NO);return;}
                [job exportAsynchronouslyWithCompletionHandler:^{
                    dispatch_async(q,^{
                        @autoreleasepool {
                            BOOL ready=!self.cancelled && job.status==AVAssetExportSessionStatusCompleted && [fm removeItemAtURL:input error:nil];
                            if (!ready) { finish(NO); return; }
                            id poster=firstFrame(out);
                            if (!poster || self.cancelled) { finish(NO); return; }
                            // Prepare a second silent stream only when the normal copy
                            // exceeds the capture budget. Never transcode in SpringBoard.
                            NSURL *small=CCVURL(stage,@"light.mp4");
                            AVAssetExportSession *light=music?converter(out,small,NO,YES,YES,0):nil;
                            if (!light) {
                                finish(!self.cancelled && publish(stage,token,title,poster,YES,music));
                                return;
                            }
                            self.conversion=light;
                            if (self.cancelled) { finish(NO); return; }
                            [light exportAsynchronouslyWithCompletionHandler:^{
                                dispatch_async(q,^{
                                    @autoreleasepool {
                                        if (self.cancelled) { finish(NO);return; }
                                        if (light.status!=AVAssetExportSessionStatusCompleted || !firstFrame(small))
                                            [fm removeItemAtURL:small error:nil];
                                        finish(!self.cancelled && publish(stage,token,title,poster,YES,YES));
                                    }
                                });
                            }];
                            if (self.cancelled) [light cancelExport];
                        }
                    });
                }];
                if (self.cancelled) [job cancelExport];
            }
        });
    }];
}
@end

// Run in Preferences only. Process one selected clip at a time. Never
// transcode inside SpringBoard or MediaRemoteUI, or touch the original.
static dispatch_queue_t tileQueue;
static NSMutableOrderedSet<NSString *> *waiting;
static NSString *working;
static NSDictionary<NSString *,NSNumber *> *profiles113;
static unsigned workingColumns113;
static AVAssetExportSession *activeExport;
static BOOL tilesPaused,cancelRequested;
// Main-thread snapshot. Never wait for the exporter from a UIKit callback.
static NSMutableDictionary<NSString *,NSNumber *> *states114;
static BOOL suspended114;
CCVTileState114 CCVTileStatus114(NSString *key) {
    CCVTileState114 s=key?[states114[key] integerValue]:CCVTUnknown;
    return s==CCVTQueued && suspended114?CCVTPaused:s;
}
static void report114(CCVTileState114 state) {
    NSString *key=working;
    if (!key) return;
    dispatch_async(dispatch_get_main_queue(),^{
        if (states114[key]) states114[key]=@(state);
    });
}
static BOOL tileActivity; // read and written only on main
BOOL CCVPreparingTiles(void) {return tileActivity;}
static void activity(BOOL busy) {
    dispatch_async(dispatch_get_main_queue(),^{
        if (tileActivity==busy) return;
        tileActivity=busy;
        [NSNotificationCenter.defaultCenter postNotificationName:CCVTileActivity object:nil];
    });
}
static void nextTile(void);
static void finishTile(CCVTileState114 state) {
    if (!cancelRequested) report114(state);
    activeExport=nil;working=nil;cancelRequested=NO;
    dispatch_async(tileQueue,^{nextTile();});
}
static BOOL smallTrack(AVAsset *a) {
    AVAssetTrack *t=[a tracksWithMediaType:AVMediaTypeVideo].firstObject;
    CGSize sz=t.naturalSize;
    return t && CCVCompactTrack(sz.width,sz.height,t.nominalFrameRate) &&
           ![a tracksWithMediaType:AVMediaTypeAudio].count &&
           CMTIME_IS_NUMERIC(a.duration) && CMTimeGetSeconds(a.duration)>0;
}
static void nextTile(void) {
    if (working) return;
    if (tilesPaused || !waiting.count) {activity(NO);return;}
    NSProcessInfo *proc=NSProcessInfo.processInfo;
    if (proc.thermalState>=NSProcessInfoThermalStateSerious || proc.lowPowerModeEnabled) {
        activity(NO);return;
    }
    working=waiting.firstObject;[waiting removeObjectAtIndex:0];
    NSString *dir=CCVDirectory(working);
    if (!dir) {finishTile(CCVTInvalid);return;}
    NSFileManager *fm=NSFileManager.defaultManager;
    unsigned columns=workingColumns113=[profiles113[working] unsignedIntValue];
    NSString *cache=CCVCacheName113(columns);
    NSURL *source=CCVURL(dir,@"clip.mp4"),*work=CCVURL(dir,columns?CCVWork113:CCVTileWork),*result=CCVURL(dir,cache);
    NSDictionary *initial=[fm attributesOfItemAtPath:source.path error:nil];
    if (![initial.fileType isEqual:NSFileTypeRegular] || !initial.fileSize) {
        NSDictionary *info=[NSDictionary dictionaryWithContentsOfURL:CCVURL(dir,@"info.plist")];
        finishTile([info[@"movie"] boolValue]?CCVTInvalid:CCVTUnknown);return;
    }
    @try {
        NSURL *existing=CCVCheckedTile(dir,cache);
        AVURLAsset *original=[AVURLAsset URLAssetWithURL:source options:nil];
        double length=CMTimeGetSeconds(original.duration);
        if (!isfinite(length) || length<=0) {finishTile(CCVTInvalid);return;}
        if (!columns && smallTrack(original) && !CCVCheckedTile(dir,CCVPreviousTile) && !CCVCheckedTile(dir,CCVLegacyTile)) {finishTile(CCVTSmall);return;}
        if (existing) {
            AVURLAsset *saved=[AVURLAsset URLAssetWithURL:existing options:nil];
            if (smallTrack(saved) && CCVCompleteCopy(length,CMTimeGetSeconds(saved.duration))) {
                finishTile(CCVTReady);return;
            }
        }
        NSNumber *freeBytes=[fm attributesOfFileSystemForPath:dir error:nil][NSFileSystemFreeSize];
        if (!freeBytes) {finishTile(CCVTFailed);return;}
        if (freeBytes.unsignedLongLongValue<128ULL*1024*1024) {finishTile(CCVTSpace);return;}
        // Only our own abandoned temporary file can be removed here.
        if ([[fm attributesOfItemAtPath:work.path error:nil].fileType isEqual:NSFileTypeRegular])
            [fm removeItemAtURL:work error:nil];
        activeExport=converter(source,work,YES,NO,NO,columns);
        if (!activeExport) {finishTile(CCVTFailed);return;}
        report114(CCVTRunning);
        activity(YES);
        [activeExport exportAsynchronouslyWithCompletionHandler:^{
            dispatch_async(tileQueue,^{
                CCVTileState114 outcome=CCVTFailed;
                @try {
                    NSDictionary *latest=[fm attributesOfItemAtPath:source.path error:nil];
                    unsigned long long bytes=[fm attributesOfItemAtPath:work.path error:nil].fileSize;
                    BOOL same=initial.fileSystemFileNumber==latest.fileSystemFileNumber &&
                        initial.fileSize==latest.fileSize && [initial.fileModificationDate isEqual:latest.fileModificationDate];
                    if (!same) outcome=CCVTInvalid;
                    else if (bytes>CCVTileMaxBytes) outcome=CCVTSize;
                    else if (!cancelRequested && activeExport.status==AVAssetExportSessionStatusCompleted) {
                        AVURLAsset *tile=[AVURLAsset URLAssetWithURL:work options:nil];
                        if (!bytes || !smallTrack(tile) || !CCVCompleteCopy(length,CMTimeGetSeconds(tile.duration)))
                            outcome=CCVTIncomplete;
                        else if (rename(work.fileSystemRepresentation,result.fileSystemRepresentation)!=0)
                            outcome=CCVTWrite;
                        else {
                            outcome=CCVTReady;
                            notify_post(CCVTileReady);
                        }
                    } else if (activeExport.error.code==AVErrorDiskFull) outcome=CCVTSpace;
                } @catch(NSException *exception) { /* Original remains usable. */ }
                if ([[fm attributesOfItemAtPath:work.path error:nil].fileType isEqual:NSFileTypeRegular])
                    [fm removeItemAtURL:work error:nil];
                finishTile(outcome);
            });
        }];
    } @catch(NSException *exception) {finishTile(CCVTFailed);}
}
static void tileInit(void) {
    static dispatch_once_t once;
    dispatch_once(&once,^{
        tileQueue=dispatch_queue_create("com.saoqiang.controllcenter.prepare-tiles",
            dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL,QOS_CLASS_UTILITY,0));
        waiting=[NSMutableOrderedSet orderedSet];
    });
}
void CCVSetTilesPaused(BOOL paused) {
    tileInit();
    dispatch_async(tileQueue,^{
        tilesPaused=paused;
        dispatch_async(dispatch_get_main_queue(),^{suspended114=paused;});
        if (paused && working && !cancelRequested) {
            [waiting addObject:working];report114(CCVTQueued);
            cancelRequested=YES;[activeExport cancelExport];
        } else if (!paused) nextTile();
    });
}
void CCVPrepareSelectedTiles(NSDictionary *settings) {
    tileInit();
    NSDictionary *p=[settings copy];
    dispatch_async(tileQueue,^{
        [waiting removeAllObjects];
        profiles113=CCVProfiles113(p);
        unsigned hidden=CCVHidden114(p);
        // Prepare visible split controls first, even with the general
        // video switch off. Selecting another clip never restarts a valid job.
        for (int k=0;k<CCPCount && profiles113.count;k++) {
            if (!CCVVisible114(CCVPart112(k),hidden)) continue;
            NSString *key=CCVSelection(p,CCVPart112(k));
            if (key && profiles113[key]) [waiting addObject:key];
        }
        if (CCVPlaybackEnabled(p) || CCVSplitActive112(p)) {
            for (int i=1;i<CCVCount;i++) {
                if (!CCVVisible114(i,hidden)) continue;
                NSString *key=CCVSelection(p,i);
                if (key && CCVEnabled112(p,i)) [waiting addObject:key];
            }
        }
        if (working) {
            if ((![waiting containsObject:working] || workingColumns113!=[profiles113[working] unsignedIntValue]) && !cancelRequested) {
                cancelRequested=YES;[activeExport cancelExport];
            }
            // If cancellation is pending, let the same selection retry after
            // the completion handler has removed the old staging file.
            if (!cancelRequested) [waiting removeObject:working];
        }
        NSArray *queued=waiting.array;
        NSString *current=cancelRequested?nil:working;
        dispatch_async(dispatch_get_main_queue(),^{
            states114=[NSMutableDictionary dictionaryWithCapacity:queued.count+1];
            for (NSString *key in queued) states114[key]=@(CCVTQueued);
            if (current) states114[current]=@(CCVTRunning);
        });
        nextTile();
    });
}
