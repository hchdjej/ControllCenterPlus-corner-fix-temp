#pragma once
#import "Runtime.h"
#import "ConnectionTile.h"

BOOL CCPUseSplit(NSDictionary *options);
void CCPInstallSplit(void);
void CCPPrepareSplit(NSDictionary *before,NSDictionary *after);
BOOL CCPConnectivityReturning(UIViewController *owner);
BOOL CCPConnectivityCompact(UIViewController *owner);
void CCPRestoreConnectionButtons(UIViewController *owner);
void CCPConnectivitySheet(id container,BOOL opening);
void CCPSplitBeforeLayout(UIViewController *owner);
void CCPSplitMaterialLayout(UIView *v);
void CCPSplitNoteFocus(UIView *view);
CGFloat CCPSplitSystemRadius(UIView *view);
void CCPSplitControlChanged(UIView *button,BOOL stateChanged);
void CCPSplitRefresh(void);
void CCPSplitSetPresented(BOOL presented);
void CCPSplitCommitTransition(UIView *host,BOOL expanded);
BOOL CCPSplitTransition(UIView *host,BOOL expanded,BOOL completion);

NSArray<CCPConnectionTile *> *CCPSplitGlowTiles(UIView *module);
