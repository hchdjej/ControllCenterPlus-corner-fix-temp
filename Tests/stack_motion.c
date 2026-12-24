#include "../Common/StackSeam.h"
// Replay a sequence of interrupted pulls and four dismissal/reopen pairs.
// These are deterministic geometry and ownership checks, not UIKit or FPS.
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include "../Common/StackIdentity.h"
#include "../Common/StackMotion.h"

static unsigned long filled,positive,overlap;
static unsigned long frames,edits,interruptions,oldSeams,oldPlateOffsets,guardCases;
static double legacyError,sharedError,worstStagger;
static unsigned long compared,staggeredResiduals;
static uint32_t state;
static uint32_t next(void) {state=state*1664525u+1013904223u;return state>>6;}
static void near(double a,double b) {assert(isfinite(a)&&isfinite(b)&&fabs(a-b)<1e-8);}
static void guards(void) {
    CCPSeamRect a={10,20,100,60},b={10,86,100,60};
    assert(CCPJoinGap(a,b,3).h==6);
    b.y=79; assert(!CCPJoinGap(a,b,2).h);
    b.y=100; assert(!CCPJoinGap(a,b,2).h);
    b.y=85; b.x=23; assert(!CCPJoinGap(a,b,3).h);
    b.x=NAN; assert(!CCPJoinGap(a,b,3).h);
    for (int i=0;i<3;i++) {
        assert(!CCPPlanMotion(182,285,3,i,NAN,95,22).valid);
        assert(!CCPPlanMotion(182,285,3,i,182,142,22).valid);
        assert(!CCPPlanMotion(182,285,3,i,179,95,22).valid);
        assert(!CCPPlanMotion(182,285,INFINITY,i,182,95,22).valid);
        assert(!CCPPlanMotion(182,285,3,i,182,95,NAN).valid);
    }
    assert(!CCPPlanMotion(182,285,3,3,182,95,22).valid);
    assert(!CCPPlanMotion(182,285,3,-1,182,95,22).valid);
    assert(!CCPTracksRow(182,95,182,85));
    assert(!CCPTracksRow(182,95,181,95));
    assert(CCPTracksRow(182,95,181.667,95.5));
    assert(!CCPTracksRow(182,95,182,95.75));
    assert(!CCPMaySharePivot(false,.5,.5,0,0));
    assert(!CCPMaySharePivot(true,.5,.3,0,0));
    assert(!CCPMaySharePivot(true,.3,.5,0,0));
    assert(!CCPMaySharePivot(true,.5,.5,0,2));
    assert(!CCPMaySharePivot(true,.5,.5,1,0));
    for(unsigned mask=0;mask<16;mask++) assert(CCPHasAllPivots(mask)==(mask==7));
}
// Sampled endpoints approximate the repeated closing and opening pattern
// in the 9 s clip. Intermediate progress is synthetic, including reversals.
static double reveal(double t) {
    static const double key[][2]={{0,1},{.49,1},{.77,0},{1.75,0},{2.22,1},{2.95,1},
       {3.24,0},{4.26,0},{4.73,1},{5.18,1},{5.57,0},{6.20,0},{6.77,1},{6.88,1},
       {7.29,0},{8.20,0},{8.68,1},{9.1,1}};
    for(unsigned n=1;n<sizeof(key)/sizeof(*key);n++) if(t<=key[n][0]) {
        double u=(t-key[n-1][0])/(key[n][0]-key[n-1][0]);
        u=u*u*(3.-2.*u);
        return key[n-1][1]+(key[n][1]-key[n-1][1])*u;
    }
    return 1.;
}

static void scenario(unsigned n) {
    const int recording=n%2, fps=recording?30:(n%4?120:60);
    // Use the same 250 geometries for both cadences and exercise both
    // native display scales in each set.
    state=0x192316u+733u*(n/2);
    const double scale=2+(n/4)%2, w=(154*scale+next()%156)/scale;
    const double h=(236*scale+next()%183)/scale;
    const double radius=next()%51, shrink=.12+(next()%160)*.001, lift=26+next()%73;
    CCRect rect[3]; CCPRowMotion p[3]; unsigned ready=0;
    for(int i=0;i<3;i++) {
        rect[i]=CCPStackFrame(w,h,i,scale);
        double height=rect[i].height;
        p[i]=CCPPlanMotion(w,h,scale,i,w,height,radius);
        assert(p[i].valid && CCPTracksRow(w,height,w,height));
        assert(p[i].corners==(i==0?3u:i==1?0u:12u));
        assert(p[i].radius>=0 && p[i].radius<=height*.5);
        double center=height*.5, position=center+p[i].offset;
        near(position-height*p[i].anchor,0); // no change at rest
        if (CCPMaySharePivot(true,.5,.5,0,0)) ready|=1u<<i;
        double shift=(p[i].anchor-.5)*height;
        assert(!CCPSystemRecentered(position-center,shift));
        near(position-shift,center);
        if (fabs(shift)>.01) { // a layout that recenters must not subtract twice
            position=center;
            if (!CCPSystemRecentered(position-center,shift)) position-=shift;
            near(position,center);
        }
    }
    assert(CCPHasAllPivots(ready));
    near(rect[2].y+rect[2].height,h);
    unsigned long original=oldSeams;
    for (int frame=0;frame<=fps*9;frame++) {
        double t=(double)frame/fps;
        double a=reveal(t);
        if(n%5==0 && t>2.24 && t<2.80) {
            double u=(t-2.24)/.56;
            a=1.-(n%3+1)*u*(1-u); // interrupt a partial dismissal
            if(frame==(int)(2.52*fps)) interruptions++;
        }
        double offset=-lift*(1.-a), s=1.-shrink*(1.-a), previous=0,oldBottom=0;
        // The two full-size wrappers may both be scaled. Project all four
        // boundaries through each, then compare to one group transform.
        CCPSeamRect last={0};
        double legacyLast=0,sharedLast=0;
        double outside=1.-.35*(1.-s),inside=s/outside;
        for(int i=0;i<3;i++) {
            double len=rect[i].height;
            double pivot=p[i].anchor*len;
            double top=rect[i].y+offset+pivot+(0.-pivot)*inside*outside;
            double bottom=rect[i].y+offset+pivot+(len-pivot)*inside*outside;
            near(top,h*.5+offset+(rect[i].y-h*.5)*s);
            near(bottom,h*.5+offset+(rect[i].y+len-h*.5)*s);
            if(i) near(previous,top);
            previous=bottom;
            double oldTop=rect[i].y+offset+len*.5*(1.-s);
            if (a>0 && a<1 && i && oldTop-oldBottom>1./scale) oldSeams++;
            oldBottom=oldTop+s*len;
            if (a>0 && a<1 && i==2 && h-oldBottom>1./scale) oldPlateOffsets++;
            // Separate fade and translation timing can still separate rows.
            // Each tint must follow its own button rather than remain static.
            double delta=(i-1)*a*(1.-a)*.23;
            double delay=delta*lift;
            double phaseScale=s+delta*shrink;
            double alpha=fmin(1.,fmax(0.,a+(i-1)*a*(1.-a)*.38));
            double tintStart=rect[i].y+offset+delay+(len*.5+p[i].offset)*(1.-phaseScale);
            double nativeStart=rect[i].y+offset+delay+pivot*(1.-phaseScale);
            double legacyStart=rect[i].y+offset+delay+len*.5*(1.-phaseScale);
            near(tintStart,nativeStart);
            if(a>0 && a<1 && i) {
                CCPSeamRect current={-w*phaseScale*.5,nativeStart,w*phaseScale,len*phaseScale};
                CCPSeamRect gap=CCPJoinGap(last,current,scale);
                if(nativeStart>sharedLast) {
                    positive++;
                    if (gap.h>0) {
                        near(gap.y,sharedLast);near(gap.y+gap.h,nativeStart);
                        assert(gap.w>0 && gap.w<=current.w && gap.w<=last.w);
                        filled++;
                    }
                } else {overlap++;assert(!gap.h);}
                double before=fabs(legacyStart-legacyLast);
                double after=fabs(nativeStart-sharedLast);
                double boundary=rect[i].y-h*.5;
                double step=a*(1.-a)*.23;
                near(after,fabs(step*lift+step*shrink*boundary));
                legacyError+=before*scale; sharedError+=after*scale;
                if(after*scale>1.) staggeredResiduals++;
                worstStagger=fmax(worstStagger,after*scale);
                compared++;
            }
            legacyLast=legacyStart+len*phaseScale;
            last=(CCPSeamRect){-w*phaseScale*.5,nativeStart,w*phaseScale,len*phaseScale};
            sharedLast=nativeStart+len*phaseScale;
            if (a==0.) near(.19*alpha,0.);
            if (a==1.) near(tintStart,rect[i].y);
        }
        frames++;
    }
    assert(oldSeams>original); // require our baseline to expose the regression
    for(int i=0;i<3;i++) {
        unsigned present=7u^(1u<<i);
        assert(!CCPShowSurface(true,true,7,present,false));
        assert(!CCPHasAllPivots(present));
        assert(!CCPShowSurface(true,true,7,7,true));
        assert(!CCPShowSurface(false,true,7,7,false));
        assert(!CCPKeepRow(true,-1));
        assert(CCPKeepRow(true,i) && CCPShowSurface(true,true,7,7,false));
        guardCases++;
        int old=(i+1)%3;
        assert(CCPChoiceSource(i,i,old)==-1);
        assert(CCPChoiceSource(old,i,old)==i);
        edits++;
    }
}
int main(void) {
    guards();
    for(unsigned n=0;n<500;n++) scenario(n);
    assert(interruptions==100 && oldPlateOffsets && edits==1500);
    assert(compared && staggeredResiduals && sharedError<legacyError);
    printf("PASS 500 motion scenarios, 250 regular (60/120 Hz), 250 recording cadence (30 Hz), %lu samples, %lu interrupted pulls, %lu row swaps, %lu guard sets.\n",frames,interruptions,edits,guardCases);
    printf("Model with synchronous scale: baseline %lu seams and %lu bottom offsets over 1 px, shared pivots 0 seams. Native timing not measured.\n",oldSeams,oldPlateOffsets);
    assert(filled>0 && filled==positive);
    printf("PASS interior tint geometry: %lu of %lu positive gaps, %lu nonpositive boundaries untouched. Actual rendering and frame lag unmeasured.\n",filled,positive,overlap);
    printf("Synthetic stagger test: %lu moving boundaries. Mean absolute gap/overlap %.3f to %.3f model pixels. %lu residuals above 1 pixel, max %.3f px. This is a stress input, not a phone measurement.\n",compared,legacyError/compared,sharedError/compared,staggeredResiduals,worstStagger);
    return 0;
}
