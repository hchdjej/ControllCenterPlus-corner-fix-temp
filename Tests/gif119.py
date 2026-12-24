"""Run the production GIF dismissal and reopen methods under GNU Objective-C.
Use the same compiler environment as Tests/loader92.py. Only the two queue
boundaries, clock, keyed subscripts and Foundation container are simulated.
"""
from loader89 import code, src, run

base = code[:code.index('@interface CCPModuleRead')]
base = base.replace('+(id)dictionary', '''
-(id)mutableCopy {
    NSMutableDictionary *d=[NSMutableDictionary new];
    memcpy(d->keys,keys,sizeof keys);
    memcpy(d->values,values,sizeof values);
    return d;
}
-(NSArray*)keyList {
    NSArray *a=[NSArray array];
    for(int i=0;i<16;i++) if(values[i]) [a addObject:keys[i]];
    return a;
}
+(id)dictionary''')
pre = r'''
#include "src/Common/ModuleGIFReuse119.h"
#define NSDictionary NSMutableDictionary
#define NSMapTable NSMutableDictionary
#define NSEC_PER_SEC 1000000000LL
typedef double CFTimeInterval;
static int gifQueue119=1,gifPressure;
static double clock119;
static CFTimeInterval CACurrentMediaTime(void) { return clock119; }
static NSUInteger timerTicket;
static int64_t timerDelay;
@interface CCPModuleFrames : NSObject {
@public NSUInteger _storageBytes,_fittedShare119;
}
@end
@implementation CCPModuleFrames
'''
body = src[src.index('static NSMapTable *cache;'):src.index('+ (CCPModuleRead *)enqueue:')]
body = body.replace('dispatch_async(gifQueue119,^{', '{')
body = body.replace('for (NSString *key in items)', 'for (NSString *key in [items keyList])')
body = body.replace('items[key]', '[items objectForKey:key]')
body = body.replace('recent119[key]', '[recent119 objectForKey:key]')
start = body.index('        dispatch_after(')
timer = body[body.index('if (ticket==recentTicket119)',start):body.index('        });',start)]
body = body[:start] + '''
        timerTicket=ticket;
        timerDelay=remaining;
    }
}
static void fire(NSUInteger ticket) { ''' + timer + ' }\n' + body[body.index('+ (instancetype)takeRecent119:'):]
main = r'''
@end
int main(void) {
    cache=[NSMutableDictionary new];
    NSMutableDictionary *items=[NSMutableDictionary new];
    CCPModuleFrames *a=[CCPModuleFrames new], *b=[CCPModuleFrames new];
    a->_storageBytes=1000;
    b->_storageBytes=500;
    b->_fittedShare119=600;
    NSString *first=@"a", *second=@"b";
    [items setObject:a forKey:first];[items setObject:b forKey:second];
    clock119=10.;
    for (int i=0;i<10000;i++) {
        [cache setObject:a forKey:first];[cache setObject:b forKey:second];
        [CCPModuleFrames park119:items];
        assert(!cache.count && recent119.count==2);
        assert(llabs(timerDelay-900000000LL)<100);
        NSUInteger old=timerTicket;
        clock119+=.1;
        assert([CCPModuleFrames takeRecent119:first share:2000]==a);
        assert(![CCPModuleFrames takeRecent119:first share:2000]);
        assert(![CCPModuleFrames takeRecent119:second share:2000]);
        [CCPModuleFrames park119:items];
        fire(old);
        assert([CCPModuleFrames takeRecent119:second share:600]==b);
        assert(![CCPModuleFrames takeRecent119:first share:999]);
        [CCPModuleFrames park119:items];
        fire(timerTicket);
        assert(!recent119);
        [CCPModuleFrames park119:items];
        clock119+=1.;
        assert(![CCPModuleFrames takeRecent119:first share:2000] && !recent119);
        [CCPModuleFrames park119:items];
        gifPressure=1;
        assert(![CCPModuleFrames takeRecent119:first share:2000] && !recent119);
        [CCPModuleFrames park119:items];
        assert(!recent119);
        gifPressure=0;
        [CCPModuleFrames park119:items];
        [CCPModuleFrames park119:nil];
        assert(!recent119);
    }
    puts("PASS 119 GIF: 10000 handoff cycles, stale timers, expiry, live budget separation, pressure and one-shot reuse");
}
'''
run(base + pre + body + main)
