#pragma once
#include "VideoLayout.h"
#include "VideoTransition.h"

// Positions and sizes must be compared in the same coordinate system.
// A view of the right size shifted a single point still fails the test.
static inline bool CCVCoversPanel(double x,double y,double w,double h,double px,double py,double pw,double ph) {
    return CCVValidBounds(w,h) && CCVValidBounds(pw,ph) &&
        isfinite(x) && isfinite(y) && isfinite(px) && isfinite(py) &&
        x<=px && y<=py && x+w>=px+pw && y+h>=py+ph;
}

typedef struct {
    bool visible, excluded, inVolume, inGrid, expanded, matchesWindow, service, wide;
    double width,height;
} CCVTrackInfo;
// Prefer a trusted, visible CC slider to a stale remote view. No arbitrary
// window or music transport can become a candidate based on size alone.
static inline int CCVTrackScore(CCVTrackInfo a) {
    if (!a.visible || a.excluded || !CCVValidBounds(a.width,a.height) ||
        fmin(a.width,a.height)<26 || fmax(a.width,a.height)<56) return 0;
    if (!(a.inVolume || a.inGrid || a.expanded || a.matchesWindow || a.service)) return 0;
    int score=a.expanded?80:a.inVolume?64:a.inGrid?48:a.matchesWindow?32:16;
    return score+(a.wide?8:0)+(int)fmin(7.,fmin(a.width,a.height)/16.);
}

typedef enum {CCVNoTrack,CCVLocalTrack,CCVServiceTrack,CCVTileTrack} CCVRoute;
static inline CCVRoute CCVVolumeRoute(bool enabled,bool blocked,bool local,bool service,bool tile) {
    if (!enabled || blocked) return CCVNoTrack;
    return local?CCVLocalTrack:service?CCVServiceTrack:tile?CCVTileTrack:CCVNoTrack;
}
// A user override can only target an identified compact volume tile.
// Never draw a cover over a whole expanded sheet or unrelated control.
static inline CCVRoute CCVResolveVolume(bool enabled,bool blocked,bool local,bool service,
                                        bool compact,bool preferTile,bool sheet) {
    if (enabled && !blocked && compact && preferTile && !sheet) return CCVTileTrack;
    return CCVVolumeRoute(enabled,blocked,local,service,compact);
}
// Reuse an existing local stream when the same video was selected for
// the wallpaper and a compact remote slider. A remote decoder cannot
// share an AVAssetReader across process boundaries. If the service only
// has the poster, prefer the readable movie on the local tile as well.
static inline bool CCVUseService(bool compact,bool expanded,bool missingHost,
                                 unsigned peer,bool localMovie,bool sharedPanel) {
    if (!peer || !(compact || expanded || missingHost)) return false;
    return !(compact && localMovie && (peer==CCVRemotePoster || sharedPanel));
}
// Only a confirmed return to the presented state ends an incomplete
// alpha ramp. A repeated layout notification must not cancel a live drag.
static inline bool CCVRestorePanel(CCVPhase previous,CCVPhase next) {
    return next==CCVPresented && (previous==CCVOpening || previous==CCVClosing);
}
// Only the leading stream can begin during an opening. A caller may
// prepare metadata for other visible assets, but never starts them here.
static inline bool CCVLeadingMovie(CCVTransition flow,CCVEnvironment env,int slot,
                                   bool panelMovie,unsigned running) {
    return flow.phase==CCVOpening && CCVLimit(env)>0 && !running &&
           (slot==0 || (slot>0 && slot<=3 && !panelMovie));
}
// Distinguish a deliberate cancellation from a fast short flick. Only
// invoked on a native edge pan with upward movement in the overlay.
static inline bool CCVEndDismiss(bool ended,double travel,double velocity,double height) {
    if (!ended || !isfinite(height) || height<1 || !isfinite(travel) || !isfinite(velocity)) return false;
    return velocity<250. && (travel<=-.08*height || (travel<=-8. && velocity < -550.));
}
// Track the most recent progress even if the poster has not arrived yet.
static inline double CCVCoverStart(CCVPhase phase,bool reduced,bool hasProgress,double progress) {
    if (phase==CCVHidden) return 0;
    if (hasProgress && isfinite(progress)) return CCVProgress(progress);
    return phase==CCVClosing || (phase==CCVOpening && !reduced)?0.:1.;
}
// Rebase corrupted time stamps without bursting to catch up after a stall.
static inline double CCVWaitForFrame(double due,double now) {
    if (!isfinite(due) || !isfinite(now) || due<=now) return 0.;
    return fmin(1.,due-now);
}
