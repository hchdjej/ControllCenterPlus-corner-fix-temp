// Host geometry checks. The mock records coordinates, not rasterization.
#include <assert.h>
#include <math.h>
#include <stdlib.h>
#include <stdio.h>
#define M_PI 3.14159265358979323846
typedef int BOOL;
typedef int CGMutablePathRef;
typedef int CGPathRef;
enum { kCGLineCapRound,kCGLineJoinRound };
static double width;
static unsigned points;
static int check(double x,double y) {
    assert(isfinite(x)&&isfinite(y)&&x>=-0.01&&x<=width+.01&&y>=-.01&&y<=32.01);
    points++;
    return 1;
}
static int CGRectMake(double x,double y,double w,double h){
    assert(w>=0&&h>=0);
    return check(x,y)&&check(x+w,y+h);
}
#define CGPathAddEllipseInRect(p,t,r) ((void)(p),(void)(r))
#define CGPathAddRoundedRect(p,t,r,a,b) ((void)(p),(void)(r),(void)(a),(void)(b))
#define CGPathAddRect CGPathAddEllipseInRect
#define CGPathCreateMutable() 1
#define CGPathMoveToPoint(p,t,x,y) check(x,y)
#define CGPathAddLineToPoint CGPathMoveToPoint
#define CGPathCreateCopyByStrokingPath(p,t,w,c,j,m) (p)
#define CGPathAddPath(p,t,i) ((void)(i))
#define CGPathRelease(p) ((void)(p))
#include "../Common/PulseDrawing105.h"
int main(void) {
    double input[96]={0},bars[96]={0},limits[96]={0};
    for(unsigned n=1;n<=96;n++) {
        width=n*6;
        CCPulse105 state={0};
        for(int tick=0;tick<120;tick++) {
            for(unsigned i=0;i<n;i++){
                input[i]=tick%24==0?1:0;
                bars[i]=2+30*input[i];
                limits[i]=tick%3==0?32:tick%3==1?12:2;
            }
            CCBeat105(&state,input,n,1./60);
            assert(state.kick>=0&&state.kick<=1);
            for(int k=1;k<=5;k++) {
                unsigned prev=points;
                CCPath105(1,k,&state,bars,limits,n,width,tick%2);
                assert(points>prev);
            }
        }
        assert(state.serial==5);
    }
    printf("PASS 105: 57600 paths, %u coordinate checks, 96 widths, paced and full\n",points);
}
