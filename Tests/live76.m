#include <objc/runtime.h>
#include <objc/message.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#undef __OBJC__
#include "../Audio/CCPMMeasured.h"
#include "../Common/CCPMLiveSpectrum78.h"
@protocol CCPMLiveBands78
+ (BOOL)openSpectrum78:(BOOL)paced;
+ (BOOL)latestSpectrum78:(CCPMNativeSlot *)out after:(uint64_t)stamp now:(uint64_t)now paced:(BOOL)paced;
+ (void)closeSpectrum78;
@end
#include "../Audio/FMLegacyDSP.h"
#include "../Common/MusicBars.h"
#include "../Common/CCPMContinuity75.h"
#include "../Common/CCPMVisualHealth77.h"
#include "../Common/CCPMContinuity79.h"
#include "../Common/CCPMContinuity80.h"
#include "../MusicPlus/AlbumMath.h"
#define MIN(a,b) ((a)<(b)?(a):(b))
#define MAX(a,b) ((a)>(b)?(a):(b))
typedef double CGFloat;
typedef unsigned long NSUInteger;
typedef struct {int place;} CCPMRecovery;
typedef struct {int place;} FMSignalSummary;
static uint64_t tick;
#include "../Audio/FMLevelBus.h"
#include "../Common/CCPMSpectrum.h"
#define FMNowMS() tick
#define os_unfair_lock_trylock(x) 1
#define os_unfair_lock_unlock(x) ((void)0)
#define dispatch_source_merge_data(x,v) ((void)0)
static unsigned opened,closed;
static BOOL supported,emitWave;
static id waveform,analyzer,analyzerWave;
__attribute__((objc_root_class))
@interface Base { Class isa; }
+(id)new;
+(id)alloc;
+(Class)class;
+(BOOL)isSubclassOfClass:(Class)c;
-(id)init;
-(BOOL)isKindOfClass:(Class)c;
-(id)window;
-(BOOL)hidden;
@end
@implementation Base
+(id)new{return [[self alloc] init];}
+(id)alloc{return class_createInstance(self,0);}
+(Class)class{return self;}
+(BOOL)isSubclassOfClass:(Class)c{return class_getSuperclass(self)==c;}
-(id)init{return self;}
-(BOOL)isKindOfClass:(Class)c{return object_getClass(self)==c;}
-(id)window{return self;}
-(BOOL)hidden{return NO;}
@end
typedef Base NSObject,UIView,NSException;
@interface NSNumber:Base { @public float v; }
-(float)floatValue;
@end
@implementation NSNumber
-(float)floatValue{return v;}
@end
@interface NSArray:Base { @public NSNumber *items[72]; }
-(NSUInteger)count;
-(id)objectAtIndex:(NSUInteger)i;
@end
@implementation NSArray
-(NSUInteger)count{return 72;}
-(id)objectAtIndex:(NSUInteger)i{return items[i];}
@end
@interface WaveData:Base { @public NSArray *levels; }
-(NSArray *)amplitudes;
@end
@implementation WaveData
-(NSArray *)amplitudes{return levels;}
@end
@interface MockAnalyzer:Base
-(WaveData *)waveformData;
@end
@implementation MockAnalyzer
-(WaveData *)waveformData{return analyzerWave;}
@end
@interface WaveController:Base { @public BOOL shown; id fixed; }
-(void)setVisible:(bool)b;
-(bool)isPlaying;
-(WaveData *)waveform;
@end
@implementation WaveController
-(void)setVisible:(bool)b{assert(shown!=b);shown=b;if(b)opened++;else closed++;}
-(id)audioAnalyzer{return analyzer;}
-(bool)isPlaying{return shown;}
-(WaveData *)waveform{return emitWave&&shown?(fixed?:waveform):nil;}
@end
#define NSSelectorFromString(s) sel_registerName(s)
#define NSClassFromString(s) (supported?[WaveController class]:Nil)
#include "version.inc"
#include "native.inc"
static BOOL direct,remote,packetMode;
@interface CCPMMeter: Base {
@public
    BOOL _active,_modern,_auxiliary,_canProbe,_paced,_captured,_flat;
    CCPMDelivery80 _delivery;
    CCPMVariation _variation;uint64_t _mixerTail;
    CCPMMeter *_alternate;
    CCPMLocalWave *_nativeWave;
    CCPMLocalProfile *_nativeFrame;
    uint64_t _captureSince84,_externalSince, _lastExternal, _localStamp, _localSince, _lastDirect, _started, _healthySince, _lastUpdate, _lastBars;
    enum CCPMSource _chosen;
    unsigned _requestedBars, _availableBars;
    CCPMWidthRequest _widthChange;
    float _raw[64], _legacyBars[96], _legacyRing[72];
    double _rms;
    uint64_t _lastSeq,_lastRetry,_lastRequest,_lastRead,_session;
    FMFrameSnapshot _snapshot;
    BOOL _fallback,_cachedRing,_retry;
    NSUInteger _cachedBars;
    float _beat,_barShape[96],_ringShape[72];
}
@end
@implementation CCPMMeter
-(void)setActive:(BOOL)v{
    if (_active==v)return;
    _active=v;_session=1;_delivery=(CCPMDelivery80){0};_lastSeq=_lastUpdate=_lastRead=0;_variation=(CCPMVariation){0};
}
-(void)sendDemand:(uint64_t)t{_lastRequest=t;}
#include "packets.inc"
-(CGFloat)copyLevels:(CGFloat *)l count:(NSUInteger)n ring:(BOOL)ring{
    if (packetMode) return [self packetLevels:l count:n ring:ring];
    BOOL live=_auxiliary?remote:direct;
    if(live)_lastUpdate=tick;
    for(unsigned j=0;j<n;j++)l[j]=live?.6:0;
    return live?.5:0;
}
#include "select.inc"
@end
static int16_t samples[60*24000];
static FMLegacyDSP dsp;
static unsigned windows;
static void supply(unsigned j) {
    float x[512],bars[96],raw[72];FMLegacyFrame f;
    for(unsigned i=0;i<512;i++) x[i]=windows?samples[800*(j%windows)+i]/32768.f:.18*sin(.024*(j%19+1)*i);
    assert(FMLegacyAnalyze(&dsp,x,512,0,j+1,&f));
    FMLegacyUnpack(&f,raw,bars);
    for(int i=0;i<72;i++)((WaveData*)waveform)->levels->items[i]->v=raw[i];
}
#include "remote77.h"
#include "callback78.h"
#if TEST_V78
#include "replay79.h"
#if TEST_V79
#include "interrupt80.h"
#include "interruption84.h"
#endif
#endif
int main(void) {
    setbuf(stdout,NULL);
    windows=fread(samples,sizeof(int16_t),60*24000,stdin)/800;
    FMLegacyPrepare(&dsp);
    WaveData *d=[WaveData new];waveform=d;d->levels=[NSArray new];
    for(unsigned i=0;i<72;i++)d->levels->items[i]=[NSNumber new];
    CCPMMeter *p=[CCPMMeter new];
    p->_active=p->_canProbe=p->_captured=p->_paced=YES;
    p->_lastDirect=p->_started=p->_lastExternal=tick=1000000;
    if (getenv("CAPTURE84")) {
        capture84(30);capture84(60);capture84(80);capture84(120);
        return 0;
    }
    unsigned frames=windows?windows:3000;
    double env[72]={0},out[72],levels[72]={0},columns[96]={0};
    unsigned hits=0,sparks=0,changes=0,active=0;
    double lastBirth=0,prior=0;MBInput bar;
    supported=YES;emitWave=YES;
    // Both external services are unavailable. After initial discovery this
    // must use only the local analyzer for ring, bars and particles.
    for(unsigned j=0;j<frames;j++){
        tick=1000000+(uint64_t)j*1000/30;supply(j);
        unsigned count=j/37%2?51:24;
        [p copyRingLevels:levels count:72];
        [p copySpectrum:columns count:count albumBars:j%2];
        [p copyBarInput:&bar];
        if(j<3){assert(p->_chosen==CCPMWaiting);continue;}
        if (p->_chosen!=CCPMLocal) continue;
        hits++;
        double energy=FMRingEnvelope(env,levels,out);
        double peak=CCPMPeak(levels,72),power=CCPMParticleLevel(energy,peak);
        if(peak>0 && CCPMPeak(columns,count)>0)active++;
        double now=tick*.001;
        unsigned births=CCPMSparkBudget(20,power,prior,now-lastBirth,!lastBirth);
        if(births)lastBirth=now;
        if(fabs(power-prior)>1.e-5)changes++;
        sparks+=births;prior=power;
        double m=0;for(int i=0;i<48;i++)m=fmax(m,bar.v[i]);assert(m>0);
    }
    printf("No IPC reply, simulated native measurements: %u windows, %u local, %u ring+columns, %u level changes, %u particle requests, %u starts.\n",frames,hits,active,changes,sparks,opened);
    assert(hits>=frames-3 && active==hits && sparks>1 && changes>1 && opened==1);
    assert(!p->_alternate->_active);
    // Freeze the same in-place object. It must expire rather than being
    // re-dated by the display link or creating a new pulse.
    tick+=121;[p copyRingLevels:levels count:72];[p copySpectrum:columns count:51 albumBars:NO];
    assert(!CCPMPeak(levels,72)&&!CCPMPeak(columns,51)&&p->_chosen==CCPMWaiting);
    remote=YES;tick+=34;[p copyRingLevels:levels count:72];assert(p->_chosen==CCPMWave);
    direct=YES;
    for(unsigned j=0;j<30;j++){tick+=34;[p copyRingLevels:levels count:72];assert(p->_chosen==CCPMDirect);}
    assert(!p->_nativeWave&&!p->_alternate->_active && opened==closed);
    direct=remote=supported=NO;
    for(unsigned j=0;j<240;j++){
        tick+=34;[p copyRingLevels:levels count:72];
        assert(p->_chosen!=CCPMLocal&&!CCPMPeak(levels,72));
    }
    [p->_nativeWave stop];p->_nativeWave=nil;
    supported=YES;emitWave=NO;
    for(unsigned j=0;j<1800;j++){
        tick+=34;[p copyRingLevels:levels count:72];assert(!CCPMPeak(levels,72));
    }
    [p->_nativeWave stop];assert(opened==closed && opened<14);
    puts("PASS frozen data expired, priority restored, inactive native class stayed silent, missing data backed off, balanced starts/stops.");
    CCPMLocalWave *reader=[CCPMLocalWave new];
    emitWave=YES;
    WaveData *stale=[WaveData new];stale->levels=[NSArray new];
    for(unsigned j=0;j<72;j++){
        stale->levels->items[j]=[NSNumber new];
        stale->levels->items[j]->v=(j+1)*.001f;
    }
    WaveController *borrowed=[WaveController new];
    borrowed->shown=YES;borrowed->fixed=d;
    reader->_borrowed=borrowed;
    reader->_dataClass=[WaveData class];
    waveform=stale;
    BOOL swapped=NO;
    for(unsigned j=0;j<500;j++){
        tick+=34;
        assert(![reader readAt:tick paced:YES]);
        // A second, different frozen snapshot arrives from an owned controller.
        if (reader->_owned) swapped=YES;
    }
    assert(swapped && borrowed->shown && opened==closed + (reader->_owned!=nil));
    [reader stop];assert(opened==closed);
    waveform=d;
    p=[CCPMMeter new];p->_active=YES;
    p->_lastDirect=p->_started=p->_lastExternal=tick;
    unsigned liveCount=0;
    for(unsigned j=0;j<7200;j++){
        BOOL capture=(j/120)%2;
        p->_captured=p->_paced=capture;
        tick+=capture?34:17;supply(j);
        [p copyRingLevels:levels count:72];
        [p copySpectrum:columns count:capture?51:24 albumBars:!capture];
        if(p->_chosen==CCPMLocal && CCPMPeak(levels,72)>0 && CCPMPeak(columns,capture?51:24)>0)
            ++liveCount;
    }
    assert(liveCount>=7191 && opened==closed+1);
    [p->_nativeWave stop];assert(opened==closed);
    // Frozen controller, changing analyzer. Use the real production reader.
    CCPMMeter *player=[CCPMMeter new];
    player->_active=player->_captured=player->_paced=YES;
    player->_lastDirect=player->_started=player->_lastExternal=tick;
    analyzer=[MockAnalyzer new];waveform=stale;analyzerWave=d;
    unsigned responses=0;
    for(unsigned j=0;j<1800;j++){
        tick+=34;waveform=d;supply(j);waveform=stale;
        [player copyRingLevels:levels count:72];
        unsigned n=j/30%2?51:24;
        [player copySpectrum:columns count:n albumBars:NO];
        if(player->_chosen==CCPMLocal && CCPMPeak(levels,72)>0 && CCPMPeak(columns,n)>0){
            responses++;
        }
    }
    printf("v%d frozen controller + active analyzer with 59 resizes: %u/1800 local ring+columns.\n",TEST_V80?80:TEST_V79?79:TEST_V78?78:TEST_V77?77:76,responses);
    assert(TEST_V77?responses>=1795:responses==0);
    // Neither stale controller data nor the last analyzer update may be reused.
    for(unsigned j=0;j<100;j++) {
        tick+=130;[player copyRingLevels:levels count:72];
        assert(!CCPMPeak(levels,72));
    }
    [player->_nativeWave stop];assert(opened==closed);
    analyzer=analyzerWave=nil;waveform=d;
#if TEST_V77
    // A route event while backing off should not wait the full 16 seconds.
    CCPMLocalWave *rearm=[CCPMLocalWave new];
    emitWave=NO;unsigned before=opened;
    for(int j=0;j<1200;j++){tick+=34;assert(![rearm readAt:tick paced:YES]);}
    for(int j=0;j<1000 && (rearm->_owned || rearm->_nextStart<tick+5000);j++){
        tick+=34;assert(![rearm readAt:tick paced:YES]);
    }
    assert(!rearm->_owned && rearm->_nextStart>tick+4900 && opened-before<12);
    [rearm resumeProbeAt:tick];emitWave=YES;
    tick+=34;supply(3);assert(![rearm readAt:tick paced:YES]);
    tick+=34;supply(4);assert([rearm readAt:tick paced:YES]);
    unsigned running=opened;
    for(unsigned j=0;j<2000;j++){
        tick+=34;[rearm resumeProbeAt:tick];supply(j);
        assert([rearm readAt:tick paced:YES]);
    }
    [rearm stop];assert(opened==running && opened==closed);
    puts("PASS retry interrupted on route recovery, 2000 healthy rechecks without a controller restart.");
#endif
    checkRemote(YES);checkRemote(NO);
    checkCallback78();
#if TEST_V78
    checkColumns79();checkRepeats79(NO);checkRepeats79(YES);checkRequests79();checkSignal79();
#endif
#if TEST_V79
    run80();
#endif
    printf("PASS stale views rejected, 59 capture transitions, 7200 reads at 17 and 34 ms, %u live.\n",liveCount);
}
