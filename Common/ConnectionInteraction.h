#pragma once
#include "ConnectionPlayback.h"

// When compact wrappers are restored, iOS can report a grid with the right
// spacing and a stale horizontal offset shared by every button. Preserve the
// controller identities and actual spacing. Never commit a partial grid.
static inline bool CCPFitExpandedGrid(CCPExpandedLayout *layout) {
    if (!layout || !CCPLayoutComplete(*layout)) return false;
    const CCRect p=layout->panel;
    const int cols=p.width>p.height?3:2,rows=CCPCount/cols;
    double left=INFINITY,right=-INFINITY,top=INFINITY,bottom=-INFINITY;
    double side=layout->slot[0].width;
    for (int i=0;i<CCPCount;i++) {
        CCRect r=layout->slot[i];
        if (fabs(r.width-side)>.12*side) return false;
        double x=r.x+.5*r.width,y=r.y+.5*r.height;
        left=fmin(left,x); right=fmax(right,x);
        top=fmin(top,y); bottom=fmax(bottom,y);
    }
    double dx=(right-left)/(cols-1),dy=(bottom-top)/(rows-1);
    double shift=p.x+.5*p.width-.5*(left+right);
    if (fabs(shift)>.2*p.width || dx<.68*p.width/cols || dx>1.10*p.width/cols ||
        dy<.62*p.height/rows || dy>1.06*p.height/rows ||
        top<p.y+.08*p.height || bottom>p.y+.82*p.height) return false;
    // Work on a copy so an early exit can never leave a half-corrected row.
    CCPExpandedLayout fitted=*layout;
    unsigned seen=0;
    for (int i=0;i<CCPCount;i++) {
        CCRect *r=&fitted.slot[i];
        double x=r->x+.5*r->width-left,y=r->y+.5*r->height-top;
        int col=(int)(x/dx+.5),row=(int)(y/dy+.5);
        if (col>=cols || row>=rows || col<0 || row<0 ||
            fabs(x-col*dx)>side*.09 || fabs(y-row*dy)>side*.09) return false;
        unsigned cell=1u<<(row*cols+col);
        if (seen&cell) return false;
        seen|=cell;
        if (fabs(shift)>.5) r->x+=shift;
        if (r->x<p.x || r->x+r->width>p.x+p.width) return false;
    }
    *layout=fitted;
    return true;
}

// Touch-up can precede the native expansion callback. A completed tap must
// not supply the next menu's origin. The age limit applies only after lift.
static inline bool CCPFreshPress(double began,double ended,double now) {
    return began>0 && now>=began && now-began<1.6 &&
        (ended==0 || (ended>=began && now>=ended && now<=ended+.100));
}

// A display observer must not pin a closing overlay if a callback was
// skipped under load. A stale callback must not close a newer transition.
typedef enum { CCPNoChange, CCPWaitForLayout, CCPReleaseGate } CCPReturnAction;
static inline CCPReturnAction CCPReturnStep(bool current,bool attached,bool opening,
        bool returning,bool ready,bool scheduled,unsigned retries) {
    if (!current || opening) return CCPNoChange;
    if (!attached) return CCPReleaseGate;
    if (returning || scheduled) return CCPNoChange;
    return ready || !retries ? CCPReleaseGate : CCPWaitForLayout;
}

// Use native controls as soon as iOS has settled and the displayed panel
// has reached the endpoint. A finger arriving before then keeps the normal
// system gesture routing. A later interaction never waits for the observer.
static inline bool CCPHandOffOnTouch(bool expanding,bool nativeExpanded,bool moving,
                                     bool onScreen,bool sameWindow) {
    return expanding && nativeExpanded && !moving && onScreen && sameWindow;
}

// Match the 60 Hz source curve at its knots. Keep half-steps on faster
// screens when not recording. CA still interpolates at the display rate.
static inline int CCPTrackSteps(bool opening,int maximum,bool recording) {
    return CCPIntervals(opening)*((maximum>60 && !recording)?2:1);
}

// Warm at most one small theme face per idle callback. Leave extra time
// for the recorder. Deadline decisions are independent of display cadence.
// Stop entirely on input or lost visibility, skip callbacks with a short
// budget. No long-lived timer and no work in tracking run-loop mode.
typedef enum { CCPStopIdle, CCPSkipIdle, CCPCopyIdle } CCPIdleAction;
static inline CCPIdleAction CCPIdleStep(int job,double elapsed,double remaining,
                                        bool visible,bool recording,bool touching) {
    if (!visible || touching || job<0 || job>=2*CCPCount ||
        !(elapsed>=0 && elapsed<.90)) return CCPStopIdle;
    return elapsed>=.08 && remaining>=(recording?.007:.005) ? CCPCopyIdle : CCPSkipIdle;
}
