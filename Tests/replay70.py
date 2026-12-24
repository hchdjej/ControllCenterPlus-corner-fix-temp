"""Run the actual mixer and DSP through synthetic render and notify callbacks.
Pass --baseline ../old69 to measure the old behaviour in the same harness.
Only the duration and 25-column geometry come from the submitted recording.
"""
from pathlib import Path
import ast, os, tempfile, subprocess, sys
root=Path(__file__).resolve().parents[1]
baseline=len(sys.argv)==3 and sys.argv[1]=='--baseline'
src=Path(sys.argv[2]).resolve() if baseline else root
p=ast.parse((root/'Tests/AlbumRoute.py').read_text())
stub=next(ast.literal_eval(s.value) for s in p.body if isinstance(s,ast.Assign)
          and isinstance(s.targets[0],ast.Name) and s.targets[0].id=='pre')
code=(src/'Audio/CCPMMixer.m').read_text()
code=code[code.index('typedef OSStatus'):code.index('__attribute__((constructor))')]
# Drive real iOS-side code with variable input block sizes and non-integer cadence.
body=r"""
#include <stdio.h>
int main(void){
    (void)FMRender;originalRender=driver;originalInitialize=initDriver;demandEvents=true;
    failAfter=failWrite=failRead=replaceOnRead=-1;
    assert(FMOpenBus(&bus,true));FMLegacyPrepare(&dsp);
    float left[512],right[512],pair[1024];int16_t packed[1024]={0};
    const char *names[]={"stereo-right","offset-left","noise-left","packed-offset","silent","DC-only","busy-route","ordinary","format-switch"};
    for(int i=0;i<9;i++){
        unsigned got=0,audible=0,changing=0,updates=0,stalled=0,last=0;
        uint64_t seq=sharedState[bus.meta]&FMSequenceMask,old=0,start=100000+i*10000;
        scenario=i==3?14:0;
        testTime=start*1000000; assert(!CCPMInitialize(40+i));
        for(unsigned j=0;j<320;j++){
            uint64_t t=start+(1000ull*j+30)/60;
            bool rec=i!=7;
            testTime=t*1000000;
            if(j%20==0){
                assert(!notify_set_state(bus.demand,CCPMDemand(t,25,rec)));
                FMUpdateDemand(true);assert(requested && barCount==25);
            }
            unsigned n=j<100?512:j<210?128:256;
            for(unsigned k=0;k<n;k++){
                left[k]=i==1?1e-10f:i==2?(k&1?1e-10f:-1e-10f):i==5?.002f:0;
                right[k]=(i==4 || i==5)?0:.10f*sinf((.10f+.001f*(j%91))*k);
                pair[2*k]=.20f;pair[2*k+1]=right[k];packed[2*k+1]=(int16_t)(right[k]*32767);
            }
            AudioBufferList buffers={2,{{1,n*4,left},{1,n*4,right}}};
            if(i==3)buffers=(AudioBufferList){1,{{2,n*8,pair}}};
            if(i==8 && j>=160){
                scenario=12;
                if(j==160 && changedProc) {
                    changedProc(context,40+i,3,4,0);
                    changedProc(context,40+i,3,4,1);
                }
                buffers=(AudioBufferList){1,{{2,n*4,packed}}};
            }
            UInt32 flags=kAudioUnitRenderAction_PostRender;
            insidePost=1;
            if(i==6){
                AudioBufferList blank={2,{{1,n*4,left},{1,n*4,left}}};
                listener(context,&flags,NULL,0,n,&blank);
            }
            assert(!listener(context,&flags,NULL,0,n,&buffers));insidePost=0;
            if(rec && j%2) continue;
            updates++;
            testTime+=1000000;
            FMUpdateDemand(false);
            FMLegacyFrame pkt={0};
            if(FMReadNew(&bus,seq,pkt.words,&pkt.metadata)){
                got++;seq=pkt.metadata&FMSequenceMask;
                assert(pkt.metadata>>56==25);
                assert(FMFrameTime(pkt.metadata,start,t+1)>0);
                uint64_t v=0,h=0;
                for(unsigned k=9;k<13;k++){ v|=pkt.words[k];h=h*1009+pkt.words[k]; }
                if(v){audible++; if(h!=old) changing++; old=h;last=j;}
            }
            if(j>last+15)stalled++;
        }
        printf("case=%-14s polls=%u frames=%u nonzero=%u changes=%u stale_ticks=%u\n",
            names[i],updates,got,audible,changing,stalled);
        fflush(stdout);
#if !BEFORE
        if(i==4||i==5){assert(!audible && got && got<70);}
        else { assert(!stalled && audible>=updates*95/100 && changing>updates/2); }
#endif
        assert(!notify_set_state(bus.demand,0));FMUpdateDemand(true);assert(!requested);
#if !BEFORE
        assert(!slot.count);
        for(unsigned x=0;x<FMFFTSize;x++)assert(!slot.samples[x]);
#endif
    }
}
"""
with tempfile.TemporaryDirectory() as tmp:
    exe=Path(tmp)/'simulate'
    subprocess.run(['cc','-DCURRENT=1','-DBEFORE='+str(int(baseline)),'-std=c11','-O2',
        '-Wall','-Wextra','-Werror','-no-pie','-fsanitize=address,undefined',
        '-fno-sanitize-recover=all','-I'+str(src/'Audio'),'-I'+str(src/'Tests/Fakes'),
        '-x','c','-','-o',str(exe),'-lm'],input=(stub+code+body).encode(),check=True)
    subprocess.run([str(exe)],env={**os.environ,'ASAN_OPTIONS':'detect_leaks=0'},check=True)
