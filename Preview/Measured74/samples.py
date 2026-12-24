"""Read a 24 kHz mono signed 16-bit WAV. Run the production mixer + DSP
against synthetic AudioUnit/notify endpoints. Output only numeric data.
Usage: python3 samples.py input.wav trace.txt
"""
from pathlib import Path
import ast, subprocess, sys, tempfile, wave, os
root=Path(__file__).resolve().parents[2]
with wave.open(sys.argv[1],'rb') as wav:
    assert (wav.getnchannels(),wav.getframerate(),wav.getsampwidth())==(1,24000,2)
    raw=wav.readframes(min(24000*60,wav.getnframes()))
def literal(name,key):
    return next(ast.literal_eval(s.value) for s in ast.parse((root/'Tests'/name).read_text()).body
        if isinstance(s,ast.Assign) and isinstance(s.targets[0],ast.Name) and s.targets[0].id==key)
stub=literal('AlbumRoute.py','pre')
base=literal('audio_input70.py','body')
code=(root/'Audio/CCPMMixer.m').read_text()
code=code[code.index('typedef OSStatus'):code.index('__attribute__((constructor))')]
model=base[:base.index('    printf("source_samples')] + r"""
    unsigned received=0,changed=0,largest=0,prior=0,raised=0;
    double heights[96]={0},env[72]={0},response[72]={0};
    scenario=0;testTime=1000000ULL*1000000;
    assert(!CCPMInitialize(6));
    uint64_t seq=0;
    unsigned n=800;
    for(unsigned j=0;j<length/n;j++) {
        unsigned at=j%351;
        bool big=(at>=78 && at<112) || (at>=169 && at<237) || at>=317;
        int w=big?350:263,h=big?345:162;
        CCPMExpanded sheet={0};
        CCPMExpansion state={.target=big};
        CCPMusicValues val={.scale=.8,.font=13,.length=1,.spacing=44};
        CCPMusicFrames f=CCPMVisibleFrames(&state,w,h,val,&sheet), before=f;
        CCPMSpectrumSpace space=CCPMSpectrumFit(&f,w,h,big,true,12);
        CCPMExclusion ex=CCPMFitRing(&f,before,w,h,big,true,12,&space);
        if(big)CCPMSpectrumSheet(&sheet,f,space);
        unsigned count=CCPMSpectrumCount(f.length);
        assert(count>0 && count<=96);
        uint64_t t=1000000+j*n/24;
        testTime=t*1000000;
        if(!j || count!=prior || !(j%9)){
            assert(!notify_set_state(bus.demand,CCPMDemand(t,count,true)));
            FMUpdateDemand(true);
        }
        if(prior!=count){memset(heights,0,sizeof(heights));prior=count;}
        float left[800]={0},right[800];int16_t packed[1600];
        for(unsigned i=0;i<n;i++){
            right[i]=samples[n*j+i]/32768.f;
            packed[2*i]=0;packed[2*i+1]=samples[n*j+i];
        }
        AudioBufferList buffers={2,{{1,n*4,left},{1,n*4,right}}};
        if(j>=length/n/2){
            if(!scenario){scenario=12;if(changedProc)changedProc(context,6,3,4,0);}
            buffers=(AudioBufferList){1,{{2,n*4,packed}}};
        }
        UInt32 flags=kAudioUnitRenderAction_PostRender;
        insidePost=1;listener(context,&flags,NULL,0,n,&buffers);insidePost=0;
        testTime+=1000000;FMUpdateDemand(false);
        FMLegacyFrame pkt={0};
        float ring[72],bars[96],shape[72],columns[96]={0};
        double in[72]={0};
        assert(FMReadNew(&bus,seq,pkt.words,&pkt.metadata));
        assert(pkt.metadata>>56==count);received++;
        seq=pkt.metadata&FMSequenceMask;
        FMLegacyUnpack(&pkt,ring,bars);
        FMRingShape(ring,shape);FMBarShape(bars,columns,count);
        for(int i=0;i<72;i++) in[i]=shape[i];
        double diff=0,max=0;
        for(int step=0;step<2;step++) {
            FMRingEnvelope(env,in,response);
            for(unsigned i=0;i<count;i++){
                double x=FMBarHeight(heights[i],columns[i],i,count);
                diff=fmax(diff,fabs(x-heights[i]));heights[i]=x;max=fmax(max,x);
            }
        }
        if(diff>.001)++changed;
        if(max>2.001)++raised;
        if(count>largest)largest=count;
        printf("%u %d %u %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f",j,big,count,
               f.coverX,f.coverY,f.side,f.labelX,f.labelY,f.font,f.seekX,f.seekY,f.length,f.timeY,f.buttonY,f.step,f.stackedTime,
               space.height,sheet.volumeY,sheet.deviceY);
        for(int i=0;i<72;i++)printf(" %.5f",response[i]);
        for(unsigned i=0;i<count;i++)printf(" %.4f",fmin(heights[i],CCPMBarLimit(ex,f.seekX-(count-1)*3.+6.*i,space.height)));
        puts("");
    }
    fprintf(stderr,"PASS measured WAV replay: %u windows, %u commits, %u moving, %u raised, up to %u columns. Mock AudioUnit, route format and IPC.\n",
        length/n,received,changed,raised,largest);
}
"""
with tempfile.TemporaryDirectory() as tmp:
    exe=Path(tmp)/'measured'
    subprocess.run(['cc','-std=c11','-O2','-DCURRENT=1','-Wall','-Wextra','-Werror','-no-pie',
       '-fsanitize=address,undefined','-fno-sanitize-recover=all','-I'+str(root/'Audio'),'-I'+str(root/'Tests/Fakes'),
       '-x','c','-','-o',str(exe),'-lm'],input=(stub+code+model).encode(),check=True)
    with open(sys.argv[2],'wb') as out:
        subprocess.run([str(exe)],env={**os.environ,'ASAN_OPTIONS':'detect_leaks=0'},input=raw,stdout=out,check=True)
