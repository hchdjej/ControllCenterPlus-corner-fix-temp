#pragma once
#import "Runtime.h"
#import "VideoTransition.h"
void CCVOverlayEvent(UIViewController *owner,CCVPhase phase,BOOL animated);
void CCVConfigure(NSDictionary *settings);
void CCVNoteModules(NSArray *ids,NSDictionary *instances);
void CCVContentLayout(UIView *content);
void CCVSliderLayout(UIView *slider,BOOL bright,BOOL singleTrack);
void CCVGridLayout(UIView *collection);
void CCVExpansion(id owner,BOOL opening);
UIPanGestureRecognizer *CCPSystemDismissPan116(UIViewController *owner,BOOL header);
void CCVSystemBegin116(UIViewController *owner,BOOL interactive);
void CCVSystemExit116(UIViewController *owner,double progress,BOOL interactive);
void CCVSystemReturn116(UIViewController *owner);
void CCVProgressChanged(UIViewController *owner,CGFloat progress);
void CCVButtonLayout(UIView *button);
void CCVContentTransition(UIView *content,BOOL expanded,BOOL completed);
void CCVFocusLayout(UIView *view,BOOL controller);
void CCVSliderRemoved(UIView *slider);
void CCVVolumeValueChanged(UIView *slider);
void CCVArtworkLayout(UIView *view);
void CCVRecognitionSheet(UIView *content);
void CCVRecognitionRefresh(void);
void CCVOverlayLayout(UIViewController *owner);
void CCVArtworkState(UIView *view);
void CCVConnectionChanged(void);
BOOL CCVHoldVolumeArtwork(UIView *track);
BOOL CCVFrontReadout(UIView *slider,BOOL bright);
BOOL CCVSliderMovie(UIView *slider,BOOL brightness);

// The passive zoom canvas owns these copies until it lands or is cancelled.
BOOL CCVBeginConnection118(UIView *panel);
CALayer *CCVConnectionCopy118(UIView *panel,UIView *host,int kind);
void CCVEndConnection118(UIView *panel);
void CCVConnectionLanded118(UIView *host);
