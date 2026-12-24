"""Run the same audio through a 74 and a 75 resize policy and the
production mixer. Pass a 24 kHz mono s16 WAV and a scratch output folder.
Mock clock and route. TSV is for visual inspection, no samples exported."""
import ast, os, pathlib, subprocess, sys, tempfile, wave
root=pathlib.Path(__file__).resolve().parents[1]
out=pathlib.Path(sys.argv[2])
out.mkdir(parents=True,exist_ok=True)
with wave.open(sys.argv[1]) as w:
    assert (w.getnchannels(),w.getframerate(),w.getsampwidth())==(1,24000,2)
    pcm=w.readframes(60*24000)
def literal(name,key):
    return next(ast.literal_eval(s.value) for s in ast.parse((root/'Tests'/name).read_text()).body
        if isinstance(s,ast.Assign) and isinstance(s.targets[0],ast.Name) and s.targets[0].id==key)
stub=literal('AlbumRoute.py','pre')
src=(root/'Audio/CCPMMixer.m').read_text()
src=src[src.index('typedef OSStatus'):src.index('__attribute__((constructor))')]
model='#include "../Common/CCPMContinuity75.h"\n'+literal('audio_input70.py','body').split('    printf("source_samples')[0]+r"""
    scenario=0;testTime=1000000ULL*1000000;
    assert(!CCPMInitialize(6));
    double h[96]={0};
    CCPMWidthRequest q={0};uint64_t last=0,seq=0;
    unsigned bank=0,prior=0,switches=0,reset=0,resize=0,frames=0,active=0;
    const unsigned n=24000/HZ,leg=HZ*4/10;
    for(unsigned j=0;j<length/n;j++) {
        unsigned phase=j%(HZ*4),k=phase%(HZ*2);
        double progress=k<=HZ?0:fmin(1.,(k-HZ)/(double)leg);
        if(phase>=HZ*2)progress=1.-progress;
        unsigned count=CCPMSpectrumCount(145.+161.*progress);
        assert(count>=24&&count<=51);
        uint64_t t=1000000+j*n/24;
        unsigned next=NEW?CCPMSettledWidth(&q,bank,count,t):FMStableWidth(bank,count,last,t);
        if(next==count)last=t;
        testTime=t*1000000;
        if(next!=bank || !(j%(HZ/3))){
            assert(!notify_set_state(bus.demand,CCPMDemand(t,next,HZ==30)));
            FMUpdateDemand(true);
        }
        if(bank&&bank!=next)switches++;
        bank=next;
        if(prior&&prior!=count) {
            ++resize;
            if(NEW)CCPMResizeEnvelope(h,prior,count);
            else {memset(h,0,sizeof(h));++reset;}
        }
        prior=count;
        float a[800]={0},b[800];
        for(unsigned i=0;i<n;i++)b[i]=samples[j*n+i]/32768.f;
        AudioBufferList buffers={2,{{1,n*4,a},{1,n*4,b}}};
        UInt32 flags=kAudioUnitRenderAction_PostRender;
        insidePost=1;listener(context,&flags,NULL,0,n,&buffers);insidePost=0;
        testTime+=1000000;FMUpdateDemand(false);
        FMLegacyFrame pkt={0};
        float ring[72],bars[96],shaped[96];
        assert(FMReadNew(&bus,seq,pkt.words,&pkt.metadata));
        assert(pkt.metadata>>56==bank);frames++;
        seq=pkt.metadata&FMSequenceMask;
        FMLegacyUnpack(&pkt,ring,bars);
        FMBarShape(bars,shaped,bank);
        double high=0;
        printf("%u %u %u",j,bank,count);
        for(unsigned i=0;i<count;i++){
            double x=(double)i*(bank-1)/(count-1.);
            unsigned l=(unsigned)x,r=l+1<bank?l+1:l;
            double val=shaped[l]+(shaped[r]-shaped[l])*(x-l);
            for(int s=0;s<60/HZ;s++)h[i]=FMBarHeight(h[i],val,i,count);
            assert(isfinite(h[i])&&h[i]>=2&&h[i]<=32);
            high=fmax(high,h[i]);printf(" %.3f",h[i]);
        }
        if(high>2.001)active++;
        puts("");
    }
    fprintf(stderr,"v%d %d Hz windows=%u packets=%u raised=%u resizes=%u clears=%u bank_changes=%u\n",
        74+NEW,HZ,length/n,frames,active,resize,reset,switches);
}
"""
for hz in (30,60):
    for new in (0,1):
        with tempfile.TemporaryDirectory() as d:
            exe=pathlib.Path(d)/'transition'
            subprocess.run(['cc','-std=c11','-O2','-DCURRENT=1','-Wall','-Wextra','-Werror','-no-pie',
             '-fsanitize=address,undefined','-fno-sanitize-recover=all','-I'+str(root/'Audio'),'-I'+str(root/'Tests/Fakes'),
             '-DNEW='+str(new),'-DHZ='+str(hz),'-x','c','-','-o',str(exe),'-lm'],
             input=(stub+src+model).encode(),check=True)
            with (out/('%d-%d.txt'%(74+new,hz))).open('wb') as f:
                subprocess.run([str(exe)],env={**os.environ,'ASAN_OPTIONS':'detect_leaks=0'},input=pcm,stdout=f,check=True)
        if new:
            def read(v):
                return [line.split() for line in (out/('%d-%d.txt'%(v,hz))).read_text().splitlines()]
            before,after=read(74),read(75)
            assert len(before)==len(after) and before[:hz]==after[:hz]
            assert all(a[0]==b[0] and a[2]==b[2] and len(b)==int(b[2])+3 for a,b in zip(before,after))
