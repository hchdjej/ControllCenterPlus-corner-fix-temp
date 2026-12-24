// Real meter and local reader, simulated clock, packet delivery and system views.
// Compile against either release with bash Tests/live76.sh "" ../path-to-src.
static void supplyMixer79(CCPMMeter *p,unsigned seed) {
    p->_snapshot=(FMFrameSnapshot){.session=p->_session,.received=tick};
    p->_snapshot.frame.metadata=FMFrameID(tick);
    // Only the last 8 of the 72 mixer bins vary when the source recovers.
    p->_snapshot.frame.words[1]=0x0000000040302010ull;
    p->_snapshot.frame.words[8]=seed;
}
static void checkRepeats79(BOOL fft) {
    CCPMMeter *p=[CCPMMeter new];[p setActive:YES];
    p->_captured=p->_paced=YES;p->_canProbe=!fft;
    packetMode=emitWave=supported=YES;
    provideNative=fft;
    p->_lastExternal=p->_lastDirect=p->_started=tick;
    double ring[72],cols[96],prev[72]={0},env[72]={0},smoothed[72],prior=0,birth=0;
    unsigned moved=0,local=0,healthy=0,lost=0,sparks=0,resumes=0;
    unsigned limit=fft?3600:36000;
    float flat[64]={0};flat[19]=.7;
    for(unsigned j=0;j<limit;j++) {
        tick+=(j%3==0)?34:33;
        supply(j);
        BOOL repeat=j>=60 && j<limit-60;
        if(fft){
            if(feedOpen) {
                if(!repeat) {memset(flat,0,sizeof(flat));flat[j%61+1]=.7;}
                assert(CCPMNativePush(&capturedSlot,flat,64,48000,tick,true));
            }
        } else supplyMixer79(p,repeat?80:(40+j%19*10));
        unsigned n=j/150%2?51:24;
        [p copyRingLevels:ring count:72];
        [p copySpectrum:cols count:n albumBars:NO];
        double e=FMRingEnvelope(env,ring,smoothed);
        double v=CCPMParticleLevel(e,CCPMPeak(ring,72));
        if(j>=90 && repeat) {
            healthy++;
            if(!CCPMPeak(ring,72) || !CCPMPeak(cols,n))lost++;
            if(memcmp(prev,ring,sizeof prev))moved++;
            if(p->_chosen==CCPMLocal && (!fft || p->_nativeFrame!=&p->_nativeWave->_callback))local++;
            double now=tick*.001;
            unsigned count=CCPMSparkBudget(50,v,prior,now-birth,!birth);
            if(count){birth=now;sparks+=count;}
        }
        prior=v;
        memcpy(prev,ring,sizeof prev);
        if(j>=limit-60 && (fft?(p->_nativeWave && p->_nativeFrame==&p->_nativeWave->_callback):p->_chosen==CCPMDirect))resumes++;
    }
    printf("v%d replay %s %u ticks, %u resizes: test window %u, varying ring %u, alternate live data %u, ring/column gaps %u, particle requests %u, restored %u/60.\n",
        TEST_V80?80:TEST_V79?79:78,fft?"native FFT":"mixer",limit,limit/150-1,healthy,moved,local,lost,sparks,resumes);
    if(TEST_V79) assert(local==healthy && moved>healthy*98/100 && !lost && resumes==60 && sparks);
    [p->_nativeWave stop];assert(opened==closed && !feedOpen);
    packetMode=provideNative=emitWave=NO;
}
static void checkColumns79(void){
    packetMode=YES;
    unsigned missed=0,all=0,split=0;
    for(unsigned kind=0;kind<2;kind++) {
        CCPMMeter *p=[CCPMMeter new];[p setActive:YES];
        p->_modern=kind;p->_captured=p->_paced=YES;
        p->_lastExternal=p->_lastDirect=p->_started=tick;
        unsigned bins=kind?64:72;
        for(unsigned size=0;size<2;size++)for(unsigned k=0;k<bins;k++) {
            unsigned n=size?51:24;
            double ring[72],cols[96];
            tick+=33;
            p->_snapshot=(FMFrameSnapshot){.session=p->_session,.received=tick};
            p->_snapshot.frame.metadata=FMFrameID(tick);
            p->_snapshot.frame.words[k/8]=255ull<<((k%8)*8);
            [p copyRingLevels:ring count:72];[p copySpectrum:cols count:n albumBars:NO];
            assert(CCPMPeak(ring,72)>0);
            if(!CCPMPeak(cols,n))missed++;
            all++;
        }
        for(unsigned j=0;j<1000;j++){
            tick+=33;
            supplyMixer79(p,0);p->_snapshot.frame.words[0]=~0ull;
            double ring[72],cols[96];
            [p copyRingLevels:ring count:72];
            tick+=6; // New packet while main thread is drawing the artwork.
            p->_snapshot=(FMFrameSnapshot){.session=p->_session,.received=tick};
            p->_snapshot.frame.metadata=FMFrameID(tick);
            [p copySpectrum:cols count:51 albumBars:NO];
            if(CCPMPeak(ring,72) && !CCPMPeak(cols,51))split++;
            tick+=17;[p copyRingLevels:ring count:72];[p copySpectrum:cols count:51 albumBars:NO];
            assert(!CCPMPeak(ring,72) && !CCPMPeak(cols,51));
        }
        [p->_nativeWave stop];
    }
    printf("Single-band tests with empty columns %u/%u, split-frame mismatches %u/2000.\n",missed,all,split);
    if(TEST_V79)assert(!missed && !split);
    packetMode=NO;
}

static void checkRequests79(void) {
    CCPMMeter *p=[CCPMMeter new];[p setActive:YES];
    p->_captured=p->_paced=YES;
    p->_lastExternal=p->_lastDirect=p->_started=tick;
    packetMode=YES;supported=emitWave=provideNative=NO;
    FMLevelBus bus={.capacity=FMMixerWords};
    unsigned words=0;
    double ring[72],cols[96];
    for(unsigned j=0;j<36000;j++) {
        tick+=j%3?33:34;
        uint64_t header=FMFrameID(tick)|((uint64_t)p->_requestedBars<<56);
        words+=FMUsedWords(&bus,header);
        supplyMixer79(p,40+j%19*10);
        p->_snapshot.frame.metadata=header;
        [p copyRingLevels:ring count:72];
        unsigned n=j/150%2?51:24;
        [p copySpectrum:cols count:n albumBars:NO];
        assert(p->_chosen==CCPMDirect && CCPMPeak(ring,72)>0);
        if (TEST_V79) assert(CCPMPeak(cols,n)>0);
    }
    printf("v%d recording, 36000 changing packets and 239 resizes, modeled data words at requested widths %u.\n",TEST_V80?80:TEST_V79?79:78,words);
    assert(TEST_V79?words==324000:words>480000);
    MBInput input;
    for(unsigned j=0;j<45;j++) {
        tick+=33;supplyMixer79(p,j+1);
        if(j) {
            p->_snapshot.frame.metadata|=48ull<<56;
            p->_snapshot.frame.words[11]=0x80402010;
            float data[4]={.5f,.5f,.5f,.5f};
            p->_snapshot.frame.words[CCPMRMSWord]=CCPMEncodeRMS(data,4,p->_snapshot.frame.metadata);
        }
        [p copyRingLevels:ring count:72];[p copyBarInput:&input];
        [p copySpectrum:cols count:51 albumBars:YES];
        assert(p->_requestedBars==48);
        if(j) assert(input.rms>.49 && input.rms<.51 && input.v[16]>0);
    }
    for(unsigned j=0;j<36;j++) {
        tick+=33;supplyMixer79(p,64);
        [p copyRingLevels:ring count:72];[p copySpectrum:cols count:51 albumBars:NO];
        assert(p->_chosen==CCPMDirect && CCPMPeak(ring,72)>0);
    }
    if(TEST_V79)assert(p->_flat && !p->_requestedBars);
    p->_captured=p->_paced=NO;
    for(unsigned j=0;j<15;j++) {
        tick+=17;supplyMixer79(p,j+1);
        [p copyRingLevels:ring count:72];[p copySpectrum:cols count:51 albumBars:NO];
    }
    assert(p->_requestedBars==51);
    tick+=120;[p copyRingLevels:ring count:72];
    assert(CCPMPeak(ring,72)>0);
    tick++;[p copySpectrum:cols count:51 albumBars:NO];[p copyBarInput:&input];
    if(TEST_V79) {
        assert(!CCPMPeak(cols,51));
        for(unsigned i=0;i<MBBands;i++)assert(!input.v[i]);
    }
    [p copyRingLevels:ring count:72];
    assert(!CCPMPeak(ring,72));
    [p->_nativeWave stop];packetMode=NO;
    puts("PASS custom 48-band RMS, steady tone and 120/121 ms edge, normal width restored.");
}

// Feed actual PCM through the same width requested on the previous tick.
// Only clock, IPC and display scheduling are simulated. Test both 30 and
// 20 Hz when expanded, real stops, and the first packet after each stop.
static void checkSignal79(void) {
    packetMode=YES;provideNative=supported=emitWave=NO;
    CCPMMeter *p=[CCPMMeter new];[p setActive:YES];
    p->_captured=p->_paced=YES;
    p->_lastExternal=p->_lastDirect=p->_started=tick;
    double ring[72],cols[96],prev[72]={0},env[72]={0},response[72],before=0,birth=0;
    unsigned active=0,quiet=0,gaps=0,moved=0,requests=0,all=0,resumed=0,recoveries=0;
    unsigned wide=0,warm=0;bool priorQuiet=false;
    FMLegacyPrepare(&dsp);
    for (unsigned sec=0;sec<1200;sec++){
        bool large=sec/5%2;
        unsigned hz=large && sec/20%2?20:30;
        for(unsigned j=0;j<hz;j++){
            all++;wide+=large;warm+=hz==20;
            tick+=1000*(j+1)/hz-1000*j/hz;
            float x[512]={0};
            bool mute=sec%29==28;
            if(!mute) for (unsigned k=0;k<512;k++){
                unsigned base=sec*24000+j*(24000/hz);
                x[k]=windows?samples[(base+k)%(800*windows)]/32768.f:.24*sin(.014*(1+all%27)*k);
            }
            unsigned width=p->_requestedBars,n=large?51:24;
            p->_snapshot=(FMFrameSnapshot){.session=p->_session,.received=tick};
            assert(FMLegacyAnalyze(&dsp,x,512,width,FMFrameID(tick),&p->_snapshot.frame));
            bool energy=false;
            for(unsigned i=0;i<9;i++)energy|=p->_snapshot.frame.words[i]!=0;
            [p copyRingLevels:ring count:72];[p copySpectrum:cols count:n albumBars:NO];
            double peak=CCPMPeak(ring,72),spectrum=CCPMPeak(cols,n),e=0;
            for(unsigned t=0;t<(hz==20?3:2);t++)e=FMRingEnvelope(env,ring,response);
            double v=CCPMParticleLevel(e,peak);
            unsigned sparks=CCPMSparkBudget(20,v,before,tick*.001-birth,!birth);
            if (energy) {
                active++;
                gaps+=!peak || !spectrum;
                moved+=!!memcmp(ring,prev,sizeof(prev));
                if(priorQuiet){recoveries++;resumed+=peak && spectrum;}
                if(sparks){requests+=sparks;birth=tick*.001;}
            } else {
                quiet++;
                assert(!peak && !spectrum && !sparks);
            }
            before=v;priorQuiet=!energy;
            memcpy(prev,ring,sizeof(prev));
        }
    }
    printf("v%d 1200 s PCM replay %u ticks, %u expanded, %u at 20 Hz, %u audible, %u changing ring, %u empty ring or columns, %u particle requests, %u silent, first packet restored %u/%u.\n",TEST_V80?80:TEST_V79?79:78,all,wide,warm,active,moved,gaps,requests,quiet,resumed,recoveries);
    assert(all==33000 && wide==15000 && warm==6000 && active+quiet==all);
    if(TEST_V79)assert(!gaps && recoveries==resumed);
    [p->_nativeWave stop];packetMode=NO;
}
