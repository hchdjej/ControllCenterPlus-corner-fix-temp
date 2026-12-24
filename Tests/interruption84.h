// Simulated clock and local measurement provider. The actual shipping
// Objective-C meter selects the source and projects the two consumers.
static void capture84(unsigned hz) {
    unsigned blank=0,stale=0,recovered=0,observed=0,local=0,sparks=0,lag=0;
    unsigned sessions=80;
    for (unsigned trial=0;trial<sessions;trial++) {
        CCPMMeter *m=[CCPMMeter new];[m setActive:YES];
        m->_lastExternal=m->_lastDirect=m->_started=tick;
        packetMode=emitWave=supported=YES;provideNative=NO;
        double ring[72],bars[96],env[72]={0},response[72],last=0,birth=0;
        unsigned long long start=tick;
        unsigned gap=1000+trial%5*160;
        BOOL returned=NO,found=NO;
        unsigned sent=0;
        for (unsigned j=1;j<=hz*4;j++) {
            unsigned ms=(1000*j)/hz;
            tick=start+ms;
            BOOL outage=ms>=gap && ms<gap+900;
            if (ms>=1000 && !m->_captured) { m->_captured=YES; m->_captureSince84=tick; }
            if (ms>=3000) {m->_captured=NO;m->_captureSince84=0;}
            m->_paced=TEST_V84?NO:m->_captured;
            if (!outage && ms>=sent+16) {supplyMixer79(m,40+j%19*10);sent=ms;}
            supply(j);
            unsigned count=(j/(hz/2))%2?24:51;
            [m copyRingLevels:ring count:72];
            [m copySpectrum:bars count:count albumBars:NO];
            double r=CCPMPeak(ring,72),b=CCPMPeak(bars,count);
            double e=FMRingEnvelope84(env,ring,response,CCPFraction84(1./hz));
            double v=CCPMParticleLevel(e,r);
            unsigned spawn=CCPMSparkBudget(20,v,last,tick*.001-birth,!birth);
            if (spawn) birth=tick*.001;
            last=v;
            if (outage) {
                observed++;
                blank+=!r || !b;
                sparks+=spawn;
                if (m->_chosen==CCPMLocal) {
                    if (!found) lag+=ms-gap;
                    found=YES;local++;
                    stale+=!CCPMLocalCurrent(m->_nativeFrame,tick);
                }
                if (m->_chosen==CCPMDirect) stale+=!CCPMRecent(tick,m->_lastUpdate,120);
            }
            if (!returned && ms>=gap+900 && m->_chosen==CCPMDirect && r && b) {returned=YES;recovered++;}
        }
        assert(found);
        [m->_nativeWave stop];assert(opened==closed);
    }
    packetMode=supported=emitWave=NO;
    printf("v%d %u Hz: %u ticks in outages, %u blanks, %u expired, %u/%u restored, %u local, %u particle requests, mean time to first backup %.2f ms.\n",TEST_V84?84:83,hz,observed,blank,stale,recovered,sessions,local,sparks,(double)lag/sessions);
    assert(!stale && recovered==sessions && sparks && local);
    if (TEST_V84) assert(!blank);
}
