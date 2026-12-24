#pragma once
#import "Runtime.h"
void CCPDrawSelection(UIView *view, BOOL grouped);
void CCPReleaseAllSelections(void);
void CCPReleaseSelection(UIView *view);
void CCPRemovePlate(void);
void CCPDetachRow(UIView *view,int row);
void CCPCheckRowCenter(UIView *view,int row);
void CCPFinishRowMotion(void);
BOOL CCPRowReady(UIView *view,int row);
BOOL CCPPlaceRows(UIView *__strong *tiles,UIView *__strong *contents,CGRect area,CGFloat scale,CGFloat radius);
void CCPInstallStackSurface(void);
void CCPStartSeams(void);
void CCPStopSeams(void);
CGSize CCPGlowUnit(UIView *grid);
UIView *CCPAnimationHost(UIView *tile);
UIView *CCPGlowRow(UIView *tile,CGSize *size,CGFloat *top,CGFloat *radius);
