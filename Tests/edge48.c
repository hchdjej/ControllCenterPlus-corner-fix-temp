#include "../Common/GlowContour.h"
#include <stdio.h>
#include <assert.h>
#include <string.h>

static unsigned char bitmap[480*480*4];
static unsigned long clockCases,probes,arcCases;
static double largestError,largestJump,closest;
static double distance(CCGTrack p,double x,double y){
    double ax=fabs(x-p.w/2)-p.w/2+p.radius,ay=fabs(y-p.h/2)-p.h/2+p.radius;
    return p.radius-hypot(fmax(ax,0),fmax(ay,0))-fmin(fmax(ax,ay),0);
}
static void corner(double w,double h,double r,int alternate){
    int side=ceil(r*1.72*4)+4;
    assert(side<=480);
    for(int j=0;j<side;j++)for(int i=0;i<side;i++){
        double x=(i+.5)/4.,y=(j+.5)/4.;
        double dx=fmax(0.,r-fmin(x,w-x)),dy=fmax(0.,r-fmin(y,h-y));
        double d=alternate?r-sqrt(sqrt(dx*dx*dx*dx+dy*dy*dy*dy)):r-hypot(dx,dy);
        bitmap[(j*side+i)*4+3]=(unsigned char)round(255*fmin(1.,fmax(0.,.5+4*d)));
    }
    for(int level=1;level<=5;level++)for(int scale=2;scale<=3;scale++){
        CCGTrack p=CCGFit(w,h,r,level,scale);
        CCGArc stored={0};
        int ok=CCGReadContour(p,bitmap,side,side*4,4,&stored);
        if(!ok || !CCGUseArc(&p,&stored)){fprintf(stderr,"corner %g %g %g %d level%d scale%d ok%d\n",w,h,r,alternate,level,scale,ok);abort();}
        arcCases++;
        for(int i=0;i<1200;i++){
            double f=i/1200.;
            CCGPoint a=CCGAt(p,f),b=CCGAt(p,2*CCGCenter(p)-f);
            assert(fabs(a.x+b.x-w)<1e-6 && fabs(a.y-b.y)<1e-6);
            assert(fabs(hypot(a.nx,a.ny)-1)<1e-6);
            assert(a.x>=p.width*.5 && a.x<=p.w-p.width*.5 && a.y>=p.width*.5 && a.y<=p.h-p.width*.5);
            if(!alternate){
                double err=scale*fabs(distance(p,a.x,a.y)-p.inset);
                largestError=fmax(largestError,err);
                assert(err<.55);
            }else{
                double xx=a.x+a.nx*p.width*.5,yy=a.y+a.ny*p.width*.5;
                double dx=fmax(0,r-fmin(xx,w-xx))/r,dy=fmax(0,r-fmin(yy,h-yy))/r;
                assert(dx*dx*dx*dx+dy*dy*dy*dy<=1.00001);
            }
            probes++;
        }
    }
}
static CCGPoint between(CCGTrack p,double u,int mode){
    double t=(u-floor(u))*p.samples;
    int k=floor(t);
    double a=(double)k/p.samples, b=(double)(k+1)/p.samples;
    double margin=mode==1?CCGStarClearance(p):mode==2?CCGFlowerClearance(p):0;
    CCGPoint x=CCGOrnament(p,a,margin),y=CCGOrnament(p,b,margin);
    x.x+=(y.x-x.x)*(t-k);x.y+=(y.y-x.y)*(t-k);
    return x;
}
static void timing(CCGTrack p){
    assert(fabs((p.inset-p.width*.5)*p.scale-1)<1e-7);
    for(int style=0;style<CCGStyleCount;style++) {
        double period=CCGLap(p,style);
        int mode=(style==CCGTwin||style==CCGMeteors)?1:style==CCGSakura?2:0;
        double radius=mode==2?CCGPetalRadius(p)*1.017+.20:mode==1?CCGStarRay(p,true,false)*1.22:p.dot;
        for(int fps=60;fps<=120;fps+=60){
            double speed=(style==CCGMeteors?2.:1.)/(fps*period);
            CCGPoint a=between(p,-speed,mode);
            for(int i=0;i<=ceil(1/speed);i++){
                double t=i*speed;
                CCGPoint b=between(p,t,mode);
                double step=hypot(b.x-a.x,b.y-a.y)/(p.length*speed);
                largestJump=fmax(largestJump,step);
                if(!(isfinite(step)&&step<1.05&&step>.50)){fprintf(stderr,"step %f dim %g %g r%g level%g style%d fps%d\n",step,p.w,p.h,p.radius,p.width,style,fps);abort();}
                double room=distance(p,b.x,b.y)-radius;
                closest=fmin(closest,room);
                assert(room>=-1e-6);
                clockCases++;
                a=b;
            }
            CCGPoint x=between(p,0,mode),y=between(p,1,mode);
            assert(x.x==y.x && x.y==y.y);
        }
    }
}
int main(void){
    closest=100;
    CCGArc storage={0};CCGTrack p=CCGFit(72,72,18,3,3);
    assert(!CCGReadContour(p,bitmap,128,512,4,&storage));
    memset(bitmap,255,sizeof(bitmap));assert(!CCGReadContour(p,bitmap,128,512,4,&storage));
    assert(!CCGFit(72,72,18,2,NAN).samples);
    for(int q=0;q<2;q++)for(int r=8;r<=38;r+=2){
        corner(80,80,r,q);corner(348,84,r,q);if(r>=12){corner(2*r,184,r,q);corner(176,2*r,r,q);}
    }
    const int dims[][2]={{1,1},{2,1},{2,3},{4,1},{1,3},{3,1},{3,2},{3,3},{2,2},{1,2},{4,2},{4,3}};
    for(int k=0;k<12;k++)for(int r=0;r<=38;r+=2)for(int l=1;l<=5;l++)for(int scale=2;scale<=3;scale++){
        timing(CCGFit(dims[k][0]*91.-14+1./scale,dims[k][1]*91.-14,r,l,scale));
    }
    printf("PASS %lu synthetic alpha contours, %lu corner samples. Largest circular fit error %.4f px.\n",arcCases,probes,largestError);
    printf("PASS %lu samples across 60/120 Hz model clocks. Largest step %.4fx nominal. Minimum core clearance %.4f pt.\n",clockCases,largestJump,closest);
}
