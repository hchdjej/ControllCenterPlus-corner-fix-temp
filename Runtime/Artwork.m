#import "Artwork.h"
#import "CCPrefs.h"
#import <CommonCrypto/CommonDigest.h>
#import <stdatomic.h>
#import <sys/stat.h>

// Bundled images are read in memory. Core Animation requires a file URL, so
// only the requested .ca is materialized in the process's purgeable cache.
enum { CCArchiveBudget119=8*1024*1024, CCArchiveLimit119=32*1024*1024 };
static atomic_uint_fast64_t revision119;
uint64_t CCArtworkRevision119(void) { return atomic_load(&revision119); }
static NSCache *archives(void) {
    static NSCache *items;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        items=[NSCache new];
        items.countLimit=2;
        items.totalCostLimit=CCArchiveBudget119;
    });
    return items;
}
void CCResetArtwork(void) {
    atomic_fetch_add(&revision119,1);
    [archives() removeAllObjects];
}
static NSDictionary *artwork(NSString *folder,uint64_t revision,BOOL speculative) {
    if (!folder.length || revision!=CCArtworkRevision119()) return @{};
    // Keep old asynchronous reads out of the current theme, even when a
    // replacement has the same folder and is published during a cache reset.
    NSArray *key=@[@(revision),folder];
    NSDictionary *found=[archives() objectForKey:key];
    if (found) return found;
    NSString *path=[folder stringByAppendingPathComponent:CCThemeArchive];
    struct stat st;
    const char *fs=path.fileSystemRepresentation;
    if (!fs || stat(fs,&st) || !S_ISREG(st.st_mode) || st.st_size<=0 ||
        st.st_size>(speculative?CCArchiveBudget119:CCArchiveLimit119)) {
        if (!speculative) [archives() setObject:@{} forKey:key];
        return @{};
    }
    // A file manager may truncate the input in place during a theme edit.
    // Parse a private copy so the previously displayed asset stays readable.
    NSData *data=[NSData dataWithContentsOfFile:path options:0 error:NULL];
    id archive=nil;
    if (data.length && data.length<=(speculative?CCArchiveBudget119:CCArchiveLimit119))
        archive=[NSPropertyListSerialization propertyListWithData:data options:NSPropertyListImmutable
                                                          format:NULL error:NULL];
    if (![archive isKindOfClass:NSDictionary.class] ||
        ![archive[@"packages"] isKindOfClass:NSDictionary.class] ||
        ![archive[@"images"] isKindOfClass:NSDictionary.class]) archive=@{};
    // Larger valid packs remain usable across all aliases in one lookup.
    // Do not evict the rest of the cache by publishing an oversized value.
    if ((!speculative || [archive count]) && data.length<=CCArchiveBudget119 &&
        revision==CCArtworkRevision119()) [archives() setObject:archive forKey:key cost:data.length];
    return archive;
}
void CCWarmArtwork119(NSString *folder,uint64_t revision) {
    (void)artwork(folder,revision,YES);
}
NSDictionary *CCArtworkContents119(NSString *folder,uint64_t revision) {
    return artwork(folder,revision,NO);
}
UIImage *CCPackedImage(NSDictionary *archive,NSString *filename,CGFloat scale) {
    NSData *data=archive[@"images"][filename];
    if (![data isKindOfClass:NSData.class]) return nil;
    return [UIImage imageWithData:data scale:scale];
}
static NSString *cacheRoot(void) {
    static NSString *root;
    static dispatch_once_t once;
    dispatch_once(&once,^{
        NSString *base=NSSearchPathForDirectoriesInDomains(NSCachesDirectory,NSUserDomainMask,YES).firstObject;
        if (!base.length) base=NSTemporaryDirectory();
        if (base.length) root=[base stringByAppendingPathComponent:CCDomain @".artwork"];
    });
    return root;
}
BOOL CCIsArtworkCache(NSString *path) {
    return cacheRoot().length && [path hasPrefix:[cacheRoot() stringByAppendingString:@"/"]];
}
static NSString *packagePath(NSData *data,NSString *name) {
    unsigned char hash[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(data.bytes,(CC_LONG)data.length,hash);
    NSMutableString *key=[NSMutableString stringWithCapacity:2*sizeof hash];
    for (size_t i=0;i<sizeof hash;i++) [key appendFormat:@"%02x",hash[i]];
    return [[cacheRoot() stringByAppendingPathComponent:key] stringByAppendingPathComponent:name];
}
static BOOL writeFiles(NSFileManager *fm,NSString *temporary,NSDictionary *files) {
    if (![files isKindOfClass:NSDictionary.class] || files.count>512 ||
        !files[@"index.xml"] || !files[@"main.caml"]) return NO;
    NSUInteger total=0;
    NSMutableSet *prepared=[NSMutableSet setWithObject:temporary];
    for (NSString *name in files) {
        if (![name isKindOfClass:NSString.class] || name.isAbsolutePath ||
            ![@[@"png",@"caml",@"xml"] containsObject:name.pathExtension]) return NO;
        for (NSString *part in name.pathComponents) if (!CCSafeName(part)) return NO;
        NSData *file=files[name];
        if (![file isKindOfClass:NSData.class] || !file.length ||
            file.length>32*1024*1024-total) return NO;
        total+=file.length;
        NSString *dest=[temporary stringByAppendingPathComponent:name];
        NSString *parent=dest.stringByDeletingLastPathComponent;
        if (![prepared containsObject:parent]) {
            if (![fm createDirectoryAtPath:parent withIntermediateDirectories:YES attributes:nil error:NULL]) return NO;
            [prepared addObject:parent];
        }
        if (![file writeToFile:dest options:NSDataWritingWithoutOverwriting error:NULL]) return NO;
    }
    return YES;
}
NSString *CCPackedPackage(NSDictionary *archive,NSString *relative) {
    NSData *data=archive[@"packages"][relative];
    if (![data isKindOfClass:NSData.class] || !data.length || data.length>32*1024*1024) return nil;
    NSString *name=CCSafeName(relative.lastPathComponent);
    if (![name.pathExtension isEqual:@"ca"] || !cacheRoot().length) return nil;
    NSString *path=packagePath(data,name);
    NSFileManager *fm=NSFileManager.defaultManager;
    NSString *doc=[path stringByAppendingPathComponent:@"main.caml"];
    if ([fm isReadableFileAtPath:doc]) return path;
    NSString *parent=path.stringByDeletingLastPathComponent;
    NSString *staging=[parent stringByAppendingPathComponent:NSUUID.UUID.UUIDString];
    if (![fm createDirectoryAtPath:staging withIntermediateDirectories:YES
                        attributes:@{NSFilePosixPermissions:@0700} error:NULL]) return nil;
    id files=[NSPropertyListSerialization propertyListWithData:data options:NSPropertyListImmutable
                                                       format:NULL error:NULL];
    // Publish a complete directory atomically. SpringBoard and MediaRemoteUI
    // can request the same glyph during the same transition.
    if (writeFiles(fm,staging,files) && [fm moveItemAtPath:staging toPath:path error:NULL]) return path;
    [fm removeItemAtPath:staging error:NULL];
    return [fm isReadableFileAtPath:doc]?path:nil;
}
