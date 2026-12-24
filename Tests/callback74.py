"""Counter-check the aligned window test on independent audio and publisher clocks.
Exercise the actual mixer. The 44.1 and 48 kHz timings, render callbacks, signal and IPC
are synthetic. No iOS scheduling, sleep, GPU or battery model is involved.
python3 Tests/callback74.py [old-source-root]
"""
import ast,subprocess,sys,tempfile,os
from pathlib import Path
root=Path(__file__).resolve().parents[1]
p=ast.parse((root/'Tests/AlbumRoute.py').read_text())
stub=next(ast.literal_eval(s.value) for s in p.body if isinstance(s,ast.Assign)
          and isinstance(s.targets[0],ast.Name) and s.targets[0].id=='pre')
stub=stub.replace("static void dispatch_source_set_timer(int a,uint64_t b,uint64_t c,uint64_t d){(void)a;(void)b;(void)c;(void)d;}","""static uint64_t firstNs,intervalNs;
static void dispatch_source_set_timer(int a,uint64_t b,uint64_t c,uint64_t d){(void)a;firstNs=b;intervalNs=c;(void)d;}""")
main=r'''
#include <stdio.h>
int main(void) {
    (void)FMRender;originalRender=driver;originalInitialize=initDriver;demandEvents=true;
    failAfter=failWrite=failRead=replaceOnRead=-1;
    assert(FMOpenBus(&bus,true));FMLegacyPrepare(&dsp);
    unsigned sizes[]={64,128,240,256,480,512,960,1024};
    scenario=0;testTime=1000000000000ULL;
    assert(!CCPMInitialize(8));
    uint64_t seq=0;
    const unsigned rates[]={44100,48000};
    for(unsigned ri=0;ri<2;ri++) {
    unsigned rate=rates[ri],step=rate/60;
    printf("rate=%u\n",rate);
    for(unsigned i=0;i<sizeof(sizes)/sizeof(sizes[0]);i++){
        unsigned n=sizes[i],good=0,repeat=0,age=0,oldest=0,peakGap=0;
        unsigned firstAge=0,firstCount=0;
        float tone[1024],empty[1024]={0};
        for(unsigned k=0;k<n;k++)tone[k]=.36f*sinf(.23f*k);
        AudioBufferList streams={2,{{1,n*4,empty},{1,n*4,tone}}};
        UInt32 flags=kAudioUnitRenderAction_PostRender;
        for(unsigned p=0;p<96;p++){
            uint64_t base=1000000+6000000*ri+5000*(i*100+p);
            testTime=base*1000000;
            assert(!notify_set_state(bus.demand,CCPMDemand(base,24,false)));FMUpdateDemand(true);
            unsigned begin=n*p/96,render=begin,publish=step,boundary=rate/2+((p*239)%step);
            uint64_t previous=0;
            bool recording=false,first=false;
            for(;;){
                unsigned cursor=render<publish?render:publish;
                if(!recording && cursor>=boundary){
                    testTime=base*1000000+boundary*1000000000ULL/rate;
                    assert(!notify_set_state(bus.demand,CCPMDemand(FMNowMS(),51,true)));FMUpdateDemand(true);
                    assert(intervalNs==1000000000/30 && firstNs>0 && firstNs<=intervalNs);
                    recording=true;first=true;publish=boundary+(unsigned)((firstNs*rate+500000000)/1000000000);continue;
                }
                if(cursor>=rate)break;
                testTime=base*1000000+cursor*1000000000ULL/rate;
                if(cursor==render){
                    insidePost=1;listener(context,&flags,NULL,0,n,&streams);insidePost=0;
                    render+=n;continue;
                }
                FMUpdateDemand(false);
                FMLegacyFrame frm={0};uint64_t now=FMNowMS();
                if(FMReadNew(&bus,seq,frm.words,&frm.metadata)){
                    seq=frm.metadata&FMSequenceMask;
                    uint64_t stamp=FMFrameTime(frm.metadata,base,now);assert(stamp && stamp>=previous);
                    unsigned a=now-stamp;
                    if(a>oldest)oldest=a;
                    if(previous && stamp-previous>peakGap)peakGap=stamp-previous;
                    previous=stamp;
                    if(first){firstCount++;firstAge+=a;}
                    age+=a;good++;
                }else repeat++;
                first=false;
                publish+=recording?2*step:step;
            }
            assert(!notify_set_state(bus.demand,0));FMUpdateDemand(true);assert(!requested);
        }
        assert(good && firstCount && oldest<=120 && peakGap<=120);
        printf("block=%4u commits=%u no_new=%u first_fresh=%u/96 first_mean_age_ms=%.2f avg_age_ms=%.2f max_age_ms=%u longest_delta_ms=%u\n",
            n,good,repeat,firstCount,firstAge/(double)firstCount,age/(double)good,oldest,peakGap);
    }
    }
}
'''
for source in [*sys.argv[1:],root]:
    base=Path(source).resolve()
    code=(base/'Audio/CCPMMixer.m').read_text()
    code=code[code.index('typedef OSStatus'):code.index('__attribute__((constructor))')]
    # The fake ASBD is float planar for both rates. Use the rate to set the callback clock.
    print(next(x for x in (base/'control').read_text().splitlines() if x.startswith('Version:')),flush=True)
    with tempfile.TemporaryDirectory() as td:
        exe=Path(td)/'cb'
        subprocess.run(['cc','-DCURRENT=1','-std=c11','-O2','-Wall','-Wextra','-Werror','-no-pie',
            '-fsanitize=address,undefined','-fno-sanitize-recover=all',
            '-I'+str(base/'Audio'),'-I'+str(root/'Tests/Fakes'),'-x','c','-','-o',str(exe),'-lm'],
            input=(stub+code+main).encode(),check=True)
        subprocess.run([str(exe)],env={**os.environ,'ASAN_OPTIONS':'detect_leaks=0'},check=True)
