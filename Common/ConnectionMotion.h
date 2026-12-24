#pragma once
#include "ConnectionGrid.h"

// The endpoints are measured in the same window. Never infer a slot from
// its row number: the compact order and the expanded order can differ.
typedef struct {
    CCRect panel, icon;
    double siblings, label;
} CCPFlightFrame;
static inline double CCPUnit(double x) { return x<=0?0:x>=1?1:x; }
static inline double CCPFade(double p,double start,double end) {
    double x=CCPUnit((p-start)/(end-start));
    return x*x*(3-2*x);
}
static inline bool CCPFlightRectOK(CCRect r) {
    return r.width>0 && r.height>0 && isfinite(r.x+r.y+r.width+r.height);
}
// The compact and expanded materials both transmit about 47% of the
// wallpaper in IMG_2210. Keep one tint throughout, even during reversal.
static inline double CCPTransitionTint(bool reduceTransparency) {
    return reduceTransparency ? 1. : .53;
}
// Inherit the system's group compression at lift-off, independently of
// the pressed tile animation. All resting positions stay in window space.
static inline bool CCPValidLift(CCRect base,CCRect live) {
    if (!CCPFlightRectOK(base) || !CCPFlightRectOK(live)) return false;
    double sx=live.width/base.width,sy=live.height/base.height;
    return sx>=.86 && sx<=1.03 && fabs(sx-sy)<.012 &&
        fabs(live.x-base.x)<36 && fabs(live.y-base.y)<36;
}
// UIKit may have reset its model and presentation frames by the time
// the expand callback runs. Only keep a recent, centered press sample.
typedef struct { double scale,tx,ty,when; } CCPLiftSample;
static inline CCPLiftSample CCPChooseLift(CCPLiftSample saved,CCRect base,CCRect shown,
                                           CCRect window,double now) {
    const CCPLiftSample identity={1,0,0,0};
    if (!CCPFlightRectOK(window) || !CCPFlightRectOK(base) || !isfinite(now)) return identity;
    if (CCPValidLift(base,shown)) {
        double s=shown.width/base.width,x=base.x+base.width*.5,y=base.y+base.height*.5;
        double dx=shown.x+shown.width*.5-x,dy=shown.y+shown.height*.5-y;
        if (s>=.90 && s<.998 && fabs(dx)<3 && fabs(dy)<3)
            return (CCPLiftSample){s,dx+(1-s)*(x-window.x-window.width*.5),
                                     dy+(1-s)*(y-window.y-window.height*.5),now};
    }
    if (saved.when>0 && now>=saved.when && now-saved.when<.085) return saved;
    return identity;
}
// The controller and the label can disagree while UIKit is recycling
// its compact views. Use the latter for geometry, and only as a fallback
// for missing status text. A stale label may also be too narrow.
typedef struct { bool useLabel,center; CCRect frame; } CCPCaptionFit;
static inline CCPCaptionFit CCPFitCaption(CCRect frame,CCRect slot,bool subtitle,
                                          bool hasStatus,bool matches) {
    bool keep=subtitle && hasStatus;
    bool center=keep && !matches;
    if (center) {
        frame.width=fmax(frame.width,fmin(136,slot.width*2.2));
        frame.x=slot.x+(slot.width-frame.width)*.5;
    }
    return (CCPCaptionFit){!keep,center,frame};
}
static inline int CCPPressedCell(const CCRect cells[CCPCount],double x,double y) {
    for(int i=0;i<CCPCount;i++) {
        CCRect r=cells[i];
        if (CCPFlightRectOK(r) && x>=r.x && x<r.x+r.width && y>=r.y && y<r.y+r.height) return i;
    }
    return -1;
}
static inline CCRect CCPInterpolateRect(CCRect a,CCRect b,double p) {
    return (CCRect){a.x+(b.x-a.x)*p,a.y+(b.y-a.y)*p,
                    a.width+(b.width-a.width)*p,a.height+(b.height-a.height)*p};
}
// Travel projected along the button's path. Median of three cycles from
// IMG_2209, resampled at 60 Hz as in the approved preview. The small
// overshoot applies to the whole sheet after arrival, never to one glyph.
static const double CCPZoomIn[]={
    0,.0276260,.1302569,.2715992,.4296361,.5840975,.6935264,.7697641,
    .8439655,.8994926,.9367988,.9644478,.9833829,.9947309,1,
    1.0069212,1.0069212,1.0069212,1.0069212,1.0069212,1.0069212,
    1.0058175,1.0058175,1.0041533,1.0033112,1.0022096,1
};
static const double CCPZoomOut[]={
    1,.9629374,.8335830,.6799522,.5320835,.3863043,.2956740,.2143130,
    .1530142,.1088006,.0741115,.0534014,.0387528,.0257181,.0188142,
    .0136431,.0089904,.0055367,.0037289,.0022052,.0005496,0
};
static inline int CCPIntervals(bool opening) {
    return (int)((opening?sizeof(CCPZoomIn):sizeof(CCPZoomOut))/sizeof(double))-1;
}
static inline double CCPFlightDuration(double from,bool opening) {
    return CCPIntervals(opening)/60. * fabs((opening?1.:0.)-CCPUnit(from));
}
static inline double CCPSample(const double *values,int last,double t) {
    if (!(t>0)) return values[0];
    if (t>=1) return values[last];
    double idx=t*last;
    int k=(int)idx;
    return values[k]+(values[k+1]-values[k])*(idx-k);
}
static inline double CCPFlightProgress(double from,bool opening,double elapsed,double duration) {
    if (!(duration>0) || elapsed>=duration) return opening?1:0;
    double v=CCPSample(opening?CCPZoomIn:CCPZoomOut,CCPIntervals(opening),elapsed/duration);
    return opening ? from+(1-from)*CCPUnit(v) : from*v;
}
static inline double CCPSiblingOpacity(double p,bool opening) {
    static const double in[]={0,.01475,.09383,.21182,.34456,.47309,.57143,
        .72578,.87208,.95074,.9704,.98516,.99507,1};
    static const double out[]={1,.98471,.85655,.56158,.42808,.30527,.23153,
        .16727,.11323,.07882,.05411,.03446,.02463,.0148,.00985,.00656,.00493,.00247,0};
    const double *points=opening?CCPZoomIn:CCPZoomOut,*a=opening?in:out;
    int last=(int)((opening?sizeof(in):sizeof(out))/sizeof(double))-1;
    for (int i=1;i<=last;i++) {
        if (opening?p>points[i]:p<points[i]) continue;
        double t=CCPUnit((p-points[i-1])/(points[i]-points[i-1]));
        return 1-(a[i-1]+(a[i]-a[i-1])*t);
    }
    return 1-a[last];
}
typedef struct { CCRect panel,slot[CCPCount]; } CCPExpandedLayout;
// A conversion through scaled UIKit ancestors can vary by a fraction
// of a pixel across consecutive layout callbacks. Compare to the installed
// layout, so a sequence of genuinely moving measurements is still noticed.
static inline bool CCPLayoutChanged(const CCPExpandedLayout *a,const CCPExpandedLayout *b) {
    for(int i=-1;i<CCPCount;i++) {
        CCRect p=i<0?a->panel:a->slot[i],q=i<0?b->panel:b->slot[i];
        if (fabs(p.x-q.x)>.20 || fabs(p.y-q.y)>.20 ||
            fabs(p.width-q.width)>.20 || fabs(p.height-q.height)>.20) return true;
    }
    return false;
}
static inline bool CCPLayoutComplete(CCPExpandedLayout layout) {
    CCRect p=layout.panel;
    if (!CCPFlightRectOK(p)) return false;
    double xmin=INFINITY,xmax=-INFINITY,ymin=INFINITY,ymax=-INFINITY;
    for (int i=0;i<CCPCount;i++) {
        CCRect r=layout.slot[i];
        if (!CCPFlightRectOK(r) || r.width<12 || r.width>140 ||
            fabs(r.width-r.height)>r.width*.12 || r.x<p.x || r.y<p.y ||
            r.x+r.width>p.x+p.width || r.y+r.height>p.y+p.height) return false;
        double x=r.x+r.width*.5,y=r.y+r.height*.5;
        xmin=fmin(x,xmin);xmax=fmax(x,xmax);ymin=fmin(y,ymin);ymax=fmax(y,ymax);
        for (int j=0;j<i;j++) {
            CCRect b=layout.slot[j];
            if (hypot(x-b.x-b.width*.5,y-b.y-b.height*.5)<.48*(r.width+b.width)) return false;
        }
    }
    // Reject stacked wrappers, compact layouts and stale off-screen rows.
    return xmax-xmin>p.width*.25 && ymax-ymin>p.height*.23;
}
// Initial visual estimate only. Live six-button measurements replace it.
// This never places a control or handles a system touch.
static inline CCPExpandedLayout CCPInitialLayout(CCRect window) {
    bool portrait=window.height>=window.width;
    double w=fmin(window.width*.83,portrait?390:540);
    double h=fmin(window.height*.90,w*(portrait?948./734.:.60));
    double d=fmin(62,fmin(w/(portrait?4.:6.),h/(portrait?6.:4.)));
    CCRect panel={window.x+(window.width-w)*.5,window.y+(window.height-h)*.5,w,h};
    CCPExpandedLayout l={.panel=panel};
    int columns=portrait?2:3;
    const int order[]={CCPPlane,CCPData,CCPWifi,CCPBluetooth,CCPDrop,CCPHotspot};
    for(int i=0;i<CCPCount;i++){
        double x=portrait?(192.+350*(i%columns))/734.:(.5+i%columns)/columns;
        double y=portrait?(162.+272*(i/columns))/948.:.19+.47*(i/columns);
        l.slot[order[i]]=(CCRect){panel.x+x*w-d*.5,panel.y+y*h-d*.5,d,d};
    }
    return l;
}
static inline double CCPHoldAmount(double seconds) {
    double t=seconds/.472;
    if (t<.30) return .0309*CCPUnit(t/.30);
    if (t<.60) return .0309+.0441*CCPUnit((t-.30)/.30);
    return .075*(1-CCPUnit((t-.78)/.22));
}
static inline double CCPRemainingPress(double start,bool opening,double t) {
    return opening?start:start*(1-CCPFade(t,0,.72));
}
static inline CCRect CCPPressScale(CCRect r,CCRect tile,double k) {
    return (CCRect){r.x+k*(tile.x+tile.width*.5-r.x),r.y+k*(tile.y+tile.height*.5-r.y),
                    r.width*(1-k),r.height*(1-k)};
}
static inline CCPFlightFrame CCPFlightAt(CCRect tile,CCRect glyph,CCRect expanded,
                                         CCRect target,double progress,bool opening,double press) {
    double p=CCPUnit(progress),s=sin(p*3.141592653589793);
    double k=press*(1-CCPFade(p,0,.36));
    glyph=CCPPressScale(glyph,tile,k);
    tile=CCPPressScale(tile,tile,k);
    CCRect icon=CCPInterpolateRect(glyph,target,p);
    CCRect panel=CCPInterpolateRect(tile,expanded,p+.085*s*s);
    // Preserve the accelerated edge wherever there is room. Reverting
    // all four edges when a glyph just touches one made small cells jump.
    double right=fmax(panel.x+panel.width,icon.x+icon.width);
    double bottom=fmax(panel.y+panel.height,icon.y+icon.height);
    panel.x=fmin(panel.x,icon.x);
    panel.y=fmin(panel.y,icon.y);
    panel.width=right-panel.x;
    panel.height=bottom-panel.y;
    return (CCPFlightFrame){panel,icon,CCPSiblingOpacity(p,opening),1-CCPFade(p,0,.33)};
}
typedef struct { double icon,title; } CCPReveal;
static inline CCPReveal CCPRevealAt(CCPFlightFrame f,CCRect slot,double p,bool selected) {
    double x=slot.x+slot.width*.5,y=slot.y+slot.height*.5,r=slot.width*.5;
    double dx=fabs(f.icon.x+f.icon.width*.5-x),dy=f.icon.y+f.icon.height*.5-y;
    double L=x-f.panel.x,R=f.panel.x+f.panel.width-x,T=y-f.panel.y,B=f.panel.y+f.panel.height-y;
    double inside=fmin(fmin(L,R),fmin(T,B));
    double gap=hypot(fmax(0,dx-2.04*r),fmax(0,fabs(dy-1.66*r)-.47*r));
    double face=selected?0:CCPFade(p,.15,.69)*CCPFade(hypot(dx,dy),2.065*r,2.90*r)
        *CCPFade(inside,1.05*r,1.516*r);
    double fit=fmin(fmin(L,R)-1.89*r,fmin(T+1.18*r,B-2.37*r));
    double title=CCPFade(p,.48,.92)*CCPFade(gap,.92*r,1.16*r)*CCPFade(fit,-.097*r,.32*r);
    return (CCPReveal){face,title};
}

// Find the last obstruction along each path once. The clearance gates
// alone can go from zero to one in a single refresh on a fast moving edge.
// Use the same envelope on the return trip, including a cancelled gesture.
typedef struct { CCPReveal start[CCPCount]; } CCPRevealPlan;
static inline CCPRevealPlan CCPPlanReveals(CCRect tile,CCRect glyph,CCPExpandedLayout l,int k) {
    CCPRevealPlan plan={0};
    CCPReveal prior[CCPCount]={0};
    for(int n=0;n<80;n++) {
        double q=n/80.;
        CCPFlightFrame f=CCPFlightAt(tile,glyph,l.panel,l.slot[k],q,true,0);
        for(int i=0;i<CCPCount;i++) {
            CCPReveal a=CCPRevealAt(f,l.slot[i],q,k==i);
            // A diagonal pass can graze a caption without ever hiding it
            // completely. Wait until clearance is increasing in that case.
            if (!a.icon || a.icon<prior[i].icon-.0001) plan.start[i].icon=q;
            if (!a.title || a.title<prior[i].title-.0001) plan.start[i].title=q;
            prior[i]=a;
        }
    }
    return plan;
}
static inline double CCPRevealEnvelope(double start,double p) {
    // Progress decelerates near the destination. Use the square root of
    // remaining distance so even the last row has several samples to fade.
    double s=sqrt(1-start);
    return CCPUnit((s-sqrt(1-CCPUnit(p)))/fmin(.39,s));
}
static inline CCPReveal CCPPlannedReveal(CCPFlightFrame f,CCRect slot,double p,
                                         bool selected,CCPReveal start) {
    CCPReveal a=CCPRevealAt(f,slot,p,selected);
    return (CCPReveal){fmin(a.icon,CCPRevealEnvelope(start.icon,p)),
                       fmin(a.title,CCPRevealEnvelope(start.title,p))};
}

// Sample the same clock for every layer. Two samples per 60 Hz reference
// interval preserve the measured knots and support intermediate refreshes.
enum { CCPMaxSteps=2*(sizeof(CCPZoomIn)/sizeof(double)-1) };
_Static_assert(sizeof(CCPZoomIn)>=sizeof(CCPZoomOut),"increase motion buffer for longer collapse");
typedef struct {
    double p,press,lift,settle,carry;
    CCPFlightFrame flight;
    CCPReveal face[CCPCount];
} CCPMotionSample;
typedef struct {
    double from,press,lift,opacity;
    bool opening,reversed;
} CCPMotionStart;
static inline CCPMotionSample CCPMotionAt(CCPMotionStart start,CCRect tile,CCRect glyph,
        CCPExpandedLayout l,int k,const CCPRevealPlan *plan,double fraction) {
    double t=CCPUnit(fraction);
    bool opening=start.opening;
    double duration=CCPFlightDuration(start.from,opening);
    double p=CCPFlightProgress(start.from,opening,t*duration,duration);
    double press=CCPRemainingPress(start.press,opening,t);
    CCPMotionSample a={.p=p,.press=press,.lift=start.lift*(1-CCPFade(t,0,.40)),
        .settle=opening && p>=1 ? fmax(0,CCPSample(CCPZoomIn,CCPIntervals(true),t)-1):0,
        .carry=1-CCPFade(t,0,.25),
        .flight=CCPFlightAt(tile,glyph,l.panel,l.slot[k],p,opening,press)};
    if (start.reversed)
        a.flight.siblings=start.opacity+(a.flight.siblings-start.opacity)*CCPFade(t,0,.20);
    for(int i=0;i<CCPCount;i++)
        a.face[i]=CCPPlannedReveal(a.flight,l.slot[i],p,i==k,plan->start[i]);
    return a;
}
