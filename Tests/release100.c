#include "../Common/MusicBars.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct {
    MBRailPoint curve[2][MBRailSegments+1];
    unsigned rails,lines,glints,dots;
    double x,y,u,v,w,opacity,signal;
} Face;
static void safe(double x,double y,double r,MBColor c,double a) {
    assert(isfinite(x+y+r+a) && r>0 && a>0 && a<=1);
    assert(hypot(x,y)+r<=MBRange(MBTwinOrbit));
    assert(c.r>=0 && c.r<=1 && c.g>=0 && c.g<=1 && c.b>=0 && c.b<=1);
}
static void path(void *ctx,const MBRailPoint *pts,double w,MBColor c,double a) {
    Face *f=ctx;
    assert(f->rails<2);
    for(int i=0;i<=MBRailSegments;i++) {
        safe(pts[i].x,pts[i].y,.5*w,c,a);
        f->curve[f->rails][i]=pts[i];
        if(f->rails) {
            assert(pts[i].x==-f->curve[0][i].x && pts[i].y==f->curve[0][i].y);
        }
    }
    ++f->rails;
}
static void line(void *ctx,double x,double y,double u,double v,double w,MBColor c,double a) {
    Face *f=ctx;
    safe(x,y,.5*w,c,a); safe(u,v,.5*w,c,a);
    if(x==u && y==v) {++f->dots;return;}
    // Each bar has an outline and a coloured stroke. Check the two cores.
    if(w<12) {
        if((f->lines%4)==1) {
            f->x=x;f->y=y;f->u=u;f->v=v;f->w=w;f->opacity=a;
        } else {
            assert(x==-f->x && y==f->y && u==-f->u && v==f->v);
            assert(a==f->opacity && w==f->w);
        }
        f->signal+=hypot(x-u,y-v);
    }
    ++f->lines;
}
static void glint(void *ctx,double x,double y,double r,MBColor c,double a,double spin,unsigned type) {
    Face *f=ctx;
    assert(type==4 && isfinite(spin));
    safe(x,y,1.65*r,c,a);
    if(f->glints%2) assert(x==-f->x && y==f->y);
    else { f->x=x;f->y=y; }
    ++f->glints;
}
static void draw(MBScene *s,Face *f,bool rear) {
    *f=(Face){0};
    MBDrawWithRails(s,(MBPaint){f,line,glint},rear,path);
    assert(f->rails==2 && f->lines==(s->light?84u:124u));
    assert(f->dots<=(s->light?20u:102u));
    assert(f->lines+f->rails<=161);
}
static void check(MBScene *s) {
    Face front,rear;
    draw(s,&front,false); draw(s,&rear,true);
    assert(front.glints+rear.glints==4);
    assert(front.dots+rear.dots==(s->light?20u:164u));
    for(int k=0;k<2;k++) for(int i=0;i<=MBRailSegments;i+=MBRailSegments) {
        assert(fabs(front.curve[k][i].x-rear.curve[k][i].x)<1e-8);
        assert(fabs(front.curve[k][i].y-rear.curve[k][i].y)<1e-8);
    }
    // The two long axes rotate with equal speed in opposite directions.
    for (int k=0;k<2;k++) {
        MBRailPoint p=front.curve[k][0],q=front.curve[k][MBRailSegments];
        double angle=atan2(p.y-q.y,p.x-q.x);
        double desired=s->phase-.2*MBPi;
        if(k) desired=MBPi-desired;
        assert(fabs(remainder(angle-desired,MBTau))<1e-8);
    }
}
int main(void) {
    assert(MBStored(MBTwinOrbit)==12 && MBModeCount==11);
    for(unsigned i=0;i<=13;i++){
        assert(MBStyle(i)==((i>=4 && i<=13)?i-3:0));
        assert(MBUsesOrbit(MBStyle(i))==(i==5 || i==12 || i==13));
    }
    assert(MBRadius(MBTwinOrbit)==MBRadius(MBOrbit));
    for(int n=10;n<700;n++)assert(MBContourFit(MBTwinOrbit,n).core==0);
    MBScene s;
    MBReset(&s,MBTwinOrbit,30);
    Face quiet,loud;
    draw(&s,&quiet,false);
    MBInput input={.rms=.35};
    for(int i=0;i<MBBands;i++)input.v[i]=1;
    MBUpdate(&s,&input,1./60,0);
    draw(&s,&loud,false);
    assert(loud.signal>quiet.signal*2.);
    unsigned checks=0;
    for(int sign=-1;sign<=1;sign+=2)for(int period=10;period<=120;period+=10){
        MBReset(&s,MBTwinOrbit,20);
        s.reverse100=sign<0;
        int fps=period%30==0?60:30;
        for(int i=0;i<period*fps;i++) {
            input.rms=.15+.13*sin(.14*i);
            for(int j=0;j<MBBands;j++)input.v[j]=MBUnit(i*48+j);
            MBUpdate(&s,&input,1./fps,0);
            s.phase=MBOrbitAdvance94(s.phase,sign*MBTau/period,1./fps);
            s.light=i%2;
            check(&s);checks++;
        }
        assert(fabs(remainder(s.phase,MBTau))<1e-8);
    }
    printf("PASS %u twin frames, mirrored rails, opposite spin, depth seams, glints, meter response and 10..120s periods\n",checks);
}
