// Replay album layout, radial bounds, spectrum exclusion, real particle dynamics
// and the per-frame birth limit. No Core Animation or display assumptions.
#include "../Common/CCPMAlbumLayout76.h"
#include "../Common/MusicBars.h"
#include "../MusicPlus/AlbumSignal.h"
#include "../Common/CCPMSparkFit79.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>
typedef struct {CCPMSparkArea area;double badgeSide,diameter,reach,start,strength,extra,corner;} Box79;
static Box79 box79(bool big,double width,double height,bool progress,double strength,bool zoom) {
    CCPMusicValues v={.8,0,0,0,0,13,0,0,1,0,44};
    CCPMExpanded sheet={0};
    CCPMExpansion state={.target=big};
    CCPMusicFrames f=CCPMVisibleFrames(&state,width,height,v,&sheet),header=f;
    assert(f.side && (!!sheet.music.side)==big);
    double knob=12;
    CCPMSpectrumSpace s=CCPMSpectrumFit(&f,width,height,big,true,knob);
    CCPMExclusion ex=CCPMFitRing(&f,header,width,height,big,true,knob,&s);
    ex=CCPMAlbumLayout76(&f,header,width,height,big,true,true,knob,s,ex);
    bool stacked=!big && CCPMusicPortrait(width,height);
    double lower=ex.r?ex.base-2:s.top-1;
    double room=fmin(fmin(f.coverX,width-f.coverX),fmin(f.coverY,f.seekY-f.coverY-6));
    room=fmin(room,s.top-f.coverY-1);
    if (stacked) {
        lower=fmin(lower,f.labelY-ceil(f.font*1.22)-2);
        room=fmin(room,f.labelY-f.coverY-ceil(f.font*1.22)-2);
    } else room=fmin(room,f.labelX-f.coverX-2);
    Box79 b={.area={f.coverX-1,f.coverY-1,(stacked?width:f.labelX)-f.coverX-2,lower-f.coverY,
        ex.r?f.seekX-f.length*.5-f.coverX:0,ex.r?f.seekX+f.length*.5-f.coverX:0,s.top-f.coverY},
        .badgeSide=big?f.side:0,.corner=32,.strength=strength,.extra=progress?3.75:0,.start=FMAlbumGeometry(progress,3).start};
    b.diameter=CCPMRingDisc76(f.side,ex.r?ex.r:fmax(f.side/2,room-1),progress,3,strength,zoom?1.095:1,&b.reach);
    return b;
}
static double spawn79(FMRingParticle *p,unsigned *serial,double level,const double *ring,
                       Box79 b,double dt,double scale,bool fit,bool solo) {
    unsigned k=++*serial;
    CCPMNewSpark(p,k,level,MBUnit(k),MBUnit(k+10),MBUnit(k+20),k%4);
    if(fit)return CCPMStartFit79(p,dt,b.area,scale,b.badgeSide,b.corner,b.extra,ring,b.start,b.strength,b.reach,solo);
    p->radius=CCPMSparkOrigin(p->dx,p->dy,b.corner,b.extra);
    int spoke=(int)lrint(atan2(p->dy,p->dx)*(72./MBTau))+90;
    p->radius=fmax(p->radius,CCPMTip76(b.start,ring[spoke%72],b.strength,b.reach)+3.5);
    return CCPMStepSpark(p,dt,b.area,scale);
}
static void replay79(unsigned limit,bool fit) {
    unsigned covered[2]={0},gaps[2]={0},maxGap[2]={0},count[2]={0},births[2]={0},clipped[2]={0},streak=0,serial=0;
    double prev=0,birth=0,now=0;
    FMRingParticle pool[50]={0};
    for (unsigned j=0;j<36000;j++) {
        unsigned big=j/150%2;
        bool zoom=j/1200%2;
        Box79 b=box79(big,big?375:160,big?640:160,j/600%2,j/300%2?2.5:1.,zoom);
        double dt=(j/3000%2)?1./20:1./30;
        double level=.40+.57*MBUnit(j),scale=b.diameter/64.*(zoom?1+.095*level:1.);
        now+=dt;
        double ring[72];
        for(unsigned i=0;i<72;i++)ring[i]=level*(.6+.4*MBUnit(i+j));
        unsigned spawn=CCPMSparkBudget(limit,level,prev,now-birth,!birth);
        unsigned visible=0;
        for(unsigned i=0;i<limit;i++) {
            FMRingParticle *p=&pool[i];
            double alpha=0;
            if (fit && p->life>0) {
                alpha=CCPMStepFit79(p,dt,b.area,scale,b.badgeSide);
                if(!alpha && !spawn && CCPMRefill80(pool,limit,level,now-birth))spawn=1;
            }
            if (p->life<=0) {
                if (!spawn)continue;
                alpha=spawn79(p,&serial,level,ring,b,dt,scale,fit,limit==1);
                births[big]++;clipped[big]+=alpha<=0;
                birth=now;spawn--;
            } else if(!fit)alpha=CCPMStepSpark(p,dt,b.area,scale);
            assert(alpha>=0 && alpha<=1);
            if (big && alpha>0) {
                double edge=fmax(16.,22*b.badgeSide/76.),lo=b.badgeSide*.5-.59*edge;
                double x=p->dx*p->radius*scale,y=p->dy*p->radius*scale;
                if(x>=lo && x<=lo+edge && y>=lo && y<=lo+edge) {
                    covered[big]++;assert(!fit);continue;
                }
            }
            visible+=alpha>0;
        }
        if (!(j%150)) streak=0;
        if(!visible) {
            ++streak;++gaps[big];
            if(streak>maxGap[big])maxGap[big]=streak;
        } else streak=0;
        prev=level;count[big]++;
    }
    if (fit) for (unsigned k=0;k<2;k++) {
        assert(!covered[k] && !clipped[k] && maxGap[k]<=2);
        assert(!gaps[k]);
    }
    for(unsigned k=0;k<2;k++)printf("v%u limit=%u expanded=%u badge overlaps %u, invisible births %u/%u, empty ticks %u/%u, longest gap %u.\n",fit?80:78,limit,k,covered[k],clipped[k],births[k],gaps[k],count[k],maxGap[k]);
}
int main(void){
    FMRingParticle pool[50]={0};
    assert(!CCPMRefill80(pool,50,0,.05));pool[20].life=.5;
    assert(!CCPMRefill80(pool,50,.65,.05)); pool[20].life=0;
    assert(CCPMRefill80(pool,50,.65,.05));
    assert(!CCPMRefillSolo79(1,0,.03) && !CCPMRefillSolo79(1,.002,.04));
    assert(!CCPMRefillSolo79(1,.8,.116) && !CCPMRefillSolo79(5,.8,.025));
    assert(CCPMRefillSolo79(1,.5,.04));
    for(int i=0;i<2;i++){replay79(1,i);replay79(5,i);replay79(20,i);replay79(50,i);}
    return 0;
}
