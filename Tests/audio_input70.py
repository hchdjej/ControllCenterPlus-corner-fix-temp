"""Supply a mono 24 kHz 16-bit WAV to compare the real mixer code paths.
Usage: python3 Tests/audio_input70.py transient-input.wav [path-to-v69]
No PCM is included in the distribution. The notify and AudioUnit APIs are stubs.
"""
from pathlib import Path
import ast, os, subprocess, sys, tempfile, wave
root=Path(__file__).resolve().parents[1]
with wave.open(sys.argv[1],'rb') as wav:
    assert (wav.getnchannels(),wav.getframerate(),wav.getsampwidth())==(1,24000,2)
    raw=wav.readframes(min(wav.getnframes(),24000*60))
stub=next(ast.literal_eval(s.value) for s in ast.parse((root/'Tests/AlbumRoute.py').read_text()).body
          if isinstance(s,ast.Assign) and isinstance(s.targets[0],ast.Name) and s.targets[0].id=='pre')
body=r"""
#include "../Common/CCPMSpectrum.h"
#include <stdio.h>
static int16_t samples[60*24000];
int main(void){
    (void)FMRender;originalRender=driver;originalInitialize=initDriver;demandEvents=true;
    failAfter=failWrite=failRead=replaceOnRead=-1;
    assert(FMOpenBus(&bus,true));FMLegacyPrepare(&dsp);
    unsigned length=fread(samples,2,60*24000,stdin);
    assert(length>2400);
    printf("source_samples=%u at 24000 Hz; 25 columns; 512 samples max per FFT\n",length);
    for(int sessionIndex=0;sessionIndex<6;sessionIndex++) {
        unsigned fps=sessionIndex<3?30:60,mode=sessionIndex%3;
        unsigned total=0,received=0,nonzero=0,changes=0,spokes=0,raised=0;
        double heights[25]={0},old[25]={0},env[72]={0},response[72]={0};
        double highest=0;
        for(int i=0;i<25;i++)old[i]=heights[i]=2;
        uint64_t start=1000000+sessionIndex*100000,seq=sharedState[bus.meta]&FMSequenceMask;
        scenario=0;testTime=start*1000000;
        assert(!CCPMInitialize(6+sessionIndex));
        for(unsigned off=0;off+24000/fps<=length;off+=24000/fps) {
            uint64_t t=start+off/24;
            testTime=t*1000000;
            if(!(total%(fps/3))){
                assert(!notify_set_state(bus.demand,CCPMDemand(t,25,fps==30)));
                FMUpdateDemand(true);
            }
            unsigned n=24000/fps;
            float left[800],right[800];
            int16_t packed[1600];
            for(unsigned i=0;i<n;i++){
                right[i]=(float)samples[off+i]/32768.f;
                left[i]=mode==1?1.e-10f:0;
                packed[2*i]=0;packed[2*i+1]=samples[off+i];
            }
            AudioBufferList buffers={2,{{1,n*4,left},{1,n*4,right}}};
            if(mode==2 && off>=length/2){
                if(scenario==0) { scenario=12; if(changedProc)changedProc(context,6+sessionIndex,3,4,0); }
                buffers=(AudioBufferList){1,{{2,n*4,packed}}};
            }
            UInt32 flags=kAudioUnitRenderAction_PostRender;insidePost=1;
            listener(context,&flags,NULL,0,n,&buffers);insidePost=0;
            testTime+=1000000;FMUpdateDemand(false);
            FMLegacyFrame pkt={0};float ring[72],bars[96],shape[72],columns[25]={0};
            double in[72]={0};
            if(FMReadNew(&bus,seq,pkt.words,&pkt.metadata)){
                seq=pkt.metadata&FMSequenceMask;
                assert(pkt.metadata>>56==25);++received;
                FMLegacyUnpack(&pkt,ring,bars);FMRingShape(ring,shape);
                for(int i=0;i<72;i++) in[i]=shape[i];
                if(CCPMSelectSource(true,t+1,start,t,CCPMPeak(in,72),0,0,0)==CCPMDirect){
                    ++nonzero;FMBarShape(bars,columns,25);
                }
            }
            double diff=0,top=0;
            for(unsigned j=0;j<60/fps;j++){
                FMRingEnvelope(env,in,response);
                for(int i=0;i<25;i++) heights[i]=FMBarHeight(heights[i],columns[i],i,25);
            }
            for(int i=0;i<25;i++){
                diff=fmax(diff,fabs(heights[i]-old[i]));old[i]=heights[i];top=fmax(top,heights[i]);
                assert(heights[i]>=2 && heights[i]<=32);
            }
            if(diff>=(fps==30?1./8:1./128))++changes;
            if(top>2.125)++raised;
            if(CCPMPeak(response,72)>.01)++spokes;
            highest=fmax(highest,top);++total;
        }
        printf("hz=%u route=%s ticks=%u received=%u nonzero=%u changed=%u raised=%u ring=%u max_height=%.2f\n",
               fps,mode==0?"clean":mode==1?"offset":"switch",total,received,nonzero,changes,raised,spokes,highest);
        assert(!notify_set_state(bus.demand,0));FMUpdateDemand(true);
    }
}
"""
for path in [*sys.argv[2:],root]:
    src=Path(path).resolve()
    print(next(line for line in (src/'control').read_text().splitlines() if line.startswith('Version:')),flush=True)
    code=(src/'Audio/CCPMMixer.m').read_text()
    code=code[code.index('typedef OSStatus'):code.index('__attribute__((constructor))')]
    with tempfile.TemporaryDirectory() as tmp:
        exe=Path(tmp)/'clip'
        subprocess.run(['cc','-std=c11','-O2','-DCURRENT=1','-Wall','-Wextra','-Werror','-no-pie',
             '-fsanitize=address,undefined','-fno-sanitize-recover=all',
             '-I'+str(src/'Audio'),'-I'+str(src/'Tests/Fakes'),'-x','c','-','-o',str(exe),'-lm'],
             input=(stub+code+body).encode(),check=True)
        subprocess.run([str(exe)],env={**os.environ,'ASAN_OPTIONS':'detect_leaks=0'},input=raw,check=True)
