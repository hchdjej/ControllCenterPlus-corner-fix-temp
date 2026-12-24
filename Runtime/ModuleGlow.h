#pragma once
#import "Runtime.h"
void CCPGlowObserveWindows(BOOL active);
void CCPGlowCapture(BOOL captured);
void CCPGlowVisibility(UIView *window,BOOL hidden);
BOOL CCPGlowWatching(void);
void CCPGlowOpening(UIViewController *owner,BOOL animated,CGFloat early);
void CCPGlowWillClose111(UIViewController *owner);
void CCPGlowClosing(UIViewController *owner);
void CCPGlowEdge(UIViewController *owner,double cap,BOOL restore);
void CCPGlowEdgeMotion122(UIViewController *owner,double travel,double height);
void CCPGlowRecoverEdge(UIViewController *owner);
void CCPGlowLanding(void);
void CCPGlowGridVisibility(UIViewController *owner,CGFloat value);
void CCPGlowProgress(UIViewController *owner,CGFloat value);
void CCPGlowPresent(UIViewController *owner);
void CCPGlowDismiss(void);
void CCPGlowSheet(id owner,BOOL opening);
void CCPGlowZoom(UIView *host,BOOL opening);
void CCPGlowLayout(void);
void CCPGlowPreferences(void);
// Additional overlay driver. All calls below are on the main thread.
void CCPGlowLegacyPull111(UIViewController *owner,BOOL down);
void CCPGlowSetEntry(UIViewController *owner,double value);
void CCPGlowFirstLayout(UIViewController *owner);
void CCPGlowSetCeiling(UIViewController *owner,double value,BOOL settled);
BOOL CCPGlowBlocked122(UIViewController *owner);
BOOL CCPGlowTracksClose122(UIViewController *owner);
BOOL CCPGlowTracksOpen121(UIViewController *owner);
BOOL CCPOverlayBusy116(UIViewController *owner);
void CCPGlowInstallDriver(const char *name);
void CCPGlowPrepareDriver(UIViewController *owner);
void CCPGlowDriverAppeared(UIViewController *owner,BOOL cancelledClose);
void CCPGlowForgetDriver(UIViewController *owner);
void CCPGlowDropCaches(void);
void CCPGlowThermal(BOOL hot);
