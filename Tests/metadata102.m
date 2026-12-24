#include <objc/runtime.h>
#include <assert.h>
#include <stdio.h>
#include <string.h>
#include "../MusicPlus/CCPMCompatibility.h"
__attribute__((objc_root_class))
@interface NSString { Class isa; const char *bytes; unsigned length; }
- (unsigned)length;
- (BOOL)isEqual:(NSString *)other;
- (BOOL)hasPrefix:(NSString *)other;
@end
@implementation NSString
- (unsigned)length { return length; }
- (BOOL)isEqual:(NSString *)other { return other && !strcmp(bytes,other->bytes); }
- (BOOL)hasPrefix:(NSString *)other { return other && !strncmp(bytes,other->bytes,other->length); }
@end
static NSString *normalized(NSString *s) {return s;}
__attribute__((objc_root_class))
@interface CCPMMetadata {
    Class isa;
    NSString *_identifier,*_contentID,*_title,*_artist,*_album;
    double _duration;
    BOOL _live,_hasLiveFlag;
}
@property(nonatomic,assign) NSString *identifier,*contentID,*title,*artist,*album;
@property(nonatomic) double duration;
@property(nonatomic) BOOL live,hasLiveFlag;
@end
@implementation CCPMMetadata
@synthesize identifier=_identifier,contentID=_contentID,title=_title,artist=_artist,album=_album;
@synthesize duration=_duration,live=_live,hasLiveFlag=_hasLiveFlag;
#include "merge.inc"
@end
static CCPMMetadata *item(void) {
    CCPMMetadata *m=class_createInstance(objc_getClass("CCPMMetadata"),0);
    m.identifier=@"meta:";
    return m;
}
int main(void) {
    CCPMMetadata *old=item();
    old.identifier=@"uid:Song1"; old.contentID=@"Song1"; old.title=@"Name";
    old.artist=@"Singer"; old.album=@"Album"; old.duration=190;
    CCPMMetadata *delta=item();
    assert(![delta mergeFrom:old sameApp:NO skipping:NO]);
    assert(![delta mergeFrom:old sameApp:YES skipping:YES]);
    assert([delta mergeFrom:old sameApp:YES skipping:NO]);
    assert([delta.title isEqual:old.title] && [delta.artist isEqual:old.artist] &&
        [delta.album isEqual:old.album] && [delta.contentID isEqual:old.contentID]);
    delta=item(); delta.title=@"Name"; delta.contentID=@"Song2";
    assert(![delta mergeFrom:old sameApp:YES skipping:NO]);
    delta=item(); delta.title=@"Other";
    assert(![delta mergeFrom:old sameApp:YES skipping:NO]);
    delta=item(); delta.title=@"Name"; delta.artist=@"New artist";
    assert(![delta mergeFrom:old sameApp:YES skipping:NO]);
    delta=item(); delta.title=@"Name"; delta.duration=190.3;
    assert([delta mergeFrom:old sameApp:NO skipping:NO]);
    delta=item(); delta.live=YES; delta.hasLiveFlag=YES;
    assert(![delta mergeFrom:old sameApp:YES skipping:NO]);
    old.live=YES; old.hasLiveFlag=YES; old.duration=0;
    delta=item();
    assert([delta mergeFrom:old sameApp:YES skipping:NO] && delta.live && !delta.duration);
    delta=item(); delta.duration=120;
    assert(![delta mergeFrom:old sameApp:YES skipping:NO]);
    old.identifier=@"soda_uid:4"; delta=item();
    assert(![delta mergeFrom:old sameApp:YES skipping:NO]);
    puts("PASS production Music Plus metadata merge with isolated GNU Objective-C fixtures");
}
