"""Accelerated PCM replay. Requires an audible mono signed-16 WAV at 24 kHz.
Uses production DSP, mixer, packet checks and source policy. AudioUnit, IPC,
clock, interruption and UI scheduling are host simulations, not device metrics.
Run python3 Tests/endurance74.py file.wav [path-to-v73-for-baseline]
"""
import ast,os,subprocess,sys,tempfile,wave
from pathlib import Path
root=Path(__file__).resolve().parents[1]
def literal(name,key):
    return next(ast.literal_eval(s.value) for s in ast.parse((root/'Tests'/name).read_text()).body
        if isinstance(s,ast.Assign) and isinstance(s.targets[0],ast.Name) and s.targets[0].id==key)
with wave.open(sys.argv[1],'rb') as w:
    assert (w.getsampwidth(),w.getframerate(),w.getnchannels())==(2,24000,1)
    data=w.readframes(min(w.getnframes(),24000*60))
pre=literal('AlbumRoute.py','pre')
audio=literal('audio_input70.py','body')
base=Path(sys.argv[2]).resolve() if len(sys.argv)>2 else root
before=int(base!=root)
print(next(x for x in (base/'control').read_text().splitlines() if x.startswith('Version:')),flush=True)
src=(base/'Audio/CCPMMixer.m').read_text()
mixer=src[src.index('typedef OSStatus'):src.index('__attribute__((constructor))')]
body=audio[:audio.index('    printf("source_samples')]+r"""
    uint64_t start=1000000,seq=0,seen=0;
    const unsigned seconds=7200;
    double peak=0;
    unsigned sample=0,normal=0,capture=0,small=0,large=0,changed=0,expected=0;
    unsigned tag=0,late=0,firstSkip=0;
    unsigned gaps=0,resumes=0,expired=0,flips=0,accepted=0,without=0;
    uint64_t greatestAge=0;
    bool wasGap=false,wasRecording=false;
    unsigned width=0;
    testTime=start*1000000;
    assert(!CCPMInitialize(6));
    for(unsigned sec=0;sec<seconds;sec++){
        bool record=(sec/30)%2!=0;
        unsigned hz=record?30:60;
        if(wasRecording!=record)flips++;
        wasRecording=record;
        bool expanded=((sec/7)%2)!=0;
        unsigned wanted=expanded?51:24;
        if(width!=wanted){width=wanted;changed++;}
        unsigned n=24000/hz;
        int next=(sec/13)%2?12:0;
        if(scenario!=next){
            scenario=next;
            assert(changedProc);changedProc(context,6,3,4,0);
        }
        bool gap=sec%47>=45;
        if(gap&&!wasGap)gaps++;
        for(unsigned k=0;k<hz;k++){
            uint64_t ms=start+sec*1000+k*1000/hz;
            testTime=ms*1000000;
            if(k%(hz/3)==0){
                assert(!notify_set_state(bus.demand,CCPMDemand(ms,width,record)));
                FMUpdateDemand(true);
            }
            assert(requested && savePower==record);
            float a[800]={0},b[800];
            int16_t pairs[1600];
            for(unsigned i=0;i<n;i++){
                int16_t x=samples[sample++];
                if(sample==length)sample=0;
                b[i]=x/32768.f;pairs[2*i]=0;pairs[2*i+1]=x;
            }
            AudioBufferList packet={2,{{1,n*4,a},{1,n*4,b}}};
            if(scenario==12)packet=(AudioBufferList){1,{{2,n*4,pairs}}};
            UInt32 flags=kAudioUnitRenderAction_PostRender;
            if(!gap){
                insidePost=1;listener(context,&flags,NULL,0,n,&packet);insidePost=0;
                expected++;
                if(record)++capture;else ++normal;
                if(expanded)++large;else ++small;
            }
            testTime+=1000000;FMUpdateDemand(false);
            FMLegacyFrame result={0};
            bool got=FMReadNew(&bus,seq,result.words,&result.metadata);
            if(got) {
                assert(!gap && (result.metadata>>56)==wanted);
                uint64_t t=FMFrameTime(result.metadata,start,ms+1);
                assert(t==ms);
                seq=result.metadata&FMSequenceMask;
                float ring[72],bars[96],shaped[72],cols[96];
                FMLegacyUnpack(&result,ring,bars);FMRingShape(ring,shaped);
                FMBarShape(bars,cols,width);double raw[72];
                for(int j=0;j<72;j++)raw[j]=shaped[j];
                peak=CCPMPeak(raw,72);
                for(unsigned j=0;j<width;j++)assert(isfinite(cols[j]));
                seen=t;accepted++;
            }
            if(!gap && !got){++without;if(!k && record && sec%30==0)++firstSkip;}
            enum CCPMSource pick=CCPMSelectSource(true,ms+1,start,seen,peak,0,0,126);
            if(!gap && wasGap && !k){assert(got);resumes++;}
            if(pick==CCPMDirect){
                assert(seen && ms+1-seen<=(BEFORE?240:120));
                if(ms+1-seen>120)late++;
                if(greatestAge<ms+1-seen)greatestAge=ms+1-seen;
            }else{
                if(pick==CCPMTempo)++tag;
                else assert(pick==CCPMSilence || pick==CCPMWaiting);
            }
            if(gap && ms+1-seen>(BEFORE?240:120)){
                assert(!got && pick!=CCPMDirect);expired++;
            }
        }
        wasGap=gap;
    }
    assert(!notify_set_state(bus.demand,0));FMUpdateDemand(true);
    assert(!requested && !slot.count && expected==normal+capture && expected==small+large);
    assert(accepted+without==expected && expired>0 && resumes==gaps);
    printf("seconds=%u capture_changes=%u width_changes=%u normal=%u capture=%u small=%u large=%u\n",seconds,flips,changed-1,normal,capture,small,large);
    printf("windows=%u packets=%u cadence_skips=%u outages=%u resumed=%u expired_rejected=%u largest_used_age_ms=%llu\n",expected,accepted,without,gaps,resumes,expired,(unsigned long long)greatestAge);
    printf("skips_at_capture_start=%u packets_used_after_120ms=%u tempo_only_ticks_at_test_tag_126=%u\n",firstSkip,late,tag);
    assert(without==firstSkip);
    if(!BEFORE)assert(!without && !late && !tag);
    puts("PASS accelerated two-hour mixed replay, repeated PCM, mock clock, audio route and notification transport");
}
"""
with tempfile.TemporaryDirectory() as tmp:
    exe=Path(tmp)/'endurance'
    subprocess.run(['cc','-O2','-DCURRENT=1','-DBEFORE='+str(before),'-Wall','-Wextra','-Werror','-std=c11','-no-pie',
        '-fsanitize=address,undefined','-fno-sanitize-recover=all','-I'+str(base/'Audio'),
        '-I'+str(root/'Tests/Fakes'),'-x','c','-','-o',str(exe),'-lm'],input=(pre+mixer+body).encode(),check=True)
    subprocess.run([str(exe)],input=data,env={**os.environ,'ASAN_OPTIONS':'detect_leaks=0'},check=True)
