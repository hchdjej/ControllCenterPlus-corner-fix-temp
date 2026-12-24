// Exercise complete 72-band frames and the drawing decisions independently of UIKit.
#include "../MusicPlus/AlbumMath.h"
#include "../MusicPlus/AlbumSignal.h"
#include "../Audio/CCPMPCM.h"
#include "../Audio/FMDisplayDSP.h"
#include <stdio.h>
#include <assert.h>

static void singleBand(void) {
    for (int i=0;i<72;i++) {
        float raw[72]={0},result[72];
        raw[i]=1;
        FMRingShape(raw,result);
        double x[72],history[72]={0},response[72];
        for(int j=0;j<72;j++) x[j]=result[j];
        double e=FMRingEnvelope(history,x,response), peak=CCPMPeak(x,72);
        assert(peak>.35 && e>0 && CCPMPeak(response,72)>.1);
        assert(FMSpokeEnd(33,CCPMPeak(response,72),1)>FMSpokeEnd(33,0,1));
        assert(CCPMSparkBudget(1,CCPMParticleLevel(e,peak),0,0,true)==1);
    }
    puts("PASS all 72 isolated frequency bands affect the ring and can emit a first particle");
}
static void geometry(void) {
    unsigned checks=0;
    for(int a=0;a<3600;a++)for(int r=0;r<=32;r++)for(int e=0;e<=11;e++) {
        double t=a*3.14159265358979323846/1800.,x=fabs(cos(t)),y=fabs(sin(t));
        double d=CCPMSparkOrigin(x,y,r,e);
        double px=fmax(0,d*x-(32-r)),py=fmax(0,d*y-(32-r));
        assert(isfinite(d) && d>=34 && d<=59);
        assert(hypot(px,py)>r+.99);
        checks++;
    }
    printf("PASS %u particle origins outside round, square and rounded covers including progress borders\n",checks);
}
static void formats(void) {
    uint8_t bytes[8*4*1024+1];float out[512];
    unsigned checks=0;
    for (int e=0;e<4;e++) for (unsigned c=1;c<=8;c++) for (unsigned n=32;n<=1024;n+=7) {
        unsigned w=e==CCPMSigned16?2:4;
        memset(bytes,0,sizeof(bytes));
        for(unsigned i=0;i<n;i++){
            float v=(i%2?1:-1)*.25f;int16_t val=(int16_t)(v*32768);
            int32_t wide=(int32_t)(v*(e==CCPMFixed824?16777216.:2147483648.));
            uint8_t *p=bytes+1+((i+1)*c-1)*w;
            if(!e)memcpy(p,&v,w);
            else if(e==CCPMSigned16)memcpy(p,&val,w);
            else memcpy(p,&wide,w);
        }
        unsigned len=c*n*w;
        size_t got=CCPMWindow(bytes+1,n,len,c,e,out);
        assert(got==(n>512?512:n));
        for(unsigned i=0;i<got;i++) assert(out[i]==(((n-got+i)&1)?.25f:-.25f));
        assert(!CCPMWindow(bytes+1,n,len-w,c,e,out));
        assert(!CCPMWindow(bytes+1,n,len-1,c,e,out));
        assert(!CCPMWindow(bytes+1,UINT32_MAX,len,c,e,out));
        checks++;
    }
    printf("PASS %u PCM windows (4 encodings, 1-8 channels, unaligned and truncated buffers)\n",checks);
}
static void song(void) {
    FMLegacyDSP dsp;FMLegacyPrepare(&dsp);
    unsigned changes=0,bursts=0,alive=0,pauseFrames=0,silent=0;
    double maxDelta=0;
    for(int fps=30;fps<=60;fps+=30) for(int mode=0;mode<3;mode++) for(int cap=0;cap<=50;cap+=5) {
        double history[72]={0},old[72]={0},lastSpark=0,previous=0,expires[50]={0};
        unsigned generated=0;
        for(int j=0;j<fps*6;j++){
            double now=100+j/(double)fps;
            uint64_t t=(uint64_t)llround(1000*now);
            bool play=j<4*fps || j>=5*fps;
            if(!play){
                assert(CCPMSelectSource(false,t,100000,t,.9,t,.8,140)==CCPMWaiting);
                memset(expires,0,sizeof(expires));memset(history,0,sizeof(history));
                previous=lastSpark=0;pauseFrames++;continue;
            }
            float in[512]={0};
            bool muted=j>=fps && j<fps*2;
            if(!muted)for(int i=0;i<512;i++){
                double time=now+(i-512)/48000.;
                double bass=.63*exp(-fmod(time,.5)*12.)*sin(6.283185307*93*time);
                double chords=.13*sin(6.283185307*440*time)+.09*sin(6.283185307*880*time);
                in[i]=(float)(bass+chords);
            }
            FMLegacyFrame packet;
            assert(FMLegacyAnalyze(&dsp,in,512,0,t,&packet));
            float raw[72],bars[96],shape[72];
            FMLegacyUnpack(&packet,raw,bars);
            FMRingShape(raw,shape);
            double samples[72],path[72];
            for(int k=0;k<72;k++)samples[k]=shape[k];
            double peak=CCPMPeak(samples,72);
            assert(CCPMSelectSource(true,t,100000,t,peak,0,0,120)==(muted?CCPMSilence:CCPMDirect));
            double energy=FMRingEnvelope(history,samples,path);
            if(mode!=1) {
                double d=0;
                for(int k=0;k<72;k++){
                    assert(path[k]>=0 && path[k]<=1.000001);
                    d=fmax(d,fabs(FMSpokeEnd(33,path[k],1)-FMSpokeEnd(33,old[k],1)));
                    old[k]=path[k];
                }
                if(d>.01)changes++;
                maxDelta=fmax(maxDelta,d);
            }
            if(mode!=0) {
                double level=CCPMParticleLevel(energy,peak);
                unsigned spawn=CCPMSparkBudget(cap,level,previous,now-lastSpark,!lastSpark);
                previous=level;
                if(muted){assert(!spawn);silent++;}
                unsigned live=0;
                for(int k=0;k<cap;k++){
                    if(expires[k]<=now && spawn) {
                        expires[k]=now+2.1;lastSpark=now;spawn--;generated++;
                    }
                    live+=expires[k]>now;
                }
                assert(live<=(unsigned)cap);if(live)alive++;
                if((j==0 || j==5*fps) && cap)assert(live);
            }
        }
        if (cap && mode!=0) assert(generated>0);
        else assert(!generated);
        bursts+=generated;
    }
    assert(changes>2000 && maxDelta>1 && bursts>500 && alive>2000 && silent>0);
    printf("PASS 30/60 fps, ring alone, particles alone, both, 0-50 cap, %u ring changes, %u particles, %u paused frames, %u silent checks\n",changes,bursts,pauseFrames,silent);
}
static void backup(void){
    assert(CCPMSelectSource(true,2000,1000,0,0,0,0,0)==CCPMWaiting);
    assert(CCPMSelectSource(true,2000,1000,0,0,0,0,90)==CCPMWaiting);
    assert(CCPMSelectSource(true,2000,1000,1900,0,0,0,90)==CCPMSilence);
    assert(CCPMSelectSource(true,2000,1000,1900,.5,1999,.7,90)==CCPMDirect);
    assert(CCPMSelectSource(true,2000,1000,1759,.5,1999,.7,90)==CCPMWave);
    assert(CCPMSelectSource(true,2000,1900,1899,.9,1899,.7,90)==CCPMWaiting);
    FMEnvelope env={0};
    for(unsigned j=0;j<600;j++){
        FMProfile p;
        float a[4]={.18f,.11f,.12f,.5f},buf[64],values[72],shape[72];
        assert(FMAnalyze(&env,a,4,0,false,10+j/60.,j+1,&p));
        FMUnpack(&p,buf);
        for(int i=0;i<72;i++) values[i]=FMResample(buf,i,72,true);
        FMRingShape(values,shape);
        double x[72];for(int i=0;i<72;i++) x[i]=shape[i];
        double peak=CCPMPeak(x,72);
        assert(CCPMSelectSource(true,2000+j,1000,0,0,2000+j,peak,100)==CCPMWave);
        assert(CCPMSparkBudget(10,CCPMParticleLevel(0,peak),0,0,true));
    }
    puts("PASS 600 waveform frames, source recovery, no invented tempo, seek, silence and stale-session rejection");
}
int main(void){singleBand();formats();geometry();song();backup();}
