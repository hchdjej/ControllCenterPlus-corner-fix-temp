// GNU libobjc test. Only the platform callback and ownership slot are mocked.
// The reader, FFT dispatch policy, DSP and consumption are production code.
static BOOL provideNative,feedOpen;
static CCPMNativeSlot capturedSlot;
static unsigned useFeed,stopFeed;
@interface CCPMLiveSpectrum78:Base <CCPMLiveBands78>
@end
@implementation CCPMLiveSpectrum78
+(BOOL)openSpectrum78:(BOOL)paced {
    if (!provideNative) return NO;
    assert(!feedOpen);useFeed++;
    capturedSlot=(CCPMNativeSlot){0};feedOpen=YES;return YES;
}
+(BOOL)latestSpectrum78:(CCPMNativeSlot *)out after:(uint64_t)t now:(uint64_t)now paced:(BOOL)paced {
    if(!feedOpen || capturedSlot.acquired<=t || capturedSlot.acquired>now ||
        now-capturedSlot.acquired>120)return NO;
    *out=capturedSlot;return YES;
}
+(void)closeSpectrum78 {
    assert(feedOpen);stopFeed++;feedOpen=NO;capturedSlot=(CCPMNativeSlot){0};
}
@end
static void checkCallback78(void) {
    provideNative=supported=YES;emitWave=direct=remote=packetMode=NO;
    CCPMMeter *p=[CCPMMeter new];p->_active=p->_captured=p->_paced=p->_canProbe=YES;
    p->_lastDirect=p->_started=p->_lastExternal=tick;
    double columns[96]={0},levels[72]={0},env[72]={0},smooth[72]={0};
    unsigned good=0,deltas=0,pulses=0;
    double prior=0,lastBirth=0;
    for (unsigned j=0;j<18000;j++) {
        tick+=j%3?33:34;supply(j);
        float input[72];
        for(unsigned k=0;k<72;k++)input[k]=((WaveData*)waveform)->levels->items[k]->v;
        if(feedOpen) assert(CCPMNativePush(&capturedSlot,input,72,48000,tick,YES));
        unsigned n=(j/60)%2?24:51;
        [p copyRingLevels:levels count:72];[p copySpectrum:columns count:n albumBars:NO];
        double e=FMRingEnvelope(env,levels,smooth),peak=CCPMPeak(levels,72);
        if(p->_chosen==CCPMLocal && peak && CCPMPeak(columns,n)>0)good++;
        double power=CCPMParticleLevel(e,peak);
        deltas+=fabs(prior-power)>1.e-5;
        unsigned sparks=CCPMSparkBudget(20,power,prior,tick*.001-lastBirth,!lastBirth);
        if(sparks)lastBirth=tick*.001;
        pulses+=sparks;prior=power;
    }
    printf("No remote packets, no readable waveform, native FFT supplied. Active ring + spectrum %u/18000 ticks, %u level changes, %u particle requests, 299 resizes.\n",good,deltas,pulses);
    if(TEST_V78) assert(good>17990 && deltas>16500 && pulses && useFeed==1);
    else assert(!good && !pulses && !useFeed);
    for(unsigned i=0;i<600;i++) {
        tick+=121;
        [p copyRingLevels:levels count:72];[p copySpectrum:columns count:51 albumBars:NO];
        assert(!CCPMPeak(levels,72) && !CCPMPeak(columns,51));
    }
    [p->_nativeWave stop];
    assert(opened==closed && useFeed==stopFeed && !feedOpen && !capturedSlot.acquired);
    puts("PASS 600 expired reads return zero. No remnant callback or pending spectrum after stop.");
    provideNative=NO;
}
