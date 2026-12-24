#import "CCPMLyrics.h"
#import "CCPMLyricPolicy.h"

// R6 plain text + LRC semantics. Build an immutable timeline on a worker.
// Multiple timestamps on a line share one string. Last duplicate wins.
@implementation CCPMLyrics {
    NSData *_times;
    NSArray<NSString *> *_lines;
    NSString *_plain;
    double _offsetMS;
}
- (instancetype)initWithString:(NSString *)source {
    if (!(self=[super init]) || !source.length || source.length>CCPMMaxLyricUnits) return nil;
    _source=[source copy];
    static NSRegularExpression *offset;
    static dispatch_once_t once;
    dispatch_once(&once,^{
        offset=[NSRegularExpression regularExpressionWithPattern:@"\\[offset:([+-]?[0-9]+)\\]"
           options:NSRegularExpressionCaseInsensitive error:nil];
    });
    NSCharacterSet *space=NSCharacterSet.whitespaceAndNewlineCharacterSet;
    NSMutableDictionary *map=[NSMutableDictionary dictionary];
    NSMutableArray *plain=[NSMutableArray array];
    NSUInteger total=0;
    for (NSString *part in [source componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet]) {
        @autoreleasepool {
            NSString *raw=[part stringByTrimmingCharactersInSet:space];
            if (!raw.length) continue;
            if (!map.count) [plain addObject:raw];
            if (![raw containsString:@"["]) continue;
            NSTextCheckingResult *off=[offset firstMatchInString:raw options:0 range:NSMakeRange(0,raw.length)];
            if (off) {
                double value=[[raw substringWithRange:[off rangeAtIndex:1]] doubleValue];
                if (isfinite(value)) _offsetMS=value;
            }
            NSData *input=[raw dataUsingEncoding:NSUTF8StringEncoding];
            const char *b=input.bytes;
            NSMutableData *out=[NSMutableData data];
            NSMutableArray *marks=[NSMutableArray array];
            NSUInteger start=0;
            for (NSUInteger i=0;i<input.length;) {
                uint32_t mark;
                unsigned length=CCPMReadMark(b+i,input.length-i,&mark);
                if (!length) {++i;continue;}
                if (++total>CCPMMaxMarks) return nil;
                [marks addObject:@(mark)];
                [out appendBytes:b+start length:i-start];
                i+=length; start=i;
            }
            if (!marks.count) continue;
            [out appendBytes:b+start length:input.length-start];
            NSString *words=[[[NSString alloc] initWithData:out encoding:NSUTF8StringEncoding] stringByTrimmingCharactersInSet:space] ?: @"";
            for (NSNumber *time in marks) map[time]=words;
        }
    }
    if (!map.count) _plain=[plain componentsJoinedByString:@" "];
    else {
        NSArray *keys=[map.allKeys sortedArrayUsingSelector:@selector(compare:)];
        _lines=[map objectsForKeys:keys notFoundMarker:@""];
        NSMutableData *times=[NSMutableData dataWithLength:keys.count*sizeof(uint32_t)];
        uint32_t *values=times.mutableBytes;
        for(NSUInteger i=0;i<keys.count;i++) values[i]=[keys[i] unsignedIntValue];
        _times=times;
    }
    return self;
}
- (BOOL)timed {return _lines.count>0;}
- (NSString *)lineAt:(NSTimeInterval)seconds {
    if (_plain) return _plain;
    size_t i=CCPMLyricIndex(_times.bytes,_lines.count,seconds,_offsetMS);
    return i==SIZE_MAX?@"":_lines[i];
}
@end
