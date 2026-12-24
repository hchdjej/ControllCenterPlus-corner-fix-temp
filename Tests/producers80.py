"""Compile the actual mixer, local FFT acceptance and remote FFT methods in C.
The platform transports, object types, locks and clocks are test doubles.
The first optional argument is a path to the unmodified 79 source tree.
"""
import ast,os,subprocess as sp,sys,tempfile
from pathlib import Path
root=Path(__file__).resolve().parents[1]
os.environ['PATH']=os.defpath+':'+os.environ['PATH']
def literal(file,key):
    return next(ast.literal_eval(x.value) for x in ast.parse((root/'Tests'/file).read_text()).body
        if isinstance(x,ast.Assign) and isinstance(x.targets[0],ast.Name) and x.targets[0].id==key)
def extract(src,a,b):
    i=src.index(a)
    return src[i:src.index(b,i)]
pre=literal('AlbumRoute.py','pre')
mixer_start=literal('route76.py','body').split('    unsigned count=')[0]
mixer_end=r"""
    unsigned accepted=0,delivered=0,polls=0;
    uint64_t t=10000,deadline=t+33;
    unsigned intervals[]={28,38,30,37,29,38};
    assert(!notify_set_state(bus.demand,CCPMDemand(t,51,true)));
    FMUpdateDemand(true);
    for(unsigned j=0;j<36000;j++){
        t+=intervals[j%6];
        // A fixed 30 Hz publisher runs on its own clock.
        while(deadline<t) {
            testTime=deadline*1000000;
            FMUpdateDemand(false);
            FMLegacyFrame pkt={0};
            if(FMReadNew(&bus,seq,pkt.words,&pkt.metadata)){
                seq=pkt.metadata&FMSequenceMask;delivered++;
                uint64_t stamp=FMFrameTime(pkt.metadata,10000,deadline);
                assert(stamp && stamp<=deadline && deadline-stamp<=120);
            }
            polls++;deadline=10000+1000ull*(polls+1)/30;
        }
        testTime=t*1000000;
        if(!(j%10)){
            assert(!notify_set_state(bus.demand,CCPMDemand(t,(j/150)%2?24:51,true)));
            FMUpdateDemand(true);
        }
        AudioBufferList buffers={1,{{2,sizeof(pairs),pairs}}};
        insidePost=1;assert(!listener(context,&flags,NULL,0,512,&buffers));insidePost=0;
        if(slot.count && slot.time==t)accepted++;
        // Same-timestamp duplicate callbacks do not advance the clock.
        assert(!listener(context,&flags,NULL,0,512,&buffers));
    }
    assert(!notify_set_state(bus.demand,0));FMUpdateDemand(true);assert(!requested);
    printf("v%d mixer jitter. Accepted %u/36000. Independent publisher delivered %u/%u polls.\n",REV,accepted,delivered,polls);
    assert(accepted==(REV==80?36000:18001));
    if(REV==80)assert(delivered==polls);
    return 0;
}
"""
prefix=r"""
#include <stdatomic.h>
#include <assert.h>
#include "FMLevelBus.h"
#include "CCPMLiveSpectrum78.h"
typedef int BOOL,NSInteger,os_unfair_lock,dispatch_source_t;
#define OS_UNFAIR_LOCK_INIT 0
static int os_unfair_lock_trylock(int *lock){ if(*lock)return 0; *lock=1;return 1; }
static void os_unfair_lock_unlock(int *lock){ assert(*lock);*lock=0; }
"""
remote_extra=r"""
static unsigned sends;
static void dispatch_source_merge_data(int target,int jobs) {
    (void)target;assert(jobs==1);sends++;
}
"""
fft_test=r"""
int main(void){
    float row[72]={0};
    unsigned times[]={28,38,30,37,29,38};
    uint64_t t=10000;
    unsigned accepted=0;
#if REMOTE
    (void)refreshTimer;(void)dataRow;(void)viewRow;
    wantsData=savePower=true;
#else
    generation=1;pacedOutput=true;
#endif
    for(unsigned j=0;j<36000;j++) {
        t+=times[j%6];testTime=t*1000000;
        row[4]=.2f+(j%13)*.02f;
#if REMOTE
        FMForward(row,72,48000,NULL);
        FMForward(row,72,48000,NULL);
        accepted+=pendingAt==FMClock();
        assert(!lock && sends==accepted);
#else
        acceptBands(row,72,48000);
        acceptBands(row,72,48000);
        accepted+=slot.acquired==t;assert(!guard);
#endif
    }
    testTime+=1000000000;
#if REMOTE
    wantsData=false;FMForward(row,72,48000,NULL);assert(sends==accepted);
    wantsData=true;float muted[72]={0};
    FMForward(muted,72,48000,NULL);
    testTime+=1000000;FMForward(row,72,48000,NULL);assert(meter.live==FMClock());
#else
    generation=2;acceptBands(row,72,48000);assert(slot.acquired==t);
#endif
    printf("v%d %s jitter accepted %u/36000. Duplicate and stopped callbacks rejected.\n",REV,REMOTE?"remote FFT":"local FFT",accepted);
    assert(accepted==(REV==80?36000:18001));
    return 0;
}
"""
def check(tree,rev):
    mixer=(tree/'Audio/CCPMMixer.m').read_text()
    m=extract(mixer,'typedef OSStatus','__attribute__((constructor))')
    remote=(tree/'Audio/CCPMRemote.m').read_text()
    r=extract(remote,'static CCPMMeasured meter;','static bool demandEvents;')+extract(remote,'static double FMClock','// One coalesced slot')+extract(remote,'static void FMForward','static id __attribute__')
    native=(tree/'Runtime/LiveWave.m').read_text()
    n=extract(native,'static atomic_uint generation;','static id __attribute__')
    for label,source in [('local',prefix+n+fft_test),('remote',prefix+remote_extra+r+fft_test),('mixer',pre+m+mixer_start+mixer_end)]:
        with tempfile.TemporaryDirectory() as d:
            exe=Path(d)/label
            cmd=['cc','-std=c11','-Werror','-Wall','-Wextra','-O2','-no-pie','-fsanitize=address,undefined',
                 '-fno-sanitize-recover=all','-DCURRENT=1','-DREV='+str(rev),'-DREMOTE='+str(int(label=='remote')),
                 '-I'+str(tree/'Audio'),'-I'+str(tree/'Common'),'-I'+str(tree/'Tests/Fakes'),'-x','c','-','-lm','-o',exe]
            sp.run(cmd,input=source,text=True,check=True)
            sp.run([exe],env={**os.environ,'ASAN_OPTIONS':'detect_leaks=0'},check=True)
if len(sys.argv)>1:check(Path(sys.argv[1]).resolve(),79)
check(root,80)
