#include "../Common/MusicBars.h"
#include <assert.h>
#include <stdio.h>

typedef struct { unsigned rails,lines,heads; double length,max; } Meter101;
static void bounds(Meter101 *m,double x,double y,double r,MBColor c,double a){
    assert(isfinite(x+y+r+a+c.r+c.g+c.b) && r>0 && a>0 && a<=1);
    assert(c.r>=0 && c.r<=1 && c.g>=0 && c.g<=1 && c.b>=0 && c.b<=1);
    m->max=fmax(m->max,hypot(x,y)+r);
    assert(m->max<=MBRange(MBMystic));
}
static void stroke(void *ctx,double x,double y,double u,double v,double w,MBColor c,double a){
    Meter101 *m=ctx;
    bounds(m,x,y,w*.5,c,a);bounds(m,u,v,w*.5,c,a);
    m->lines++;
    m->length+=hypot(x-u,y-v);
}
static void glint(void *ctx,double x,double y,double r,MBColor c,double a,double rot,unsigned shape){
    Meter101 *m=ctx;
    assert(shape==4 && isfinite(rot));
    bounds(m,x,y,r*1.65,c,a);
    m->heads++;
}
static void path(void *ctx,const MBRailPoint *p,double w,MBColor c,double a){
    Meter101 *m=ctx;
    for(int i=0;i<=MBRailSegments;i++)bounds(m,p[i].x,p[i].y,w*.5,c,a);
    m->rails++;
}
static Meter101 paint(MBScene *s){
    Meter101 m={0};
    MBPaint p={&m,stroke,glint};
    MBDrawWithRails(s,p,true,path);
    MBDrawWithRails(s,p,false,path);
    unsigned expected=s->light?32:44;
    assert(m.heads==4 && (m.rails==expected || m.rails==expected+6));
    assert(m.lines<(s->light?340u:800u));
    return m;
}
static double attack(int fps,double gain,int type){
    MBScene state;
    MBReset(&state,MBMystic,20);
    state.mystic.gain=gain;
    MBInput steady={.rms=-1};
    for(int j=0;j<MBBands;j++)steady.v[j]=.045;
    for(int i=0;i<fps;i++)MBUpdate(&state,&steady,1./fps,0);
    double floor=state.mystic.drive;
    assert(floor<.05);
    MBInput hit=steady;
    if(type==0)for(int i=0;i<6;i++)hit.v[i]=.23;
    if(type==1)for(int i=21;i<40;i++)hit.v[i]=.17;
    if(type==2)hit.rms=.13;
    double peak=0;
    for(int i=0;i<fps/2;i++){
        MBUpdate(&state,i<.046*fps?&hit:&steady,1./fps,0);
        peak=fmax(peak,state.mystic.drive);
    }
    assert(state.mystic.drive<floor+.03);
    return peak-floor;
}
int main(void){
    assert(MBStored(MBMystic)==13 && MBStyle(13)==MBMystic && MBUsesOrbit(MBMystic));
    int rates[]={20,24,30,60,90,120};
    for(int f=0;f<6;f++)for(int t=0;t<3;t++){
        double a=attack(rates[f],.5,t),b=attack(rates[f],1.25,t),c=attack(rates[f],2,t);
        assert(b>.26 && a<b && b<c);
    }
    MBScene s;
    MBReset(&s,MBMystic,12);
    MBInput zero={.rms=-1};
    for(int i=0;i<300;i++)MBUpdate(&s,&zero,1./60,0);
    assert(!s.mystic.drive && !s.serial);
    Meter101 low=paint(&s);
    s.mystic.drive=1.;
    assert(paint(&s).length>low.length*1.65);
    MBMysticPath101 b=MBMysticPathFor101(&s,0);
    assert(b.open==0 && b.rx>b.ry);
    s.mystic.cycle=MBPi;
    b=MBMysticPathFor101(&s,0);
    assert(b.open==1 && fabs(b.rx-b.ry)<1e-8);
    assert(b.rx-MBMysticPathFor101(&s,1).rx>50);
    unsigned frames=0;
    double far=0;
    for(int sign=-1;sign<2;sign+=2){
        for(int speed=10;speed<=120;speed+=10){
            MBReset(&s,MBMystic,20);
            for(int i=0;i<speed*30;i++){
                MBMysticMove101(&s,sign*MBTau/speed,1./30,false);
                s.light=(i%2==1);
                s.mystic.drive=i%3?1.:MBUnit(i);
                s.mystic.shimmer=1.;
                s.bass=s.energy=1;
                for(int band=0;band<MBBands;band++)s.v[band]=1;
                assert(s.reverse100==(sign<0));
                assert(fabs(remainder(s.phase-sign*MBTau*(i+1)/(30.*speed),MBTau))<1e-9);
                for(int k=0;k<2;k++){
                    MBMysticPath101 axis=MBMysticPathFor101(&s,k);
                    MBRailPoint a=MBMysticPoint101(axis,MBPi,0),q=MBMysticPoint101(axis,-MBPi,0);
                    assert(hypot(a.x-q.x,a.y-q.y)<1e-8);
                }
                Meter101 m=paint(&s);
                far=fmax(far,m.max);
                double c=s.mystic.cycle,p=s.phase;
                MBMysticMove101(&s,MBTau/10,.03,true);
                assert(s.mystic.cycle==c && s.phase==p);
                frames++;
            }
        }
    }
    MBReset(&s,MBTwinOrbit,20);
    assert(!s.mystic.cycle && !s.mystic.drive);
    printf("PASS %u mystical orbit frames, maximum edge %.3f, 54 dynamics tests at 20-120 Hz, silence, reverse and accessibility\n",frames,far);
}
