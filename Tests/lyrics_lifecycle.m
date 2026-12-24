// Test doubles for the handoff between playback, background parsing and UI.
// Stack blocks are shallow-copied. No object is disposed until all jobs drain.
#include <objc/runtime.h>
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef unsigned long NSUInteger;
typedef void (^Job)(void);
static id arena[100];static unsigned objects;
void *_NSConcreteStackBlock[32],*_NSConcreteGlobalBlock[32];
void _Block_object_assign(void *d,const void *o,int f){abort();}
void _Block_object_dispose(const void *o,int f){abort();}
struct block { void *isa; int flags,reserved; void *invoke; struct { unsigned long reserved,size; } *desc; };
static Job held(Job job) {
    struct block *b=(void *)job;
    size_t n=b->desc->size;
    return memcpy(malloc(n),b,n);
}
static Job ui[10],jobs[10];
static unsigned nu,nj,alerts,reads,updates,refreshes;
static double now;
static id bridged;
static void later(Job job){ assert(nu<10);ui[nu++]=held(job); }
static void finish(void){assert(nu);Job job=ui[--nu];job();free(job);}
static void run(void){assert(nj);Job job=jobs[--nj];job();free(job);}
static void drain(void){run();finish();}
#define CACurrentMediaTime() now
#define dispatch_async(q,job) later(job)
#define dispatch_get_main_queue() 0
#define NOTIFY_STATUS_OK 0
#define notify_register_dispatch(name,token,queue,callback) (alerts++,*(token)=91,0)
#define notify_cancel(token) do{assert((token)==91 && alerts);alerts--;}while(0)
__attribute__((objc_root_class))
@interface Mock { Class isa; id payload; }
+(id)alloc;
+(id)blockOperationWithBlock:(Job)job;
-(id)initWithString:(id)value;
-(id)source;
-(NSUInteger)length;
-(BOOL)isEqual:(id)value;
-(void)cancel;
-(void)addOperation:(id)op;
-(id)bridgeLyrics;
@property(assign) id lyrics;
@end
@implementation Mock
@synthesize lyrics=payload;
+(id)alloc{assert(objects<100);return arena[objects++]=class_createInstance(self,0);}
+(id)blockOperationWithBlock:(Job)job{assert(nj<10);jobs[nj++]=held(job);return [Mock alloc];}
-(id)initWithString:(id)value{payload=value;return self;}
-(id)source{return payload;}
-(NSUInteger)length{return 1;}
-(BOOL)isEqual:(id)value{return self==value;}
-(void)cancel{} // worst case, delivery is already in flight
-(void)addOperation:(id)op{assert(op);}
-(id)bridgeLyrics{++reads;return bridged;}
@end
typedef Mock NSString,CCPMLyrics,CCPMMetadata,NSBlockOperation;
static Job signalUI=^{updates++;};
@interface CCPMPlayback:Mock {
@public
    CCPMMetadata *_current;
    CCPMLyrics *_lyrics;
    BOOL _wantLyrics,_listening,_bridgeDirty,_running,_awaitingInfo;
    int _bridgeToken;
    NSUInteger _lyricGeneration;
    double _nextBridgeRead;
    Mock *_lyricTask,*_decodeQueue,*_skipping;
    NSString *_directRequest;
}
-(void)refresh;
-(Job)onLyrics;
-(void)requestLyrics:(BOOL)event;
@end
@implementation CCPMPlayback
-(Job)onLyrics{return signalUI;}
-(void)refresh{refreshes++;}
#include "lyrics.inc"
@end
int main(void) {
    for(unsigned iteration=0;iteration<10000;iteration++){
        now=42;updates=reads=refreshes=0;
        CCPMPlayback *p=[CCPMPlayback alloc];
        Mock *a=[Mock alloc], *b=[Mock alloc], *c=[Mock alloc];
        p->_current=[Mock alloc];p->_decodeQueue=[Mock alloc];
        p->_running=YES;
        [p requestLyrics:YES];assert(!nj);
        [p enableLyrics:YES];assert(alerts==1 && refreshes==1);
        p->_awaitingInfo=YES;[p requestLyrics:YES];assert(!nj);
        p->_awaitingInfo=NO;
        bridged=b;
        p->_current.lyrics=a;
        [p requestLyrics:NO];[p requestLyrics:YES];[p requestLyrics:NO];
        assert(nj==1);drain();assert(!reads && p->_lyrics.source==a && updates==1);
        p->_current.lyrics=b;[p requestLyrics:NO];run();
        [p clearLyrics];p->_current.lyrics=c;[p requestLyrics:NO];drain();finish();
        assert(p->_lyrics.source==c && updates==2);
        [p clearLyrics];p->_current.lyrics=nil;[p requestLyrics:NO];run();
        bridged=c;
        for(int i=0;i<50;i++) [p requestLyrics:YES];
        assert(!nj && nu==1);finish();assert(nj==1);drain();
        assert(p->_lyrics.source==c && reads==2);
        [p requestLyrics:NO];assert(!nj);
        now+=2;bridged=nil;[p requestLyrics:NO];drain();assert(!p->_lyrics);
        now+=2;[p requestLyrics:NO];assert(!nj);
        bridged=a;[p requestLyrics:YES];run();[p enableLyrics:NO];finish();
        assert(!alerts && !p->_lyrics);
        [p enableLyrics:YES];p->_skipping=a;[p requestLyrics:NO];assert(!nj);
        p->_skipping=nil;[p requestLyrics:NO];run();p->_running=NO;
        [p syncLyricsListener];finish();assert(!alerts && !p->_lyrics && !nu && !nj);
        while(objects)object_dispose(arena[--objects]);
    }
    puts("PASS 10000 mocked playback sessions. Direct priority, coalesced bridge events, missing data, skip, stale result, switch off and dismiss.");
}
