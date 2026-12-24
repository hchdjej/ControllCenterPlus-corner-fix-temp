"""Drive a single active PostRender mixer during audio graph churn.
Optional argument is an extracted 76 source tree for comparison."""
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
    float right[512],left[512]={0};
    for(int j=0;j<512;j++)right[j]=.32f*sinf(.05*j);
    scenario=0;testTime=10000ULL*1000000;
    assert(CCPMInitialize(5)==0 && listener);
    Proc original=listener;void *first=context;
    UInt32 flags=kAudioUnitRenderAction_PostRender;
    uint64_t seq=0;
    unsigned sent=0,nonzero=0,created=0,failAt=0;
    for(unsigned j=0;j<3600;j++){
        uint64_t ms=10000+j*1000/30;
        testTime=ms*1000000;
        if(j%10==0){
            assert(!notify_set_state(bus.demand,CCPMDemand(ms,(j/60)%2?51:24,true)));
            FMUpdateDemand(true);
        }
        if(j && j%10==0){
            assert(CCPMInitialize(1000+j)==0);
            created++;
        }
        AudioBufferList b={2,{{1,sizeof(left),left},{1,sizeof(right),right}}};
        insidePost=1;assert(!original(first,&flags,NULL,0,512,&b));insidePost=0;
        testTime+=1000000;FMUpdateDemand(false);
        FMLegacyFrame pkt={0};
        if(FMReadNew(&bus,seq,pkt.words,&pkt.metadata)) {
            seq=pkt.metadata&FMSequenceMask;
            assert(FMFrameTime(pkt.metadata,10000,ms+1)==ms);
            uint64_t peak=0;for(unsigned i=0;i<9;i++) peak|=pkt.words[i];
            sent++; if(peak)nonzero++;
        } else if(!failAt)failAt=j;
    }
    printf("v%d mixer: %u/3600 sent, %u audible, %u other units initialized, first miss=%u (0 means none).\n",NEW?77:76,sent,nonzero,created,failAt);
    assert(created==359 && sent==nonzero && sent==(NEW?3600:640));
    assert(!notify_set_state(bus.demand,0));FMUpdateDemand(true);assert(!requested);
}
"""
for src in [*(Path(v).resolve() for v in sys.argv[1:]),root]:
 code=(src/"Audio/CCPMMixer.m").read_text()
 code=code[code.index('typedef OSStatus'):code.index('__attribute__((constructor))')]
 with tempfile.TemporaryDirectory() as d:
  exe=Path(d)/'cache'
  sp.run(['cc','-std=c11','-Wall','-Wextra','-Werror','-O2','-no-pie','-fsanitize=address,undefined',
      '-fno-sanitize-recover=all','-DCURRENT=1','-DNEW='+str(int(src==root)),'-I'+str(src/'Audio'),
      '-I'+str(src/'Tests/Fakes'),'-x','c','-','-lm','-o',exe],input=pre+code+body,text=True,check=True)
  sp.run([exe],check=True,env={**os.environ,'ASAN_OPTIONS':'detect_leaks=0'})
