#pragma once
#import "Runtime.h"
#import "ModuleGIF.h"
void CCPGIFStart(void);
UIView *CCPGIFTransitionIcon(int slot,BOOL active,BOOL expanded);
unsigned CCPRefreshGIFConnections(void);
void CCPRefreshGIFSliders(unsigned mask);
BOOL CCPGIFRadioMasked(UIView *view);
void CCPGIFClearUnder(UIView *ancestor);
void CCPGIFRoundChanged(UIView *view);
void CCPGIFPreferences(void);
void CCPGIFObserve(int slot,BOOL active);
void CCPGIFPanel(UIView *root,BOOL open);
BOOL CCPGIFReady(int slot);
void CCPGIFRound(UIView *view);
BOOL CCPGIFRadioOwner(UIControl *button,int slot);
BOOL CCPGIFHasRadios(void);
void CCPGIFNoteModules(NSArray *ids,NSDictionary *instances);
void CCPGIFButton(UIView *content);
void CCPGIFButtonLayout(UIView *button);
void CCPGIFPackageChanged(UIView *package);
void CCPGIFSplit(UIView *tile,UIView *symbol,int slot,CGRect disc);
void CCPGIFSlider(UIView *host,int slot,CGRect glyph,BOOL show,BOOL fallback);
void CCPGIFClear(UIView *view);
