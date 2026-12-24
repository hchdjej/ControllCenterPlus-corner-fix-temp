#include "../Common/MusicBars.h"
#include "../Common/MusicExpanded.h"
#include "../MusicPlus/AlbumMath.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
typedef struct {
    unsigned segments,lights,stars;
    double extent,weight;
} Stats;
static void point(Stats *p,double x,double y,double w,MBColor rgb,double alpha) {
    assert(isfinite(x)&&isfinite(y)&&w>0&&w<100&&alpha>=0&&alpha<=1);
    assert(rgb.r>=0&&rgb.r<=1 && rgb.g>=0&&rgb.g<=1 &&rgb.b>=0&&rgb.b<=1);
    p->extent=fmax(p->extent,fmax(fabs(x),fabs(y))+w*.5);
}
static void stroke(void *ctx,double x,double y,double u,double v,double width,MBColor rgb,double alpha) {
    Stats *p=ctx;
    point(p,x,y,width,rgb,alpha);point(p,u,v,width,rgb,alpha);
    p->segments++;p->weight+=alpha*width*(width+hypot(x-u,y-v));
}
static void spark(void *ctx,double x,double y,double radius,MBColor rgb,double a,double rotation,unsigned shape) {
    Stats *p=ctx;
    assert(isfinite(rotation)&&shape<5);
    point(p,x,y,2*radius,rgb,a);
    if(shape==4)p->lights++;else p->stars++;
}
static void audit(unsigned mode) {
    unsigned draws=0,bursts=0;
    double maxEdge=0;
    for(int fps=30;fps<=60;fps+=30)for(unsigned limit=1;limit<=50;limit+=7){
        MBScene state;
        MBReset(&state,mode,limit);
        double low=1e10,high=0;
        for(int i=0;i<fps*12;i++){
            MBInput signal={0};
            double k=i*60./fps;
            bool full=(i<fps || (int)k%30<3);
            signal.rms=full?.34:i%3?0:-1;
            for(int n=0;n<MBBands;n++)
                signal.v[n]=full?1:.24+.23*cos(.17*k+n*.35);
            MBUpdate(&state,&signal,1./fps,full?.93:.12);
            state.phase=MBTau*state.time/30;
            state.light=(limit<20);
            Stats a={0},b={0};
            MBDraw(&state,(MBPaint){&a,stroke,spark},false);
            MBDraw(&state,(MBPaint){&b,stroke,spark},true);
            assert(a.stars<=limit && !b.stars);
            if (mode==MBOrbit) {
                assert(a.segments==344 && b.segments==344 && a.lights+b.lights==4);
            } else if(mode==MBMystic) {
                assert(a.segments>150 && b.segments>150);
                assert(a.lights+b.lights==4);
            } else if(mode==MBTwinOrbit) {
                assert(a.segments+b.segments==(state.light?380u:604u));
                assert(a.lights+b.lights==4);
            } else {
                assert(!b.segments && !b.lights);
                if (mode==MBMinis) assert(a.segments==70 && !a.lights);
                else assert(a.segments>100 && a.segments<10000);
            }
            draws+=a.segments+b.segments;
            bursts+=a.stars;
            maxEdge=fmax(maxEdge,fmax(a.extent,b.extent));
            low=fmin(low,a.weight);high=fmax(high,a.weight);
            assert(state.bass>=0 && state.bass<=1 && state.energy>=0 && state.energy<=1);
        }
        assert(high>low*(mode>=MBMoon?1.001:1.04));
        MBReset(&state,mode,limit);
        MBInput empty={0};
        for(int i=0;i<60;i++)MBUpdate(&state,&empty,1./fps,0);
        assert(!state.serial && !state.bass && !state.energy);
    }
    printf("style %u  30/60 fps, %u strokes, %u particle draws, bounds %.2f / %.2f\n",mode,draws,bursts,maxEdge,MBRange(mode));
    fflush(stdout);
    assert(maxEdge<=MBRange(mode)+1e-6 && bursts>1000);
}
static void fit(CCPMusicFrames f,double w,double h,bool large) {
    assert(f.side>0);
    double near=fmin(fmin(f.coverX,w-f.coverX),fmin(f.coverY,f.seekY-f.coverY-6));
    near=fmin(near,!large&&CCPMusicPortrait(w,h)?f.labelY-f.coverY-ceil(f.font*1.22)-2:f.labelX-f.coverX-2);
    double room=fmax(f.side*.5,near-1);
    for(unsigned mode=1;mode<MBModeCount;mode++)for(int flags=0;flags<8;flags++){
        bool ring=flags&1,zoom=flags&2,progress=flags&4;
        double size=CCPMDiscSide(f.side,room,ring,progress,10,2.5,zoom);
        size=MBDisc(f.side,size,room,mode,zoom);
        double peak=zoom?1.22:1.056;
        assert(size*peak<=1.52*room+1e-7);
        double factor=size*peak/(2*MBRadius(mode));
        MBContour contour=MBContourFit(mode,(room-1)/factor);
        double extent=MBContourPoint(contour,MBRange(mode))*factor;
        assert(size>0 && size<=f.side && extent<=room+.00001);
        assert(f.coverX-extent>=-1e-4 && f.coverX+extent<=w+.00001);
        assert(f.coverY-extent>=-1e-4 && f.coverY+extent<=f.seekY-.1);
        if(large||!CCPMusicPortrait(w,h))assert(f.coverX+extent<=f.labelX+.001);
        else assert(f.coverY+extent<=f.labelY-ceil(f.font*1.22)+.001);
    }
}
static void layout(void){
    for(unsigned mode=1;mode<MBModeCount;mode++) {
        double size=MBDisc(64,64,46,mode,false);
        if(mode==MBMystic) assert(fabs(size-1.10*46/1.056)<1e-8);
        else assert(fabs(size-64)<1e-8);
    }
    int n=0;
    int dims[][2]={{169,256},{343,166},{256,166},{166,166}};
    for(int m=0;m<4;m++)for(int j=6;j<=18;j++)for(int b=0;b<64;b++){
        double w=dims[m][0],h=dims[m][1];
        CCPMusicValues v={.scale=j*.1,.font=b&1?18:10,.length=1,.spacing=35,
            .artX=b&2?70:-70,.artY=b&4?70:-70,.textX=b&8?90:-90,.textY=b&16?90:-90,.timeY=b&32?55:-55};
        fit(CCPMusicFit(w,h,v),w,h,false);n+=8*(MBModeCount-1);
    }
    for(int w=218;w<=580;w+=4)for(int h=225;h<=520;h+=5){
        fit(CCPMExpandFit(w,h).music,w,h,true);n+=8*(MBModeCount-1);
    }
    printf("PASS %d combinations of layouts, zoom, ring, progress, collapsed and expanded modes\n",n);
}
int main(void) {
    assert(!MBStyle(-1)&&!MBStyle(MBStoredMax+1)&&!MBStyle(1.5)&&!MBStyle(NAN)&&!MBStyle(INFINITY));
    for(unsigned mode=1;mode<MBModeCount;mode++)audit(mode);
    layout();
    MBScene scene;
    for(int i=0;i<120000;i++) {
        unsigned mode=i%MBModeCount,limit=i%51;
        MBReset(&scene,mode,limit);
        MBInput a={.rms=i%2?NAN:-1};
        for(int j=0;j<48;j++)a.v[j]=j%2?1:NAN;
        MBUpdate(&scene,&a,i%3?1./60:NAN,1);
        assert((!scene.serial)==(!mode||!limit));
        assert(scene.serial<=limit && isfinite(scene.energy) && isfinite(scene.bass));
        MBReset(&scene,mode,limit);assert(!scene.serial && !scene.time);
        for(int j=0;j<50;j++)assert(!scene.sparks[j].life);
    }
    puts("PASS 120000 selector resets with 0-50 particles, no carryover of old sparks");
}
