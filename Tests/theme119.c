#define _POSIX_C_SOURCE 200809L
#include "../Runtime/ThemeIndex119.h"
#include "../Common/GlowGeometry.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <fcntl.h>

static unsigned char data[8192];
static size_t used;
static void remember(const char *path) {
    struct stat st;
    assert(!lstat(path,&st));
    CCDIYStamp stamp=CCDIYFileStamp(&st);
    const size_t bytes=strlen(path)+1;
    assert(used+sizeof stamp+bytes<=sizeof data);
    memcpy(data+used,&stamp,sizeof stamp);used+=sizeof stamp;
    memcpy(data+used,path,bytes);used+=bytes;
}
static void writeTest(const char *name,const char *contents) {
    FILE *out=fopen(name,"wb");
    assert(out && fwrite(contents,1,strlen(contents),out)==strlen(contents));
    assert(!fclose(out));
}
static void changeTime(const char *name,time_t sec) {
    struct timespec ts[2]={{sec,0},{sec,0}};
    assert(utimensat(AT_FDCWD,name,ts,0)==0);
}
static void indexCases(void) {
    const char *tmp=getenv("TMPDIR");
    if (!tmp || !*tmp) tmp="/tmp";
    char location[4096];
    int length=snprintf(location,sizeof location,"%s/theme119.XXXXXX",tmp);
    assert(length>0 && length<(int)sizeof location);
    int home=open(".",O_RDONLY);
    assert(home>=0 && mkdtemp(location) && !chdir(location));
    assert(!mkdir("diy",0700));
    writeTest("diy/hi@3x.png","abc");
    changeTime("diy/hi@3x.png",1700000000);
    remember(".");remember("diy");remember("diy/hi@3x.png");
    assert(CCThemeIndexFresh119(data,used));
    assert(!CCThemeIndexFresh119(NULL,0));
    assert(!CCThemeIndexFresh119(data,used-1));
    assert(!CCThemeIndexFresh119(data,CCThemeIndexBudget119+1));
    writeTest("diy/hi@3x.png","def");
    changeTime("diy/hi@3x.png",1700000010);
    assert(!CCThemeIndexFresh119(data,used));
    used=0;remember("diy/hi@3x.png");
    writeTest("diy/new","ghi");
    changeTime("diy/new",1700000010);
    assert(!rename("diy/new","diy/hi@3x.png"));
    assert(!CCThemeIndexFresh119(data,used));
    used=0;remember(".");remember("diy");remember("diy/hi@3x.png");
    for(int i=0;i<10;i++) assert(CCThemeIndexFresh119(data,used));
    assert(!mkdir("diy/Test.ca",0700));
    changeTime("diy",1700000020);
    assert(!CCThemeIndexFresh119(data,used));
    used=0;remember("diy/Test.ca");
    writeTest("diy/Test.ca/main.caml","test");
    changeTime("diy/Test.ca",1700000030);
    assert(!CCThemeIndexFresh119(data,used));
    used=0;remember("diy/Test.ca/main.caml");
    assert(!unlink("diy/Test.ca/main.caml"));
    assert(!CCThemeIndexFresh119(data,used));
    assert(!rmdir("diy/Test.ca") && !unlink("diy/hi@3x.png") && !rmdir("diy"));
    assert(!fchdir(home) && !close(home) && !rmdir(location));
}

static unsigned long vertices;
static double error;
// Verify the half-turn used by the two vector painters against the previous
// full evaluation at every tail sample, including continuous-corner tables.
static void compareVertex(CCGTrack p,double first,double second,double width) {
    CCGPoint a=CCGAt(p,first),b=CCGAt(p,second);
    for (int sign=-1;sign<=1;sign+=2) {
        double x=p.w-(a.x+sign*width*a.nx),y=p.h-(a.y+sign*width*a.ny);
        double dx=x-(b.x+sign*width*b.nx),dy=y-(b.y+sign*width*b.ny);
        double distance=hypot(dx,dy)*p.scale;
        assert(distance<1e-7);
        error=fmax(error,distance);vertices++;
    }
}
static void glowCases(CCGTrack p) {
    assert(p.samples>0 && p.samples%2==0);
    CCGArc arc;
    CCGTrack inner=CCGInnerTrack(p,CCGStarClearance(p),&arc);
    for (int style=0;style<7;style++) {
        bool white=style<2,fast=style==3 || style==5;
        double trail=white?CCGTrail(p):CCGWakeLength(p,fast || style==6);
        int steps=CCGTailSteps(p,trail);
        for (int i=0;i<p.samples/2;i++) {
            double a=(double)i/p.samples,b=(double)(i+p.samples/2)/p.samples;
            for (int j=0;j<=steps;j++) {
                double u=(double)j/steps;
                if (white) {
                    double d=u*trail*(style?1.:.89);
                    compareVertex(p,a-d,b-d,CCGTailWidth(p,u,style));
                } else {
                    int layer=style==6?2:style>=4?0:1;
                    double r=CCGWakeHalf(p,u,fast,layer);
                    compareVertex(p,CCGCenter(p)+a-u*trail,CCGCenter(p)+b-u*trail,r);
                    if (!j) compareVertex(inner,CCGCenter(inner)+a,CCGCenter(inner)+b,r*.30);
                }
            }
        }
    }
}
int main(void) {
    indexCases();
    for (int scale=2;scale<=3;scale++) for(int level=1;level<=5;level++) {
        for (int i=0;i<5;i++) {
            double w=(double[]){58,173,161.3333333,328.5,97}[i];
            double h=(double[]){58,79,247.6666667,83,146}[i];
            double radius=(double[]){0,21,31.5,41.5,14}[i];
            CCGTrack p=CCGFit(w,h,radius,level,scale);
            glowCases(p);
            if (p.r<3.8) continue;
            CCGArc measured={0};
            for (int k=0;k<=CCGKnots;k++) {
                measured.length[k]=p.quarter*k/CCGKnots;
                measured.knots[k]=CCGCorner(p,measured.length[k]);
            }
            assert(CCGUseArc(&p,&measured));
            glowCases(p);
        }
    }
    printf("PASS 119 theme index, edit, replacement, nested arrival, deletion and %lu glow vertices (max %.4g px model deviation)\n",vertices,error);
    return 0;
}
