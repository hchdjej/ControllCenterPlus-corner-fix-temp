#include "../Common/GlowGeometry.h"
#include "../Common/SplitGeometry.h"
#include "../Common/StackModel.h"
#include <assert.h>
#include <stdio.h>

static unsigned tracks, samples, splits, parts, cuts;
static double maxChordLoss;
static double inside(CCGTrack p,double radius, double x,double y) {
    double dx=fabs(x-p.w/2)-(p.w/2-radius),dy=fabs(y-p.h/2)-(p.h/2-radius);
    return radius-hypot(fmax(0,dx),fmax(0,dy))-fmin(fmax(dx,dy),0);
}
static void test(double w,double h,double r,int level,int group,int scale) {
    CCGTrack p=CCGFit(w,h,r,level,scale);
    assert(p.samples && p.length>0 && p.period>=2.1 && p.period<=5.34);
    assert(CCGTrail(p)<1./6.);
    double rad=fmin(r,fmin(w,h)/2);
    CCGPoint start=CCGAt(p,0),end=CCGAt(p,1);
    assert(start.x==end.x && start.y==end.y);
    double previousWidth=999;
    for (int i=0;i<=CCGSteps;i++) {
        double f=(double)i/CCGSteps,glow=CCGTailWidth(p,f,true),core=CCGTailWidth(p,f,false);
        assert(core>=0 && glow>=core && glow<=previousWidth && glow<p.inset);
        previousWidth=glow;
    }
    for(int k=0;k<p.samples;k++) {
        double t=(double)k/p.samples;
        CCGPoint a=CCGAt(p,t),b=CCGAt(p,t+1./p.samples);
        double ds=p.length/p.samples;
        double dist=hypot(a.x-b.x,a.y-b.y);
        assert(dist<=ds+1.e-7 && dist>ds*.93);
        maxChordLoss=fmax(maxChordLoss,1.-dist/ds);
        for(int j=0;j<3;j++){
            CCGPoint q=CCGAt(p,t-j/6.),next=CCGAt(p,t-(j+1)/6.);
            assert(fabs(hypot(q.nx,q.ny)-1)<1.e-7);
            assert(inside(p,rad,q.x,q.y)>=p.dot-1.e-7);
            assert(hypot(q.x-next.x,q.y-next.y)>2*p.dot);
            double wt=CCGTailWidth(p,(k%23)/22.,true);
            assert(inside(p,rad,q.x+wt*q.nx,q.y+wt*q.ny)>-1.e-6);
            assert(inside(p,rad,q.x-wt*q.nx,q.y-wt*q.ny)>-1.e-6);
            if (group) {
                int n=0;
                for(int row=0;row<3;row++){
                    CCRect slice=CCPStackFrame(w,h,row,scale);
                    n+=q.y>=slice.y && q.y<slice.y+slice.height;
                }
                assert(n==1);
                cuts++;
            }
            samples++;
        }
    }
    tracks++;
}
static void split(char *order,int depth) {
    if(depth<6){
        for(int i=depth;i<6;i++) {
            char old=order[i];order[i]=order[depth];order[depth]=old;
            split(order,depth+1);
            order[depth]=order[i];order[i]=old;
        }
        return;
    }
    for(unsigned config=0;config<729;config++){
        unsigned mask=0;
        for(int i=0,n=(int)config;i<6;i++,n/=3)mask|=CCPSizeBits(i,n%3-1);
        CCPGrid g=CCPArrange(order,mask);
        double h=CCPPreviewHeight(356,g.rows);
        CCPCompactLayout l=CCPResolveLayout(g,356,h,(CCPReference){0},2+config%2);
        for(int k=0;k<6;k++){
            CCRect b=l.boxes[k];CCGTrack p=CCGMake(b.width,b.height,config%39,1+config%5);
            assert((p.samples!=0)==(g.cell[k].w!=0));
            if(!p.samples)continue;
            CCGPoint q=CCGAt(p,k/6.);
            assert(q.x+b.x>=0 && q.x+b.x<=356 && q.y+b.y>=0 && q.y+b.y<=h);
            parts++;
        }
        splits++;
    }
}
int main(void){
    assert(CCGLevel(NAN)==2 && CCGLevel(-10)==1 && CCGLevel(90)==5);
    assert(!CCGMake(0,89,19,2).samples && !CCGMake(88,NAN,19,2).samples);
    assert(!CCGMake(88,80,INFINITY,2).samples && !CCGMake(4096,80,19,2).samples);
    const int dims[][2]={{1,1},{2,1},{2,3},{4,1},{1,3},{3,1},{3,2},{3,3},{1,2},{2,2},{4,2},{4,3}};
    for(int k=0;k<12;k++) {
        for(int d=0;d<4;d++){
            double u=(double[]){58.5,72,77,88+1./3}[d],gap=12+d;
            int scale=2+(d%2);
            double w=round((dims[k][0]*(u+gap)-gap)*scale)/scale;
            double h=round((dims[k][1]*(u+gap)-gap)*scale)/scale;
            for(int r=0;r<=38;r++)for(int n=1;n<=5;n++)test(w,h,r,n,k==2,scale);
        }
    }
    char order[]=CCP_DEFAULT_ORDER;split(order,0);
    printf("PASS glow: %u tracks, %u head positions, %u stack slice checks, worst chord loss %.3f%%\n",tracks,samples,cuts,maxChordLoss*100);
    printf("PASS split: %u layouts, %u visible controls, hidden slots excluded\n",splits,parts);
}
