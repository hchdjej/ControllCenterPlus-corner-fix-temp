"""Asynchronous mixer/publisher/display cadence models using actual mixer, IPC and FFT.
Input graph, callbacks, timer deadlines and notification registry are synthetic.
"""
from pathlib import Path
import ast,subprocess,tempfile,os
root=Path(__file__).resolve().parents[1]
stub=next(ast.literal_eval(s.value) for s in ast.parse((root/'Tests/AlbumRoute.py').read_text()).body
          if isinstance(s,ast.Assign) and isinstance(s.targets[0],ast.Name) and s.targets[0].id=='pre')
src=(root/'Audio/CCPMMixer.m').read_text()
code=src[src.index('typedef OSStatus'):src.index('__attribute__((constructor))')]
body=r"""
#include <stdio.h>
static uint32_t seed=34122;
static unsigned jitter(unsigned span){seed=seed*1664525u+1013904223u;return (seed>>8)%span;}
int main(void){
    (void)FMRender;originalRender=driver;originalInitialize=initDriver;demandEvents=true;
    failAfter=failWrite=failRead=replaceOnRead=-1;
    assert(FMOpenBus(&bus,true));FMLegacyPrepare(&dsp);
    unsigned total[2]={0},covered[2]={0},maxAge[2]={0},callsMade=0,flips=0;
    for(unsigned round=0;round<50;round++){
        uint64_t base=100000000ULL+22000000ULL*round;
        unsigned hz=round%2?44100:48000,n=64u<<((round/2)%5);
        scenario=0;testTime=base*1000;
        assert(!CCPMInitialize(5));
        float a[1024],b[1024];
        for(unsigned k=0;k<n;k++)a[k]=(k&1)?1.e-10f:-1.e-10f;
        AudioBufferList buffers={2,{{1,n*4,a},{1,n*4,b}}};
        UInt32 flags=kAudioUnitRenderAction_PostRender;
        uint64_t seq=sharedState[bus.meta]&FMSequenceMask,fresh=0;
        unsigned mixer=jitter(2000),timer=4200+jitter(11000),ui=jitter(16000),heartbeat=0,idx=0;
        bool rec=false;
        for(;;) {
            unsigned t=mixer<timer?mixer:timer;
            t=t<ui?t:ui;t=t<heartbeat?t:heartbeat;
            if(t>=20000000)break;
            uint64_t ms=(base+t+500)/1000;testTime=(base+t)*1000;
            if(t==heartbeat){
                bool next=(t>=5000000 && t<15000000);
                if(next!=rec) { flips++;rec=next; }
                assert(!notify_set_state(bus.demand,CCPMDemand(ms,25,rec)));
                FMUpdateDemand(true);
                assert(requested && savePower==rec);
                heartbeat+=340000+jitter(20000);
            }else if(t==mixer){
                for(unsigned k=0;k<n;k++)b[k]=.30f*sinf(.059f*(float)(idx+k))+.08f*cosf(.12f*k);
                idx+=n;
                insidePost=1;listener(context,&flags,NULL,0,n,&buffers);insidePost=0;callsMade++;
                mixer+=(uint64_t)n*1000000/hz+jitter(81)-40;
            }else if(t==timer){
                FMUpdateDemand(false);
                timer+=(rec?33333:16667)+jitter(2001)-1000;
            }else{
                FMLegacyFrame pkt={0};
                if(FMReadNew(&bus,seq,pkt.words,&pkt.metadata)){
                    uint64_t stamp=FMFrameTime(pkt.metadata,base/1000,ms);
                    assert(stamp>=fresh && stamp<=ms);
                    uint64_t value=0;for(int w=9;w<13;w++)value|=pkt.words[w];
                    assert(value && pkt.metadata>>56==25);
                    fresh=stamp;seq=pkt.metadata&FMSequenceMask;
                }
                if(t>=150000){
                    total[rec]++;if(fresh&&ms-fresh<=240)covered[rec]++;
                    assert(fresh && ms>=fresh && ms-fresh<=125);
                    if(ms-fresh>maxAge[rec])maxAge[rec]=(unsigned)(ms-fresh);
                }
                ui+=(rec?33333:16667)+jitter(2001)-1000;
            }
        }
        assert(!notify_set_state(bus.demand,0));
        FMUpdateDemand(true);assert(!requested && !slot.count);
        uint64_t old=sharedState[bus.meta];
        listener(context,&flags,NULL,0,n,&buffers);FMUpdateDemand(false);
        assert(old==sharedState[bus.meta] && !slot.count);
    }
    assert(flips==100);
    printf("PASS 50 x 20s sessions, 44.1/48 kHz, 64..1024 frames, %u mixer callbacks, %u capture changes\n",callsMade,flips);
    for(unsigned i=0;i<2;i++)printf("mode=%s fresh ticks after 150ms=%u/%u max age=%ums\n",
        i?"capture":"normal",covered[i],total[i],maxAge[i]);
}
"""
with tempfile.TemporaryDirectory() as tmp:
    exe=Path(tmp)/'cadence'
    subprocess.run(['cc','-std=c11','-O2','-DCURRENT=1','-Wall','-Wextra','-Werror','-no-pie',
        '-fsanitize=address,undefined','-fno-sanitize-recover=all','-I'+str(root/'Audio'),
        '-I'+str(root/'Tests/Fakes'),'-x','c','-','-o',str(exe),'-lm'],
        input=(stub+code+body).encode(),check=True)
    subprocess.run([str(exe)],env={**os.environ,'ASAN_OPTIONS':'detect_leaks=0'},check=True)
