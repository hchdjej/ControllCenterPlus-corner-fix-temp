// Compare delivered sources at identical display ticks on a virtual clock.
// No iOS timers, IPC or GPU. Initial DSP rows and spectrum targets are cached,
// then both versions have independent envelopes, bar heights and spark pools.
#define _POSIX_C_SOURCE 200809L
#define main sparkReferenceMain
#include "sparks79.c"
#undef main
#include "reference79.h"
#include "../Common/CCPMContinuity80.h"
#include "../Common/CCPMContinuity75.h"
#include "../Common/CCPMVisualHealth77.h"
#include "../Common/CCPMMotion.h"
#include "../Common/CCPMContinuity79.h"
#include "../Audio/FMDisplayDSP.h"
#include <inttypes.h>
#include <omp.h>
#include <stdlib.h>
#ifdef NDEBUG
#error Assertions must remain enabled
#endif
enum {Rounds=50000,SessionCount=40000,Rows=512,Layouts=8};
typedef uint64_t U;
typedef struct {double ring[72],cols[2][51],peak;} Sample;
static Sample sample[Rows];
static Box79 boxes[Layouts][2][2];
static inline U next80(U *s){
    U x=*s; x^=x<<13;x^=x>>7;x^=x<<17;return *s=x;
}
static void prepare80(void){
    for(unsigned j=1;j<Rows;j++){
        float x[72],r[72];
        double gain=j%13==0?.02:.10+.89*MBUnit(j*431);
        for(unsigned k=0;k<72;k++)x[k]=gain*MBUnit(j*73+k);
        if(j<=72) {memset(x,0,sizeof x);x[j-1]=.95;}
        FMRingShape(x,r);
        for(unsigned k=0;k<72;k++)sample[j].ring[k]=r[k];
        sample[j].peak=CCPMPeak(sample[j].ring,72);
        CCPMProject79(x,72,sample[j].cols[0],24);
        CCPMProject79(x,72,sample[j].cols[1],51);
        assert(sample[j].peak>0 && CCPMPeak(sample[j].cols[0],24)>0 && CCPMPeak(sample[j].cols[1],51)>0);
    }
    static const unsigned size[Layouts][2]={{160,160},{144,140},{180,120},{255,175},{240,244},{320,292},{350,272},{350,345}};
    for(unsigned k=0;k<Layouts;k++)for(unsigned p=0;p<2;p++)for(unsigned v=0;v<2;v++)
        boxes[k][p][v]=box79(k>=4,size[k][0],size[k][1],p,v?2.5:1.,true);
}
typedef struct {U stamp,changed;unsigned id;CCPMDelivery80 rate;} Channel;
static inline void offer(Channel *s,U now,unsigned id){
    if(now<=s->stamp)return;
    // Distinct catalogue IDs represent distinct 72-band rows.
    if (!s->stamp || s->id!=id || now-s->stamp>120)s->changed=now;
    s->id=id;s->stamp=now;CCPMArrival80(&s->rate,now);
}
typedef struct {
    double env[72],out[72],h[51],prev,birth;
    FMBeatState zoom;
    FMRingParticle pool[50];
    unsigned serial,priorID,priorSource,width;
} Visual;
typedef struct {
    U noInput,wrong,late,held,stale,switches,empty,created,hidden,filters,reused,silentBirth;
    U check;
} Result;
typedef struct {
    U n,recorded,big,hot,active,interrupt,unavailable,alternatives,resize,agree,sameClock;
    Result version[2];
} Trial;
static inline unsigned select79(U t,Channel a,Channel b,Channel l,bool steadyA,bool steadyB){
    unsigned src=CCPMSelectSource(true,t,1,a.stamp,steadyA?0:sample[a.id].peak,
                    b.stamp,steadyB?0:sample[b.id].peak,0);
    if(src==CCPMDirect || src==CCPMWave)return src;
    if(l.id && CCPMRecent(t,l.stamp,120))return CCPMLocal;
    return CCPMSelectSource(true,t,1,a.stamp,sample[a.id].peak,b.stamp,sample[b.id].peak,0);
}
static inline unsigned select80(U t,Channel a,Channel b,Channel l,bool steadyA,bool steadyB,bool rec){
    unsigned ga=CCPMGrade80(t,1,a.stamp,sample[a.id].peak,steadyA,rec,&a.rate);
    unsigned gb=CCPMGrade80(t,1,b.stamp,sample[b.id].peak,steadyB,rec,&b.rate);
    enum CCPMSource empty=CCPMSelectSource(true,t,1,a.stamp,0,b.stamp,0,0);
    return CCPMPick80(t,a.stamp,ga,b.stamp,gb,l.id?l.stamp:0,empty);
}
static inline Channel chosen(unsigned src,Channel a,Channel b,Channel l) {
    return src==CCPMDirect?a:src==CCPMWave?b:src==CCPMLocal?l:(Channel){0};
}
static inline U ready(Channel c,U t) {
    return c.id && CCPMRecent(t,c.stamp,120)?c.stamp:0;
}
static inline void display80(Visual *v,Result *o,unsigned version,unsigned src,Channel selected,
                  U t,U latest,unsigned newID,double dt,bool big,unsigned cap,const Box79 *box,
                  bool full,unsigned tick) {
    unsigned id=selected.id;
    o->noInput+=!id;
    o->wrong+=(!id)!=(!latest);
    o->late+=id && !CCPMRecent(t,selected.stamp,120);
    o->held+=id && v->priorID==id && latest>selected.stamp && newID!=id;
    o->stale+=id && latest>=selected.stamp+64;
    o->switches+=id && v->priorID && src!=v->priorSource;
    v->priorID=id;v->priorSource=src;
    const Sample *s=sample+id;
    unsigned steps=CCPMFrameSteps(dt);
    unsigned width=big?51:24;
    double energy=0;
    if(full){
        if(!version) {
            for(unsigned i=0;i<steps;i++) {
                energy=FMRingEnvelope79(v->env,s->ring,v->out);
                FMBeatStep(&v->zoom,energy,1.);
            }
            o->filters+=steps;
        } else {
            energy=FMRenderRing80(v->env,s->ring,v->out,steps,&v->zoom,1.);
            o->filters++;
        }
        if(v->width!=width){
            if(v->width)CCPMResizeEnvelope(v->h,v->width,width);
            v->width=width;
        }
        for(unsigned i=0;i<width;i++) {
            double x=v->h[i];
            for(unsigned k=0;k<steps;k++)x=FMBarHeight(x,s->cols[big][i],i,width);
            v->h[i]=x;
        }
    } else {
        // Optional quick mode, retaining one full signal sample, one bar and
        // the particle pool. Full paired runs use full=1 at every tick.
        unsigned i=tick%72,j=tick%width;
        double x=v->env[i],target=s->ring[i];
        for(unsigned k=0;k<steps;k++) {
            x=FMUnit(fma(target-x,target>x?fma(target,.1,.46):.12,x));
            v->h[j]=FMBarHeight(v->h[j],s->cols[big][j],j,width);
            FMBeatStep(&v->zoom,x,1.);
        }
        v->env[i]=v->out[i]=energy=x;
    }
    assert(energy>=0 && energy<=1 && v->zoom.scale>=.99 && v->zoom.scale<=1.221);
    double now=t*.001,level=CCPMParticleLevel(energy,s->peak);
    double scale=box->diameter/64.*v->zoom.scale;
    unsigned spawn=CCPMSparkBudget(cap,level,v->prev,now-v->birth,!v->birth),visible=0;
    v->prev=level;
    for(unsigned i=0;i<cap;i++) {
        FMRingParticle *p=v->pool+i;
        bool live=p->life>0;
        if(!live && !spawn)continue;
        double fade=live?CCPMStepFit79(p,dt,box->area,scale,box->badgeSide):0;
        if (!spawn && live && fade<=0 && (version?CCPMRefill80(v->pool,cap,level,now-v->birth):
                                                CCPMRefillSolo79(cap,level,now-v->birth))) {
            spawn=1;o->reused++;
        }
        if(fade<=0 && spawn){
            unsigned j=++v->serial;
            CCPMNewSpark(p,j,level,MBUnit(j),MBUnit(j+10),MBUnit(j+20),j%4);
            if(version)fade=CCPMStartFit79(p,dt,box->area,scale,box->badgeSide,box->corner,
                        box->extra,v->out,box->start,box->strength,box->reach,cap==1);
            else fade=CCPMBaselineFit79(p,dt,box->area,scale,box->badgeSide,box->corner,
                        box->extra,v->out,box->start,box->strength,box->reach,cap==1);
            spawn--;v->birth=now;o->created++;o->hidden+=!fade;o->silentBirth+=!id;
        }
        assert(fade>=0 && fade<=1);
        visible+=fade>0;
    }
    o->empty+=level>=.004 && !visible;
    unsigned i=tick%width;
    assert(v->h[i]>=2 && v->h[i]<=32 && isfinite(v->out[tick%72]));
    o->check=(o->check*UINT64_C(0x9E3779B185EBCA87))^(U)(v->out[tick%72]*65536+v->h[i]*8192+id*64+visible);
}
static Trial runTrial80(U seed,bool full) {
    Trial q={0};Channel a={0},b={0},l={0};Visual v[2]={0};U t=100000;
    unsigned width=0;
    const unsigned sizes[]={1,2,5,20,50};
    unsigned cap=sizes[seed%5];
    bool oldActive=false;
    U r0=seed;
    for(unsigned j=0;j<Rounds+10;j++){
        U r=next80(&seed);
        if (!(j%160))r0=r;
        unsigned kind=(unsigned)(r0%12);
        bool rec=((r0>>16)&15)!=0;
        bool big=((r0>>27)&7)>=2;
        bool hot=((r0>>41)&7)<2;
        unsigned hz=CCPMFrameRate(rec,false,hot);
        unsigned ms=1000*(j+1)/hz-1000*j/hz;
        if ((r&255)==7)ms+=20;
        if ((r&8191)==1081)ms+=140;
        t+=ms;
        bool active=j%10002>=2;
        if(!active){
            if(oldActive){
                memset(v,0,sizeof v);a=b=l=(Channel){0};width=0;
            }
            oldActive=false;continue;
        }
        q.n++;q.recorded+=rec;q.big+=big && rec;q.hot+=hot && big && rec;
        if(!oldActive)v[0].zoom.scale=v[1].zoom.scale=1.;
        oldActive=true;q.active++;
        unsigned part=j%160;
        bool trouble=part>=30 && part<135;
        unsigned id=1+(r>>32)%(Rows-1);
        unsigned sub=1+(r>>14)%(Rows-1),local=1+(r>>19)%(Rows-1);
        unsigned age=(r>>7)%12;
        bool send=true,alt=false,backup=false;
        if(trouble) {
            q.interrupt++;
            switch(kind){
                case 0:break;
                case 1:send=false;backup=true;break;
                case 2:send=part%(hz/5)==0;id=38;backup=true;break;
                case 3:send=part%(hz/5)==0;alt=true;backup=true;break;
                case 4:id=44;alt=true;break;
                case 5:send=r%5==0;backup=true;break;
                case 6:age=65+(r>>20)%36;alt=true;break;
                case 7:send=false;break;
                case 8:id=0;break;
                case 9:id=33;break;
                case 10:send=false;alt=true;sub=377;backup=true;break;
                case 11:send=(r&7)==0;alt=(r&1);backup=(r&2);break;
            }
        }
        if(send)offer(&a,t-age,id);
        if(alt)offer(&b,t-(r%7),sub);
        if(backup)offer(&l,t,local);
        else l=(Channel){0};
        if(!alt)b=(Channel){0};
        bool fa=CCPMFlatBands(&(CCPMVariation){.changed=a.changed},a.stamp,rec);
        bool fb=CCPMFlatBands(&(CCPMVariation){.changed=b.changed},b.stamp,rec);
        unsigned src[2]={select79(t,a,b,l,fa,fb),select80(t,a,b,l,fa,fb,rec)};
        U x=ready(a,t),y=ready(b,t),z=ready(l,t);
        U latest=x>y?x:y;
        if(z>latest)latest=z;
        unsigned newest=latest==x?a.id:latest==y?b.id:l.id;
        q.unavailable+=!latest;q.alternatives+=!!x+!!y+!!z>1;
        q.agree+=src[0]==src[1];
        unsigned geometry=4*big+((r0>>33)&3);
        if(width && width!=geometry+1)q.resize++;
        width=geometry+1;
        const Box79 *layout=&boxes[geometry][(r0>>12)&1][(r0>>48)&1];
        for(unsigned m=0;m<2;m++){
            Channel c=chosen(src[m],a,b,l);
            display80(&v[m],q.version+m,m,src[m],c,t,latest,newest,fmin(.064,ms*.001),big,cap,layout,full,j);
        }
        if (src[0]==src[1] && v[0].env[j%72]==v[1].env[j%72] && v[0].out[j%72]==v[1].out[j%72]) q.sameClock++;
    }
    return q;
}
static void merge80(Trial *t,const Trial *x) {
#define ADD(k) t->k+=x->k
    ADD(n);ADD(recorded);ADD(big);ADD(hot);ADD(active);ADD(interrupt);ADD(unavailable);
    ADD(alternatives);ADD(resize);ADD(agree);ADD(sameClock);
    for(unsigned i=0;i<2;i++){
#define METRIC(k) ADD(version[i].k)
        METRIC(noInput);METRIC(wrong);METRIC(late);METRIC(held);METRIC(stale);METRIC(switches);
        METRIC(empty);METRIC(created);METRIC(hidden);METRIC(filters);METRIC(reused);METRIC(silentBirth);
        t->version[i].check^=x->version[i].check;
#undef METRIC
    }
#undef ADD
}
int main(int argc,char **argv){
    unsigned sessions=argc>1?(unsigned)strtoul(argv[1],0,10):SessionCount;
    unsigned stride=argc>2?(unsigned)strtoul(argv[2],0,10):1;
    assert(sessions && sessions<=SessionCount && stride);
    setbuf(stdout,NULL);prepare80();double start=omp_get_wtime();
    Trial total={0};U fullCount=0;
    printf("sessions=%u x %d ticks, threads=%d full_stride=%u seed=17192080\n",sessions,Rounds,omp_get_max_threads(),stride);
    unsigned chunk=sessions<100?20:(sessions>=4000?1000:100);
    for(unsigned j=0;j<sessions;j+=chunk) {
        unsigned stop=j+chunk<sessions?j+chunk:sessions;
        #pragma omp parallel for schedule(dynamic,1)
        for(unsigned i=j;i<stop;i++) {
            U seed=UINT64_C(17192080)+(i+1)*UINT64_C(0x9e3779b97f4a7c15);
            Trial s=runTrial80(seed,i%stride==0);
            assert(s.n==Rounds);
            #pragma omp critical
            {merge80(&total,&s);if(i%stride==0)fullCount+=s.active;}
        }
        printf("sessions %u pairs %" PRIu64 " wall %.2f s running checksums %016" PRIx64 " %016" PRIx64 "\n",
               stop,total.n,omp_get_wtime()-start,total.version[0].check,total.version[1].check);
    }
    assert(total.n==(U)sessions*Rounds && total.active==total.n);
    if(stride==1)assert(fullCount==total.n);
    printf("pairs=%"PRIu64" active=%"PRIu64" full_geometry=%"PRIu64" recording=%"PRIu64" recording_expanded=%"PRIu64" hot_recording_expanded=%"PRIu64"\n",total.n,total.active,fullCount,total.recorded,total.big,total.hot);
    printf("interruption_window=%"PRIu64" no_usable_source=%"PRIu64" concurrent_options=%"PRIu64" layout_changes=%"PRIu64" same_source=%"PRIu64" identical_sampled_tip_and_state=%"PRIu64"\n",total.interrupt,total.unavailable,total.alternatives,total.resize,total.agree,total.sameClock);
    for(unsigned i=0;i<2;i++){
        Result s=total.version[i];
        printf("v%u unavailable=%"PRIu64" missing_or_false=%"PRIu64" expired=%"PRIu64" held_while_fresher=%"PRIu64" behind_64ms=%"PRIu64" source_switches=%"PRIu64"\n",79+i,s.noInput,s.wrong,s.late,s.held,s.stale,s.switches);
        printf("v%u birth_attempts=%"PRIu64" clipped_at_birth=%"PRIu64" empty_when_audible=%"PRIu64" refills=%"PRIu64" false_births=%"PRIu64" spline_passes=%"PRIu64" checksum=%016"PRIx64"\n",79+i,s.created,s.hidden,s.empty,s.reused,s.silentBirth,s.filters,s.check);
        assert(!s.wrong && !s.late && !s.silentBirth && s.noInput==total.unavailable);
    }
}
