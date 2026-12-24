// Healthy, identical source frames. Include ring geometry, zoom, columns
// and moving particles. Excludes IPC, UI paths, display hardware and DSP.
#include "visual.inc"
#include <time.h>
static double threadTime80(void) {
    struct timespec t;
    assert(!clock_gettime(CLOCK_THREAD_CPUTIME_ID,&t));
    return t.tv_sec+1.e-9*t.tv_nsec;
}
static int compare80(const void *a,const void *b) {
    double x=*(const double *)a,y=*(const double *)b;
    return (x>y)-(x<y);
}
static double timed80(unsigned version,unsigned hz,bool expanded,unsigned cap,Result *r) {
    Visual v={.zoom={0,0,1}};
    const Box79 *box=&boxes[expanded?6:0][1][1];
    double start=threadTime80();
    for(unsigned j=0;j<24000;j++) {
        U time=5000+(j*1000)/hz;
        Channel c={.stamp=time,.id=1+(j*971)%(Rows-1)};
        display80(&v,r,version,CCPMDirect,c,time,time,c.id,1./hz,expanded,cap,box,true,j);
    }
    return (threadTime80()-start)*1.e9/24000.;
}
int main(void) {
    prepare80();
    unsigned caps[]={1,20,50};
    for(unsigned k=0;k<3;k++)for(unsigned h=20;h<=30;h+=10)for(unsigned w=0;w<2;w++) {
        double ns[2][7];
        Result r[2]={0};
        for(unsigned repeat=0;repeat<7;repeat++)for(unsigned i=0;i<2;i++){
            unsigned m=(i+repeat)%2;
            ns[m][repeat]=timed80(m,h,w,caps[k],r+m);
        }
        for(unsigned i=0;i<2;i++) {
            qsort(ns[i],7,sizeof(double),compare80);
            assert(!r[i].late && !r[i].wrong && r[i].created && r[i].check);
        }
        assert(!r[1].hidden && !r[1].empty);
        printf("%2u Hz %s cap=%2u v79=%.1f v80=%.1f ns/update %+.1f%% checksum=%016" PRIx64 " %016" PRIx64 "\n",h,w?"expanded":"compact ",caps[k],ns[0][3],ns[1][3],
                100.*(ns[1][3]/ns[0][3]-1.),r[0].check,r[1].check);
    }
    return 0;
}
