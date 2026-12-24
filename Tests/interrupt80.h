// Drive the actual Objective-C meter with the same delayed packets in both
// revisions. Only the platform object and delivery time are substituted.
static void stalls80(unsigned hz,unsigned kind) {
    CCPMMeter *p=[CCPMMeter new];[p setActive:YES];
    p->_captured=p->_paced=YES;
    p->_lastExternal=p->_lastDirect=p->_started=tick;
    packetMode=emitWave=supported=YES;provideNative=NO;
    unsigned missed=0,held=0,chosen=0,wrong=0,returns=0,overdue=0,flips=0,primary=0,steps=0,requests=0;
    double ring[72],last[72]={0},cols[96],oldCols[96]={0},previous=0,birth=0,history[72]={0},response[72];
    enum CCPMSource prior=CCPMWaiting;
    unsigned prevWidth=0;
    for(unsigned j=0;j<1200*hz;j++) {
        tick+=1000*(j+1)/hz-1000*j/hz;
        supply(j);
        unsigned part=j%(10*hz);
        bool sparse=part>=2*hz && part<9*hz;
        bool deliver=!sparse || (kind==1 && part%(hz/5)==0) || (kind==2 && part%(hz/5)==0);
        if(deliver)supplyMixer79(p,kind==1&&sparse?136:(61+j%19*9));
        unsigned n=((j/(5*hz))%2)?51:24;
        [p copyRingLevels:ring count:72];[p copySpectrum:cols count:n albumBars:NO];
        double peak=CCPMPeak(ring,72),sp=CCPMPeak(cols,n);
        double e=FMRingEnvelope(history,ring,response),v=CCPMParticleLevel(e,peak);
        unsigned spark=CCPMSparkBudget(20,v,previous,tick*.001-birth,!birth);
        if (spark) {birth=tick*.001;requests+=spark;}
        if (!peak) assert(!spark);
        if (p->_chosen==CCPMDirect && !CCPMRecent(tick,p->_lastUpdate,120))overdue++;
        if (p->_chosen==CCPMLocal && !CCPMLocalCurrent(p->_nativeFrame,tick))overdue++;
        if(sparse) {
            steps++;
            if(!peak || !sp)missed++;
            if(peak && !memcmp(last,ring,sizeof(last))) held++;
            if(n==prevWidth && sp && !memcmp(oldCols,cols,n*sizeof(double)))wrong++;
            if(p->_chosen==CCPMLocal) chosen++;
            if(p->_chosen!=prior)flips++;
        }
        if (part==9*hz+2 && p->_chosen==CCPMDirect && peak && sp)returns++;
        if (part>=hz && part<2*hz && peak && sp && p->_chosen==CCPMDirect)primary++;
        prior=p->_chosen;
        previous=v;prevWidth=n;
        memcpy(last,ring,sizeof(last));memcpy(oldCols,cols,n*sizeof(double));
    }
    printf("v%d %u Hz %s: %u interruption ticks, blank %u, duplicate ring %u, duplicate columns %u, local %u, switches %u, recovery %u/120, expired %u, particle requests %u.\n",TEST_V80?80:79,hz,
        kind==0?"missing":kind==1?"5 Hz identical":"5 Hz varying",steps,missed,held,wrong,chosen,flips,returns,overdue,requests);
    assert(!overdue && primary==120*hz && returns==120 && requests>0);
    if(TEST_V80)assert(!missed && held<=240 && wrong<=240 && flips<=120);
    [p->_nativeWave stop];assert(opened==closed);packetMode=supported=emitWave=NO;
}
static void layered80(unsigned hz,bool native) {
    CCPMLocalWave *r=[CCPMLocalWave new];
    provideNative=native;emitWave=supported=YES;
    WaveData *dynamic=waveform;
    WaveData *frozen=[WaveData new];frozen->levels=[NSArray new];
    for(unsigned i=0;i<72;++i)frozen->levels->items[i]=[NSNumber new];
    analyzer=[MockAnalyzer new];analyzerWave=dynamic;
    unsigned gaps=0,held=0,live=0,turns=0;
    float old[72]={0};
    for(unsigned j=0;j<hz*600;j++) {
        unsigned k=j%(hz*4);
        tick+=1000*(j+1)/hz-1000*j/hz;
        waveform=dynamic;supply(j);
        if (native) {
            if(feedOpen && k<hz*2) {
               float input[72];for(unsigned i=0;i<72;i++)input[i]=dynamic->levels->items[i]->v;
               assert(CCPMNativePush(&capturedSlot,input,72,48000,tick,YES));
            }
        } else {
            if(k==2*hz-1)for(unsigned i=0;i<72;++i)frozen->levels->items[i]->v=dynamic->levels->items[i]->v;
            if(k>=2*hz)waveform=frozen;
            if(k==0 && r->_owned)[r closeController];
        }
        CCPMLocalProfile *q=[r readAt:tick paced:YES];
        if(k>=hz*2) {
            turns++;
            if(!q)gaps++;
            else {
                assert(CCPMLocalCurrent(q,tick));
                live+=q->acquired==tick;
                held+=!memcmp(old,q->ring,sizeof(old));
            }
        }
        if(q)memcpy(old,q->ring,sizeof(old));
    }
    printf("v%d %u Hz %s outage with live analyzer: %u ticks, blank %u, held %u, current %u.\n",TEST_V80?80:79,hz,native?"FFT":"controller",turns,gaps,held,live);
    if(TEST_V80)assert(!gaps && held<=300 && live>=turns-300);
    waveform=dynamic;[r stop];assert(opened==closed && !feedOpen);
    analyzer=analyzerWave=nil;provideNative=supported=emitWave=NO;
}
static void jitter80(void) {
    const unsigned times[6]={28,38,30,37,29,38};
    CCPMLocalWave *r=[CCPMLocalWave new];
    emitWave=supported=YES;provideNative=NO;
    unsigned fresh=0,blank=0,updates=0;
    for(unsigned j=0;j<36000;j++) {
        tick+=times[j%6];supply(j);
        CCPMLocalProfile *q=[r readAt:tick paced:YES];
        if(!q)blank++;else fresh+=q->acquired==tick;
    }
    [r stop];r=[CCPMLocalWave new];
    for(unsigned j=0;j<12000;j++){
        tick+=1000*(j+1)/120-1000*j/120;supply(j);
        CCPMLocalProfile *q=[r readAt:tick paced:YES];
        updates+=q && q->acquired==tick;
    }
    [r stop];assert(opened==closed);
    printf("v%d controller with jitter 28-38ms fresh=%u/36000 blank=%u. 120 Hz offers in 100s accepted=%u.\n",TEST_V80?80:79,fresh,blank,updates);
    if(TEST_V80)assert(blank==1 && fresh==35999 && updates>=2999 && updates<=3001);
    emitWave=supported=NO;
}
static void delayed80(void) {
    CCPMMeter *p=[CCPMMeter new];[p setActive:YES];
    p->_captured=p->_paced=YES;
    p->_lastExternal=p->_lastDirect=p->_started=tick;
    packetMode=YES;provideNative=emitWave=supported=NO;
    unsigned stale=0,lost=0,changed=0;
    for(unsigned j=0;j<4000;j++) {
        double r[72],c[96],saved[72];
        tick+=230;supplyMixer79(p,54+j%162);
        [p copyRingLevels:saved count:72];
        assert(CCPMPeak(saved,72)>0 && p->_chosen==CCPMDirect);
        uint64_t good=tick;
        tick+=36;
        supplyMixer79(p,231);
        // Stale but within the bus retention period, older but still
        // within 120 ms, wrong session, or a sample dated in the future.
        unsigned type=j%4;
        p->_snapshot.received=type==0?good-100:type==1?good-50:type==2?tick:tick+1;
        p->_snapshot.frame.metadata=FMFrameID(p->_snapshot.received);
        if(type==2)p->_snapshot.session++;
        [p copyRingLevels:r count:72];[p copySpectrum:c count:51 albumBars:NO];
        lost+=!CCPMPeak(r,72) || !CCPMPeak(c,51);
        stale+=p->_lastUpdate<good;
        changed+=!!memcmp(r,saved,sizeof r);
        p->_snapshot=(FMFrameSnapshot){0};
        tick=good+121;
        [p copyRingLevels:r count:72];[p copySpectrum:c count:24 albumBars:NO];
        assert(!CCPMPeak(r,72) && !CCPMPeak(c,24));
    }
    printf("v%d reordered, expired, foreign-session and future packets. %u/4000 rollbacks, %u changes, %u gaps. All 4000 expired inputs released.\n",TEST_V80?80:79,stale,changed,lost);
    if(TEST_V80)assert(!stale && !changed && !lost);
    [p->_nativeWave stop];assert(opened==closed);packetMode=NO;
}
static void run80(void) {
    delayed80();
    jitter80();
    for(unsigned hz=20;hz<=30;hz+=10){
        for(unsigned i=0;i<3;i++)stalls80(hz,i);
        layered80(hz,YES);layered80(hz,NO);
    }
}
