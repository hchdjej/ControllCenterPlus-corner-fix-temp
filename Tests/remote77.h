// Inject profiles into the production snapshot consumer. Exercise the
// primary and secondary MediaRemoteUI paths with real changing levels,
// old senders that replay a frozen row under new timestamps, and recovery.
static void checkRemote(BOOL primary) {
    CCPMMeter *panel=[CCPMMeter new];packetMode=YES;
    [panel setActive:YES];panel->_modern=primary;
    panel->_canProbe=!primary;panel->_paced=panel->_captured=YES;
    panel->_lastExternal=panel->_lastDirect=panel->_started=tick;
    supported=emitWave=YES;
    CCPMMeasured producer={0};
    FMProfile fresh={0},held={0};
    double levels[72],cols[96],last[72]={0},env[72]={0},smoothed[72];
    double prior=0,lastSpark=0;
    unsigned moved=0,current=0,back=0,remoteUsed=0,births=0,changes=0;
    unsigned total=2400,firstLocal=0,distinctBars=0,missing=0;
    double oldCols[96]={0};
    const char *path=getenv("CCPM_TEST_TRACE");
    FILE *trace=path && !primary?fopen(path,"w"):NULL;
    enum CCPMSource source=primary?CCPMDirect:CCPMWave;
    for(unsigned j=0;j<total;j++) {
        tick+=j%3==0?34:33;
        supply(j);float input[72];
        for(int k=0;k<72;k++) input[k]=((WaveData *)waveform)->levels->items[k]->v;
        assert(CCPMMeasure(&producer,input,72,0,false,true,tick*.001,FMFrameID(tick),&fresh));
        if(j==500)held=fresh;
        BOOL repeat=j>=500 && j<1500;
        // One source is fixed, the other has music. Remove the alternate
        // at 1500 to force recovery when the system stream starts moving.
        if(j==1500)emitWave=NO;
        FMProfile src=repeat?held:fresh;
        src.metadata=FMFrameID(tick)|(src.metadata&~FMSequenceMask);
        CCPMMeter *p=primary?panel:panel->_alternate;
        if(p && p->_active){
            p->_snapshot.session=p->_session;p->_snapshot.received=tick;
            p->_snapshot.frame.metadata=src.metadata;
            memcpy(p->_snapshot.frame.words,src.words,sizeof(src.words));
        }
        unsigned n=(j/30)%2?51:24;
        [panel copyRingLevels:levels count:72];
        [panel copySpectrum:cols count:n albumBars:j%2];
        double pk=CCPMPeak(levels,72),energy=FMRingEnvelope(env,levels,smoothed);
        if(j>0 && j%30==0) changes++;
        if (repeat && panel->_chosen==CCPMLocal && !firstLocal)firstLocal=j;
        if (trace) {
            double avg=0.;
            for(unsigned k=0;k<72;k++) avg+=levels[k]/72.;
            fprintf(trace,"%u %u %.6f %.6f %.6f %u %u\n",j,n,avg,CCPMPeak(cols,n),CCPMParticleLevel(energy,pk),panel->_chosen,panel->_flat);
        }
        if(j>=530 && j<1500) {
            if (j%30 && memcmp(cols,oldCols,n*sizeof(double))!=0)distinctBars++;
            if(panel->_chosen==CCPMLocal)current++;
            if(memcmp(last,levels,sizeof(last))!=0 && pk && CCPMPeak(cols,n)>0) moved++;
            double t=tick*.001,phase=CCPMParticleLevel(energy,pk);
            unsigned b=CCPMSparkBudget(20,phase,prior,t-lastSpark,!lastSpark);
            if(b)lastSpark=t;
            births+=b;prior=phase;
        }
        if(j>=500 && (!pk || !CCPMPeak(cols,n))) missing++;
        if(j>=1510 && panel->_chosen==source && pk && CCPMPeak(cols,n)) back++;
        if(j<500 && panel->_chosen==source && pk && CCPMPeak(cols,n)) remoteUsed++;
        memcpy(last,levels,sizeof(last));memcpy(oldCols,cols,n*sizeof(double));
    }
    printf("v%d MediaRemoteUI %s: live before %u/500, local %u/970, changing ring + nonzero spectrum %u/970, particles %u requested, restored %u/890, %u resizes.\n",TEST_V80?80:TEST_V79?79:TEST_V78?78:TEST_V77?77:76,primary?"primary":"secondary",remoteUsed,current,moved,births,back,changes);
    if(trace)fclose(trace);
    printf("Missing frames during repeated packets and recovery: %u.\n",missing);
    assert(missing==0);
    printf("First local frame after repeat began: %d. Spectrum changes at a fixed width: %u.\n",
           firstLocal?(int)firstLocal-500:-1,distinctBars);
    assert(TEST_V77?(distinctBars>910 && firstLocal>=506 && firstLocal<=510):(!distinctBars && !firstLocal));
    assert(remoteUsed>=495 && back>=888 && changes==79);
    if(TEST_V77)assert(current>=968 && moved>950 && births>0);
    else assert(current==0 && moved==0);
    [panel->_nativeWave stop];assert(opened==closed);
    packetMode=NO;
}
