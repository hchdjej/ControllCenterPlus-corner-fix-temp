// Generates a deterministic host rendering trace. Read 48 kHz mono s16le.
// UIKit and Darwin IPC are not emulated. These are the production math headers.
#include "../../Common/CCPMMotion.h"
#include "../../Common/CCPMSpectrum.h"
#include "../../Common/MusicBars.h"
#include "../../MusicPlus/AlbumMath.h"
#include "../../Audio/CCPMPCM.h"
#include "../../Audio/FMDisplayDSP.h"
#include "../../Audio/FMLegacyDSP.h"
#include <stdio.h>
#include <assert.h>
static unsigned seed=625;
static double unit(void){return MBUnit(++seed);}
static FILE *grid;
static double factor;
static MBContour profile;
static void emit(int kind,double x,double y,double u,double v,double w,MBColor c,double a) {
    float entry[10]={kind,x,y,u,v,w,c.r,c.g,c.b,a};
    assert(fwrite(entry,sizeof(entry),1,grid)==1);
}
static void stroke(void *p,double x,double y,double u,double v,double width,MBColor c,double a) {
    (void)p;
    double k=profile.limit?.56+.44*profile.scale:1.;
    emit(1,MBContourPoint(profile,x)*factor,MBContourPoint(profile,y)*factor,
            MBContourPoint(profile,u)*factor,MBContourPoint(profile,v)*factor,width*factor*k,c,a);
}
static void spark(void *p,double x,double y,double r,MBColor c,double alpha,double turn,unsigned shape) {
    (void)p;
    if(shape==4)shape=1;
    else {c=MBHex(0xf6ffff);alpha*=.9;}
    emit(2+shape,MBContourPoint(profile,x)*factor,MBContourPoint(profile,y)*factor,
           turn,0,r*factor*(profile.limit?.81:1.),c,alpha);
}
static void edge(void){emit(0,0,0,0,0,0,(MBColor){0},0);}
static double elapsed(double t) {
    if (t<34) return 8.+t;
    if (t<36.9) return t-34.;
    if (t<38) { double f=(t-36.9)/1.1;return 2.9+(68.-2.9)*f*f*(3-2*f); }
    if (t<40) return 68.+t-38;
    return 70.+fmax(t-42,0.);
}
typedef struct { FMRingParticle p[20];unsigned serial;double birth,prev; } Pool;
static void particles(FILE *out,Pool *pool,double *response,double level,double now,double dt,
                      double unitScale,CCPMSparkArea box,bool legacy,unsigned limit) {
    double since=now-pool->birth;
    unsigned births=CCPMSparkBudget(limit,level,pool->prev,since,!pool->birth);
    if (legacy) {
        births=0;
        if (level>=.004 && (!pool->birth || (since>=.05 && (since>=.19-.12*level || level>pool->prev+.05))))
            births=1+(!pool->birth || level>pool->prev+.08)+(level>.6);
    }
    pool->prev=level;
    unsigned live=0;
    for(unsigned i=0;i<limit;i++) {
        FMRingParticle *p=&pool->p[i];
        if(p->life<=0 && births) {
            double a=unit(),r=unit(),v=unit();++pool->serial;
            CCPMNewSpark(p,pool->serial,level,a,r,v,(unsigned)(unit()*4));
            int j=(int)lrint(atan2(p->dy,p->dx)*(72./MBTau))+90;
            p->radius=fmax(34,FMSpokeEnd(32.75,response[j%72],1)+3.5);
            if(legacy){
                p->dx=cos(MBTau*a);p->dy=sin(MBTau*a);
                p->radius=34.+fmax(0.,2.5*r-.5)*.65;
                p->speed=5+7*v+4*level;p->life=p->maxLife=1.9+1.4*v;
            }
            pool->birth=now;--births;
        }
        if (p->life<=0) continue;
        double alpha=CCPMStepSpark(p,dt,box,unitScale);
        if(alpha<=0)continue;
        double u=1.-p->life/p->maxLife;
        if(legacy)alpha=fmin(1,.24+u/.09)*fmin(1,p->life/.72);
        fprintf(out,"%s[%.3f,%.3f,%.3f,%.3f,%.3f,%u]",live++?",":"",
            p->dx*p->radius,p->dy*p->radius,p->rotation,legacy?.72+.48*u:.79+.31*u,alpha,p->style);
    }
}
int main(void) {
    grid=fopen("styles.bin","wb");assert(grid);
    FILE *out=fopen("frames.json","w");assert(out);
    CCPMusicFrames original=CCPMusicFit(263,162,(CCPMusicValues){.8,0,0,0,0,13,0,0,1,0,44});
    CCPMusicFrames f=original;
    CCPMSpectrumSpace s=CCPMSpectrumFit(&f,263,162,false,true,12);
    CCPMusicFrames old=f;
    double oldRoom=fmax(f.side*.5,fmin(f.coverY,s.top-f.coverY-1)-1);
    double small=CCPMDiscSide(f.side,oldRoom,true,false,3,1,false);
    CCPMExclusion ex=CCPMFitRing(&f,original,263,162,false,true,12,&s);
    double side=CCPMDiscSide(f.side,ex.r,true,false,3,1,false);
    unsigned n=CCPMSpectrumCount(f.length);assert(n==24);
    fprintf(out,"{\"size\":[%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f],\"frames\":[",
      f.coverX,f.coverY,side,f.labelX,f.labelY,f.seekY,f.buttonY,f.step,old.coverY,old.labelY,small,ex.r,f.seekX,f.length);
    Pool p={0},q={0},deco[6]={0};
    for (int k=1;k<6;k++)deco[k].serial=k*137;
    double bars[96]={0},hist[72]={0},response[72]={0},samples[72]={0},energy=0;
    static FMLegacyDSP dsp,dsp48;FMLegacyPrepare(&dsp);FMLegacyPrepare(&dsp48);
    MBScene scenes[6];for(int k=1;k<=5;k++) {
        MBReset(&scenes[k],k,20-CCPMOuterSparks(20,true,true));scenes[k].compact=true;
    }
    FMMeteor dust[48];unsigned trails=0,frames=0,active=0;
    int16_t raw[800];double spawn=0;uint64_t seen=0;CCPMRecovery recover={0};unsigned reload=0;
    float window[512],ring[72],linear[96],shape[72]={0},target[96]={0};
    while (fread(raw,2,800,stdin)==800) {
        unsigned j=frames++;
        double time=j/60.,now=time+100;
        bool capturing=time>=32 && time<39, playing=time<40 || time>=42, missing=time>=46.6 && time<48.55;
        unsigned fps=CCPMFrameRate(capturing,false,false);
        if (j%(60/fps)) continue;
        double dt=1./fps;
        unsigned steps=CCPMFrameSteps(dt);
        uint64_t ms=(uint64_t)lrint(now*1000.);
        if (j==34*60 || j==42*60) {
            memset(hist,0,sizeof(hist));memset(bars,0,sizeof(bars));p=q=(Pool){0};trails=0;
            FMLegacyPrepare(&dsp);
        }
        size_t count=CCPMWindow(raw,800,sizeof(raw),1,CCPMSigned16,window);
        if (playing && !missing) {
            FMLegacyFrame frame;
            assert(FMLegacyAnalyze(&dsp,window,count,n,j+1,&frame));
            FMLegacyUnpack(&frame,ring,linear);
            FMRingShape(ring,shape); FMBarShape(linear,target,n);seen=ms;
        }
        if (!playing || !CCPMRecent(ms,seen,240)) {
            memset(shape,0,sizeof(shape));memset(target,0,sizeof(target));
        }
        if (j%21==0 && CCPMReopen(&recover,ms,seen,playing)) ++reload;
        for (unsigned i=0;i<72;i++)samples[i]=shape[i];
        for(unsigned sub=0;sub<steps;sub++){
            energy=FMRingEnvelope(hist,samples,response);
            for(unsigned i=0;i<n;i++) bars[i]=FMBarHeight(bars[i],target[i],i,n);
        }
        double level=CCPMParticleLevel(energy,CCPMPeak(samples,72));
        if (time>=21 && time<31) {
            FMLegacyFrame frame;
            assert(FMLegacyAnalyze(&dsp48,window,count,48,j+1,&frame));
            FMLegacyUnpack(&frame,ring,linear);
            MBInput in={0};memcpy(in.v,linear,sizeof(in.v));
            for(size_t k=0;k<count;k++)in.rms+=window[k]*window[k];
            in.rms=sqrt(in.rms/count);
            for(int k=1;k<=5;k++){
                MBUpdate(&scenes[k],&in,dt,level);
                factor=side/(2*MBRadius(k));
                profile=MBContourFit(k,(ex.r-1)/factor);
                if (time>=22) for(int z=1;z>=0;z--) {
                    MBDraw(&scenes[k],(MBPaint){0,stroke,spark},z);edge();
                }
            }
        }
        fprintf(out,"%s{\"j\":%u,\"e\":%.4f,\"pos\":%.4f,\"r\":[",active++?",":"",j,energy,elapsed(time));
        for(unsigned i=0;i<72;i++)fprintf(out,"%s%.3f",i?",":"",FMSpokeEnd(32.75,response[i],1.));
        fprintf(out,"],\"h\":[");
        for(unsigned i=0;i<n;i++) {
            double x=f.seekX-(n-1)*3.+6.*i;
            double a=CCPMBarLimit(ex,x,s.height);
            fprintf(out,"%s%.3f",i?",":"",fmin(a,bars[i])*s.height/32.);
        }
        fprintf(out,"],\"old\":[");
        for(unsigned i=0;i<n;i++)fprintf(out,"%s%.3f",i?",":"",bars[i]);
        fprintf(out,"],\"p\":[");
        CCPMSparkArea box={f.coverX-1,f.coverY-1,f.labelX-f.coverX-2,ex.base-2-f.coverY,
                          f.seekX-f.length*.5-f.coverX,f.seekX+f.length*.5-f.coverX,s.top-f.coverY};
        particles(out,&p,response,level,now,dt,side/64.,box,false,20);
        fprintf(out,"],\"deco\":[[]");
        if (time>=21 && time<31) for (int k=1;k<=5;k++) {
            fprintf(out,",[");
            particles(out,deco+k,response,level,now,dt,side/64.,box,false,CCPMOuterSparks(20,true,true));
            fprintf(out,"]");
        }
        fprintf(out,"],\"q\":[");
        particles(out,&q,response,level,now,dt,small/64.,(CCPMSparkArea){99,99,99,99,0,0,0},true,20);
        fprintf(out,"],\"d\":[");
        if (!playing) trails=0;
        else {
            spawn+=(time>=36.9 && time<38?.40:.10)*steps;
            while (spawn>=1 && trails<48) {
                FMMeteor *m=&dust[trails++];spawn-=1.;
                m->x=f.length*elapsed(time)/168.+16*(unit()-.5);m->y=4*unit();
                double theta=MBPi/2+(unit()-.5)*MBPi*.7,sp=.3+unit();
                m->vx=cos(theta)*sp;m->vy=sin(theta)*sp;m->size=.8+1.2*unit();m->life=0;
                m->maxLife=30+40*unit();m->swayPhase=MBTau*unit();m->swaySpeed=.02+.04*unit();
            }
        }
        for (unsigned i=0;i<trails;) {
            FMMeteor *m=dust+i;
            FMAdvanceMeteor(m,steps,pow(.92,steps));
            if (m->life>=m->maxLife) {*m=dust[--trails];continue;}
            double age=m->life/m->maxLife;
            fprintf(out,"%s[%.3f,%.3f,%.3f,%.3f,%.3f,%.3f]",i?",":"",m->x,m->y,m->vx,m->vy,m->size,age<.15?age/.15:1.-pow((age-.15)/.85,1.5));
            ++i;
        }
        fprintf(out,"]}");
    }
    fprintf(out,"]}\n");fclose(out);fclose(grid);
    printf("Source ticks %u, rendered ticks %u, reader reopen %u.\n",frames,active,reload);
    return !(frames==3360 && active==3150 && reload==1);
}
