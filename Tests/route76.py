"""Run production mixer on a route that changes interleaving before its
format notification arrives. Optional argument is the extracted 75 tree."""
from pathlib import Path
import ast,os,subprocess as sp,sys,tempfile
root=Path(__file__).resolve().parents[1]
pre=next(ast.literal_eval(node.value) for node in ast.parse((root/'Tests/AlbumRoute.py').read_text()).body if isinstance(node,ast.Assign) and isinstance(node.targets[0],ast.Name) and node.targets[0].id=='pre')
body=r"""
#include <stdio.h>
int main(void) {
    (void)FMRender;originalRender=driver;originalInitialize=initDriver;demandEvents=true;
    failAfter=failWrite=failRead=replaceOnRead=-1;
    assert(FMOpenBus(&bus,true));FMLegacyPrepare(&dsp);
    float pairs[1024]={0};
    for(int i=0;i<512;i++)pairs[2*i+1]=.18f*sinf(.0175f*i);
    scenario=0;testTime=10000ULL*1000000;
    assert(CCPMInitialize(5)==0 && listener);
    UInt32 flags=kAudioUnitRenderAction_PostRender;
    uint64_t seq=0;
    unsigned count=0,invalid=0;
    for(unsigned i=0;i<3600;i++){
        uint64_t ms=10000+i*1000/30;
        testTime=ms*1000000;
        if(i%10==0){
            assert(!notify_set_state(bus.demand,CCPMDemand(ms,51,true)));
            FMUpdateDemand(true);
        }
        // Initialized as two planes. Render uses stereo packing before
        // an updated ASBD is available. Last 600 tests are invalid packets.
        AudioBufferList buffers={1,{{2,sizeof(pairs),pairs}}};
        if(i>=3000){
            if(i%3==0)buffers.mBuffers[0].mDataByteSize-=4;
            if(i%3==1)buffers.mBuffers[0].mNumberChannels=1;
            if(i%3==2)buffers.mBuffers[0].mData=NULL;
        }
        insidePost=1;assert(!listener(context,&flags,NULL,0,512,&buffers));insidePost=0;
        testTime+=1000000;FMUpdateDemand(false);
        FMLegacyFrame pkt={0};
        if(FMReadNew(&bus,seq,pkt.words,&pkt.metadata)) {
            seq=pkt.metadata&FMSequenceMask;
            assert(FMFrameTime(pkt.metadata,10000,ms+1)==ms);
            if(i<3000)count++;else invalid++;
        }
    }
    assert(count==(NEW?3000:0) && !invalid);
    printf("PASS v%d accepted %u/3000 exact Float32 packing changes, invalid %u/600. No property read in post-render.\n",NEW?76:75,count,invalid);
#if NEW
    uint64_t last=0;
    assert(!CCPMWakeDue(5299,5000,0,&last));
    assert(CCPMWakeDue(5300,5000,0,&last));
    assert(!CCPMWakeDue(6899,5000,0,&last));
    assert(CCPMWakeDue(6900,5000,0,&last));
    assert(!CCPMWakeDue(9000,0,0,&last));
    for(int i=0;i<10000;i++)assert(!CCPMWakeDue(10000+i,5000,9970+i,&last));
    assert(!notify_set_state(bus.demand,0));FMUpdateDemand(true);assert(!requested);
    for(int i=0;i<1000;i++){FMUpdateDemand(true);assert(!requested);}
    puts("PASS lost-event wake throttling, 10000 healthy readings, 1000 delayed events after close.");
#endif
}
"""
for src in [*(Path(v).resolve() for v in sys.argv[1:]),root]:
 code=(src/"Audio/CCPMMixer.m").read_text()
 code=code[code.index('typedef OSStatus'):code.index('__attribute__((constructor))')]
 with tempfile.TemporaryDirectory() as d:
  exe=Path(d)/'route'
  sp.run(['cc','-std=c11','-Wall','-Wextra','-Werror','-O2','-no-pie','-fsanitize=address,undefined',
      '-fno-sanitize-recover=all','-DCURRENT=1','-DNEW='+str(int(src==root)),'-I'+str(src/'Audio'),
      '-I'+str(src/'Tests/Fakes'),'-x','c','-','-lm','-o',exe],input=pre+code+body,text=True,check=True)
  sp.run([exe],check=True,env={**os.environ,'ASAN_OPTIONS':'detect_leaks=0'})
