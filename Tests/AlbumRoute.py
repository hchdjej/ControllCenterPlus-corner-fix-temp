#!/usr/bin/env python3
"""Simulate render -> width demand -> publisher -> Notify -> committed reader.
The AudioUnit, dispatch timer and shared Notify state are stubs on Linux.
Pass --compare63 PATH to repeat the scenarios against the unmodified 63 source.
An optional R5 source root without the flag uses the historical R5 tests.
"""
import os,sys,tempfile,subprocess
from pathlib import Path
os.environ['PATH']=os.defpath+':'+os.environ['PATH']
root=Path(__file__).resolve().parents[1]
pre=r'''
#include <assert.h>
#include <stdatomic.h>
#include "FMLevelBus.h"
#include "FMEnergy.h"
#include "FMSignalReport.h"
#if CURRENT || V63
#include "FMMixerDelivery.h"
#endif
#if CURRENT
#include "CCPMPCM.h"
#include "FMDisplayDSP.h"
#include "../MusicPlus/AlbumMath.h"
#include "../MusicPlus/AlbumSignal.h"
#endif
typedef int OSStatus,AudioUnit,AudioComponent,AudioTimeStamp,dispatch_source_t;
typedef uint32_t UInt32,AudioUnitRenderActionFlags;
typedef struct {UInt32 mNumberChannels,mDataByteSize;void *mData;} AudioBuffer;
typedef struct {UInt32 mNumberBuffers;AudioBuffer mBuffers[2];} AudioBufferList;
typedef struct {int componentType,componentSubType;} AudioComponentDescription;
typedef struct {UInt32 mFormatID,mFormatFlags,mBitsPerChannel,mFramesPerPacket,mChannelsPerFrame,
                mBytesPerFrame,mBytesPerPacket;double mSampleRate;} AudioStreamBasicDescription;
enum {noErr=0,kAudioUnitType_Mixer=1,kAudioUnitSubType_MultiChannelMixer=2,kAudioUnitProperty_StreamFormat=3,
      kAudioUnitScope_Output=4,kAudioFormatLinearPCM=5,kAudioFormatFlagIsFloat=1,kAudioFormatFlagIsBigEndian=2,
      kAudioFormatFlagIsSignedInteger=4,kAudioFormatFlagIsNonInterleaved=8,kAudioUnitRenderAction_OutputIsSilence=16,
      kAudioUnitSubType_MatrixMixer=20,kAudioUnitSubType_SpatialMixer=21,
      kAudioFormatFlagIsPacked=32,kLinearPCMFormatFlagsSampleFractionMask=0x1f00,
      kLinearPCMFormatFlagsSampleFractionShift=8,kAudioUnitRenderAction_PreRender=32,
      kAudioUnitRenderAction_PostRender=64,kAudioUnitRenderAction_PostRenderError=128,
      DISPATCH_TIME_NOW=0,DISPATCH_TIME_FOREVER=1,NSEC_PER_MSEC=1000000,NSEC_PER_SEC=1000000000};
static int scenario;
static int insidePost;
#if CURRENT
typedef OSStatus (*Proc)(void *,UInt32 *,const AudioTimeStamp *, UInt32,UInt32,AudioBufferList *);
static Proc listener;
static void *context;
static unsigned additions,removals;
static OSStatus AudioUnitAddRenderNotify(AudioUnit u,Proc proc,void *ctx){
    assert(u==(int)(uintptr_t)ctx);listener=proc;context=ctx;additions++;return 0;
}
static OSStatus AudioUnitRemoveRenderNotify(AudioUnit u,Proc proc,void *ctx){
    assert(u==(int)(uintptr_t)ctx && proc);listener=NULL;context=NULL;removals++;return 0;
}
typedef UInt32 AudioUnitPropertyID,AudioUnitScope,AudioUnitElement;
typedef void (*ChangedProc)(void *,AudioUnit,UInt32,UInt32,UInt32);
static ChangedProc changedProc;
static __attribute__((unused)) OSStatus AudioUnitAddPropertyListener(AudioUnit u,UInt32 id,ChangedProc p,void *ctx) {
    assert(u==(int)(uintptr_t)ctx && id==3);changedProc=p;return 0;
}
static __attribute__((unused)) OSStatus AudioUnitRemovePropertyListenerWithUserData(AudioUnit u,UInt32 id,ChangedProc p,void *ctx) {
    assert(u==(int)(uintptr_t)ctx && id==3 && p);changedProc=NULL;return 0;
}
static OSStatus initDriver(AudioUnit u) { return u==999?-1:0; }
#endif
static int AudioComponentInstanceGetComponent(int u) {return u;}
static int AudioComponentGetDescription(int c,AudioComponentDescription *d) {
    assert(c && !insidePost);*d=(AudioComponentDescription){1,scenario==5?9:scenario==14?20:scenario==15?21:2};return 0;
}
static int AudioUnitGetProperty(int u,int prop,int scope,UInt32 out,
                    AudioStreamBasicDescription *fmt,UInt32 *n) {
    assert(!insidePost && u&&prop==3&&scope==4&&!out&&*n==sizeof(*fmt));
    if(scenario==3 || scenario==9 || scenario==10) return -10863;
    *fmt=(AudioStreamBasicDescription){5,scenario==4?12:9,32,1,2,4,scenario==2?0:4,48000};
    if(scenario==12 || scenario==17) *fmt=(AudioStreamBasicDescription){5,36,16,1,2,4,4,44100};
    if(scenario==13) *fmt=(AudioStreamBasicDescription){5,36,32,1,2,8,8,48000};
    if(scenario==14) *fmt=(AudioStreamBasicDescription){5,1,32,1,2,8,8,48000};
    if(scenario==15) *fmt=(AudioStreamBasicDescription){5,44+(24<<8),32,1,2,4,4,44100};
    if(scenario==18) *fmt=(AudioStreamBasicDescription){5,38,16,1,2,4,4,48000};
    return 0;
}
static bool FMCheckAudioPower(uint64_t t,bool was,bool old){(void)t;(void)was;(void)old;return false;}
static uint64_t dispatch_time(int a,uint64_t b){return a+b;}
static void dispatch_source_set_timer(int a,uint64_t b,uint64_t c,uint64_t d){(void)a;(void)b;(void)c;(void)d;}
static unsigned calls;
static OSStatus driver(AudioUnit u, AudioUnitRenderActionFlags *flags,const AudioTimeStamp *t,
                       UInt32 busID,UInt32 frames, AudioBufferList *data) {
    (void)u;(void)flags;(void)t;(void)busID;(void)frames;(void)data;
    calls++;
    return 0;
}
'''
post=r'''
static const char *names[]={"PCM stereo","left plane missing","packet size missing","mcmx property unavailable",
"unpacked int, unknown alignment","unrelated unit","bar slot unavailable","ring slot unavailable","silence flag","oversized data","nonfinite sample","no callback",
"int16 right only","int32 antiphase","matrix float right only","spatial fixed 8.24",
"post-render only","truncated int16","big-endian","post-render error","duplicate notification","pre-render only"};
int main(void){
    originalRender=driver;demandEvents=true;
    failAfter=failWrite=failRead=replaceOnRead=-1;
    assert(FMOpenBus(&bus,true));
    FMLegacyPrepare(&dsp);
    float left[512]={0},right[512];
    for(int i=0;i<512;i++)right[i]=.55f*sinf(.2f*i);
    int count=12;
#if CURRENT || V63
    count=22;
#if CURRENT
    originalInitialize=initDriver;
    assert(CCPMInitialize(999)==-1 && !listener);
#endif
    int16_t pairs16[1024]={0};int32_t pairs32[1024],fixed[512],z[512]={0};
    float interleaved[1024]={0};
    for(int i=0;i<512;i++) {
        pairs16[i*2+1]=(int16_t)(right[i]*32000);
        pairs32[i*2]=-(pairs32[i*2+1]=(int32_t)(right[i]*2.e9));
        fixed[i]=(int32_t)(right[i]*16777216);interleaved[i*2+1]=right[i];
    }
#endif
    for (scenario=0;scenario<count;scenario++) {
        int got=0; uint64_t seq=0;
        uint64_t start=10000+scenario*5000;
        AudioBufferList b={2,{{1,sizeof(left),left},{1,sizeof(right),right}}};
#if CURRENT
        unsigned installs=additions;
        assert(CCPMInitialize(scenario+1)==0);
        if(scenario!=5) { assert(additions==installs+1 && listener && removals==additions); }
        else assert(additions==installs);
#endif
#if CURRENT || V63
        if(scenario==12||scenario==17||scenario==18)
            b=(AudioBufferList){1,{{2,sizeof(pairs16)-(scenario==17?2:0),pairs16}}};
        if(scenario==13)b=(AudioBufferList){1,{{2,sizeof(pairs32),pairs32}}};
        if(scenario==14)b=(AudioBufferList){1,{{2,sizeof(interleaved),interleaved}}};
        if(scenario==15)b=(AudioBufferList){2,{{1,sizeof(z),z},{1,sizeof(fixed),fixed}}};
#endif
        if(scenario==1) b.mBuffers[0].mData=NULL;
        if(scenario==9) b.mBuffers[1].mDataByteSize+=4;
        right[64]=scenario==10?NAN:.2f;
        failWrite=scenario==6?bus.word[10]:scenario==7?bus.word[2]:-1;
        AudioUnitRenderActionFlags flags=scenario==8?16:0;
        uint64_t prior=sharedState[bus.meta]&FMSequenceMask;
        seq=prior;
        for(int j=0;j<180;j++){
            uint64_t t=start+17*j;testTime=t*1000000;
            if(!(j%18)){
#if CURRENT
                bool paced=(scenario==0 && j>=54 && j<126);
                assert(!notify_set_state(bus.demand,CCPMDemand(t,24,paced)));
#else
                assert(!notify_set_state(bus.demand,FMDemandValue(t,24)));
#endif
                FMUpdateDemand(true);
                assert(requested&&barCount==24);
#if CURRENT
                assert(savePower==paced);
#endif
            }
            unsigned before=calls;
#if CURRENT
            if(scenario==16 || scenario>=19) {
                UInt32 post=scenario==21?32:scenario==19?192:64;
                insidePost=1;
                assert(listener && listener(context,&post,NULL,0,512,&b)==0 && calls==before);
                insidePost=0;
            }
#endif
            if(scenario!=11 && scenario!=16 && scenario!=19 && scenario!=21) {
                assert(!FMRender(scenario+1,&flags,NULL,0,512,&b));
                assert(calls==before+1);
            }
            testTime+=1000000;
            FMUpdateDemand(false);
            FMLegacyFrame packet={0};
            if(FMReadNew(&bus,seq,packet.words,&packet.metadata)){
                seq=packet.metadata&FMSequenceMask;
                assert(FMFrameTime(packet.metadata,start,t+1)==t);
                assert(packet.metadata>>56==(scenario==6?0:24));
                uint64_t v=0;for(int k=0;k<9;k++)v|=packet.words[k];assert(v);
#if CURRENT
                if(packet.metadata>>56==CCPMBarCount) {
                    uint64_t word=sharedState[bus.word[CCPMRMSWord]];
                    assert(CCPMDecodeRMS(word,packet.metadata)>.1);
                    assert(CCPMDecodeRMS(word,packet.metadata+1)<0);
                }
                float raw[72],bars[96],shape[72];double levels[72],history[72]={0},path[72];
                FMLegacyUnpack(&packet,raw,bars);
                FMRingShape(raw,shape);
                for (int k=0;k<72;++k) levels[k]=shape[k];
                double peak=CCPMPeak(levels,72);
                assert(CCPMSelectSource(true,t+1,start,t,peak,0,0,0)==CCPMDirect);
                double energy=FMRingEnvelope(history,levels,path);
                assert(energy>0 && FMSpokeEnd(33,CCPMPeak(path,72),1)>FMSpokeEnd(33,0,1));
                double level=CCPMParticleLevel(energy,peak);
                assert(CCPMSparkBudget(20,level,0,0,true)>0);
                assert(!CCPMSparkBudget(0,level,0,0,true));
#endif
                got++;
            }
        }
        int expected=scenario==0||(CURRENT&&(scenario<=3||scenario==6||(scenario>=12&&scenario<=16)||scenario==20))?180:0;
        if (CURRENT && scenario==0) expected-=36; // 72 capture ticks, alternate audio slots
        if(V63) expected=(scenario<=3 || scenario==6 || scenario==20)?180:0;
        printf("%s %-26s %d/180 frames", CURRENT?"65":V63?"63":"R5",names[scenario],got);
        assert(got==expected);
        assert(sharedState[23]>=start);
#if CURRENT
        int state=FMStageResult(sharedState[24],FMNowMS(),start);
        int want[]={FMMixerWritten,FMMixerWritten,FMMixerWritten,FMMixerWritten,FMMixerMatched,
                    FMMixerOutput,FMMixerWritten,FMMixerWriteError,FMMixerCallback,FMMixerMatched,
                    FMMixerMatched,FMMixerWaiting,
                    FMMixerWritten,FMMixerWritten,FMMixerWritten,FMMixerWritten,FMMixerWritten,
                    FMMixerFormat,FMMixerMatched,FMMixerWaiting,FMMixerWritten,FMMixerWaiting};
        assert(state==want[scenario]);
        printf(" stage=%d",state);
        assert(FMStageResult(sharedState[24],FMNowMS()+2000,start)==FMMixerMissing);
#endif
        puts("");
        assert(!notify_set_state(bus.demand,0));
        FMUpdateDemand(true);assert(!requested);
        uint64_t at=lastMS;
        testTime+=50000000;FMRender(1,&flags,NULL,0,512,&b);assert(lastMS==at);
    }
    puts("PASS all stage, publication, timestamp, ack, suppression and stop assertions");
}
'''
def run(src,new,width,v63=False):
    text=(src/'Audio/CCPMMixer.m').read_text()
    c=pre+text[text.index('typedef OSStatus'):text.index('__attribute__((constructor))')]+post
    c=c.replace("CCPMDemand(t,24,","CCPMDemand(t,"+str(width)+",")
    if width==48:
        c=c.replace('FMDemandValue(t,24)','FMDemandValue(t,48)').replace('barCount==24','barCount==48').replace('scenario==6?0:24','scenario==6?0:48')
    if not width:
        c=c.replace('FMDemandValue(t,24)','FMDemandValue(t,0)').replace('barCount==24','barCount==0').replace('scenario==6?0:24','0')
    print("Requested columns",width,flush=True)
    with tempfile.TemporaryDirectory() as tmp:
        exe=Path(tmp)/'route'
        subprocess.run(['cc','-DV63='+str(int(v63)),'-DCURRENT='+str(int(new)),'-std=c11','-O1','-g','-Wall','-Wextra','-Werror','-no-pie',
                        '-fsanitize=address,undefined','-fno-sanitize-recover=all','-I'+str(src/'Audio'),
                        '-I'+str(src/'Tests/Fakes'),'-x','c','-','-o',str(exe),'-lm'],input=c.encode(),check=True)
        subprocess.run([str(exe)],env={**os.environ,'ASAN_OPTIONS':'detect_leaks=0'},check=True)
if len(sys.argv)>2 and sys.argv[1]=='--compare63':
    for w in (24,0):run(Path(sys.argv[2]).resolve(),False,w,True)
elif len(sys.argv)>1:run(Path(sys.argv[1]).resolve(),False,24)
run(root,True,24)
run(root,True,0)

run(root,True,48)
