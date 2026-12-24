"""CPU cost of a Linux mock post-render and publisher. No iPhone FPS/power inference."""
from pathlib import Path
import ast, subprocess,sys,tempfile
root=Path(__file__).resolve().parents[1]
p=ast.parse((root/'Tests/AlbumRoute.py').read_text())
stub=next(ast.literal_eval(s.value) for s in p.body if isinstance(s,ast.Assign)
          and isinstance(s.targets[0],ast.Name) and s.targets[0].id=='pre')
harness=r"""
#include <time.h>
#include <stdlib.h>
#include <stdio.h>
static uint64_t cpu(void) {
    struct timespec t;
    clock_gettime(CLOCK_THREAD_CPUTIME_ID,&t);
    return t.tv_sec*1000000000ULL+t.tv_nsec;
}
static int order(const void *a,const void *b) {
    uint64_t x=*(const uint64_t*)a,y=*(const uint64_t*)b;
    return (x>y)-(x<y);
}
enum {N=20000};
static uint64_t samples[N],publish[N],whole[N];
int main(void) {
    (void)FMRender;originalRender=driver;originalInitialize=initDriver;demandEvents=true;
    failAfter=failWrite=failRead=replaceOnRead=-1;
    assert(FMOpenBus(&bus,true));FMLegacyPrepare(&dsp);
    float l[512],r[512];
    for(unsigned j=0;j<512;j++){ l[j]=.2f*sinf(.3f*j);r[j]=.35f*sinf(.2f*j); }
    AudioBufferList buffers={2,{{1,2048,l},{1,2048,r}}};
    scenario=0;assert(!CCPMInitialize(1));
    UInt32 flags=kAudioUnitRenderAction_PostRender;
    for(unsigned mode=0;mode<2;++mode) {
        unsigned step=mode?34:17;
        uint64_t sum=0;
        for(unsigned i=0;i<N+500;i++) {
            uint64_t t=5000+mode*1000000+i*step;
            testTime=t*1000000;
            if(!(i%10)){
                assert(!notify_set_state(bus.demand,CCPMDemand(t,25,mode)));FMUpdateDemand(true);
            }
            r[130]=.33f*sinf(i*.33f);
            uint64_t a=cpu();
            insidePost=1;
            listener(context,&flags,NULL,0,512,&buffers);
            insidePost=0;
            uint64_t b=cpu();
            FMUpdateDemand(false);
            uint64_t c=cpu();
            assert((sharedState[bus.meta] & FMSequenceMask)==FMFrameID(t));
            sum+=sharedState[bus.word[3]];
            if(i>=500){samples[i-500]=b-a;publish[i-500]=c-b;whole[i-500]=c-a;}
        }
        qsort(samples,N,sizeof(uint64_t),order);qsort(publish,N,sizeof(uint64_t),order);
        qsort(whole,N,sizeof(uint64_t),order);
        printf("mode=%s n=%d render_p50_ns=%llu render_p95_ns=%llu publish_p50_ns=%llu total_p50_ns=%llu digest=%llx\n",
            mode?"capture":"normal",N,(unsigned long long)samples[N/2],(unsigned long long)samples[95*N/100],
            (unsigned long long)publish[N/2],(unsigned long long)whole[N/2],(unsigned long long)sum);
        assert(!notify_set_state(bus.demand,0));FMUpdateDemand(true);
    }
}
"""
for path in [*sys.argv[1:],root]:
    src=Path(path).resolve()
    print('Mixer',next(a for a in (src/'control').read_text().splitlines() if a.startswith('Version:')),flush=True)
    code=(src/'Audio/CCPMMixer.m').read_text()
    code=code[code.index('typedef OSStatus'):code.index('__attribute__((constructor))')]
    with tempfile.TemporaryDirectory() as tmp:
        exe=Path(tmp)/'cpu'
        subprocess.run(['cc','-std=gnu11','-O3','-DCURRENT=1','-Wall','-Wextra','-Werror',
            '-I'+str(src/'Audio'),'-I'+str(src/'Tests/Fakes'),'-x','c','-','-o',str(exe),'-lm'],
            input=(stub+code+harness).encode(),check=True)
        subprocess.run([str(exe)],check=True)
