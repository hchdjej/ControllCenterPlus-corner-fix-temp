// Feed real PCM into the source model of a live, updating 72-element system
// array. A missing array stays silent. Export positions and levels only.
#include "../../Audio/FMLegacyDSP.h"
#include "../../Audio/CCPMMeasured.h"
#include "../../Common/CCPMAlbumLayout76.h"
#include "../../Common/CCPMContinuity75.h"
#include "../../Common/MusicBars.h"
#include <stdio.h>
#include <assert.h>
int main(void) {
    FMLegacyDSP dsp={0};FMLegacyPrepare(&dsp);
    CCPMLocalProfile local={0};
    unsigned lastCount=0;
    double env[72]={0},out[72],levels[72]={0},measure[96]={0},heights[96]={0};
    double lastBirth=0,prior=0;
    unsigned serial=0;
    FMRingParticle sparks[26]={0};
    for(int i=0;i<351;i++){
        int16_t raw[800];assert(fread(raw,2,800,stdin)==800);
        bool big=i>=105&&i<247;
        double w=big?350:263,h=big?345:162;
        CCPMExpanded sheet={0};CCPMExpansion state={.target=big};
        CCPMusicValues v={.scale=.8,.font=13,.length=1,.spacing=44};
        CCPMusicFrames f=CCPMVisibleFrames(&state,w,h,v,&sheet),orig=f;
        CCPMSpectrumSpace s=CCPMSpectrumFit(&f,w,h,big,true,12);
        CCPMExclusion ex=CCPMFitRing(&f,orig,w,h,big,true,12,&s);
        ex=CCPMAlbumLayout76(&f,orig,w,h,big,true,true,12,s,ex);
        assert(ex.r>0);
        if(big)CCPMSpectrumSheet(&sheet,f,s);
        double reach=1.;
        double side=CCPMRingDisc76(f.side,ex.r,false,3,1,1,&reach);
        unsigned n=CCPMSpectrumCount(f.length);
        if(lastCount!=n){CCPMResizeEnvelope(heights,lastCount,n);lastCount=n;}
        uint64_t tick=10000+i*1000/30;
        double now=tick*.001;
        float x[512],ring[72],ignored[96];
        for(int k=0;k<512;k++)x[k]=raw[288+k]/32768.f;
        FMLegacyFrame packet={0};
        assert(FMLegacyAnalyze(&dsp,x,512,0,tick,&packet));
        FMLegacyUnpack(&packet,ring,ignored);
        if(i>=3) CCPMLocalAccept(&local,ring,72,tick,true);
        bool live=CCPMLocalCurrent(&local,tick);
        if(live){
            for(int k=0;k<72;k++)levels[k]=local.ring[k];
            CCPMLocalColumns(&local,measure,n);
        }else {memset(levels,0,sizeof(levels));memset(measure,0,sizeof(measure));}
        double mean=0;
        for(int k=0;k<2;k++){
            mean=FMRingEnvelope(env,levels,out);
            for(unsigned j=0;j<n;j++)heights[j]=FMBarHeight(heights[j],measure[j],j,n);
        }
        double power=CCPMParticleLevel(mean,CCPMPeak(levels,72));
        unsigned births=CCPMSparkBudget(26,power,prior,now-lastBirth,!lastBirth);
        prior=power;
        printf("%d %d %d %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f",
            i,big,n,f.coverX,f.coverY,side,f.labelX,f.labelY,f.font,f.seekX,f.seekY,f.length,f.timeY,
            f.buttonY,f.step,f.stackedTime,s.height,sheet.volumeY,sheet.deviceY);
        for(int j=0;j<72;j++){out[j]=CCPMTip76(32.75,out[j],1,reach);printf(" %.4f",out[j]);}
        for(unsigned j=0;j<n;j++){
            double c=f.seekX-(n-1)*3.+j*6.;
            double cap=CCPMAlbumColumn76(ex,c,s.height,big?f.side:0.);
            printf(" %.3f",fmin(cap,heights[j]));
        }
        printf(" %.3f %.3f %d",f.side,power,live);
        CCPMSparkArea area={f.coverX-1,f.coverY-1,f.labelX-f.coverX-2,ex.base-2-f.coverY,
            f.seekX-f.length*.5-f.coverX,f.seekX+f.length*.5-f.coverX,s.top-f.coverY};
        for(int j=0;j<26;j++){
            FMRingParticle *q=&sparks[j];
            if(q->life<=0){
                if(!births)continue;
                serial++;
                CCPMNewSpark(q,serial,power,MBUnit(serial+97),MBUnit(serial+10),MBUnit(serial+77),serial%4);
                int k=(int)lrint(atan2(q->dy,q->dx)*72/MBTau)+90;
                q->radius=fmax(CCPMSparkOrigin(q->dx,q->dy,32,0),out[k%72]+3.5);
                lastBirth=now;births--;
            }
            double a=CCPMStepSpark(q,1./30.,area,side/64.);
            if(a>0)printf(" %.3f %.3f %.4f",f.coverX+q->dx*q->radius*side/64.,f.coverY+q->dy*q->radius*side/64.,a);
        }
        puts("");
    }
}
