#pragma once
#include <stdbool.h>
#include <stdint.h>
#include <stddef.h>
#include <math.h>

// Same bridge identity and timestamp constraints as FlexMusic R6.
typedef struct {
    bool hasTrackID, hasLyrics, localIDKnown, sameID, sameNonemptyTitle, sameNonemptyArtist;
} CCPMBridgeMatch;
static inline bool CCPMBridgeAccepts(CCPMBridgeMatch m,double stamp,double now) {
    if (!m.hasTrackID || !m.hasLyrics || !isfinite(stamp)) return false;
    if (stamp>0 && !(now-stamp>=-2 && now-stamp<=30)) return false;
    return m.localIDKnown?m.sameID:m.sameNonemptyTitle && m.sameNonemptyArtist;
}
// Lift dark cover tints on the dark player. Mixing the same fraction of
// white into each channel maintains hue and leaves light covers untouched.
static inline double CCPMTextLift(double r,double g,double b) {
    double y=.2126*r+.7152*g+.0722*b;
    return y<.68 ? (.68-y)/(1-y) : 0.;
}
static inline double CCPMMarqueeTravel(double measured,double width,double scale) {
    if (!(measured>width && width>0) || !isfinite(measured) || !isfinite(width)) return 0;
    return fmax(0.,fmin(4096./fmax(1.,scale),ceil(measured)+4)-width);
}
typedef struct { bool lyric,swap; } CCPMInfoState;
static inline CCPMInfoState CCPMInfoDisplay(bool enabled,bool show,bool swap,bool words,bool detail) {
    bool lyric=enabled && show && words;
    return (CCPMInfoState){lyric,enabled && swap && (lyric || detail)};
}
enum { CCPMMaxLyricUnits=131072, CCPMMaxMarks=8192 };
static inline bool CCPMDigit(char c) {return c>='0' && c<='9';}
// Recognize an LRC timestamp at the current byte, without scanning past the line.
static inline unsigned CCPMReadMark(const char *b,size_t n,uint32_t *milliseconds) {
    if (!b || !milliseconds || n<5 || b[0]!='[') return 0;
    unsigned i=1,minute=0,sec=0,ms=0;
    while(i<n && i<=4 && CCPMDigit(b[i])) minute=minute*10+(b[i++]-'0');
    if(i==1 || i>=n || b[i++]!=':' || i>=n || !CCPMDigit(b[i])) return 0;
    sec=b[i++]-'0';
    if(i<n && CCPMDigit(b[i])) sec=sec*10+b[i++]-'0';
    if(sec>59) return 0;
    if(i<n && (b[i]=='.'||b[i]==':')) {
        ++i;
        if(i>=n || !CCPMDigit(b[i])) return 0;
        for(unsigned k=100;k && i<n && CCPMDigit(b[i]);k/=10) ms+=k*(b[i++]-'0');
    }
    if(i>=n || b[i]!=']') return 0;
    *milliseconds=(minute*60+sec)*1000+ms;
    return i+1;
}
static inline size_t CCPMLyricIndex(const uint32_t *times,size_t count,double seconds,double offsetMS) {
    if(!isfinite(seconds) || !isfinite(offsetMS) || !times) return SIZE_MAX;
    double point=seconds*1000.+offsetMS+1.e-6;
    size_t lo=0,hi=count;
    while(lo<hi) {
        size_t mid=lo+(hi-lo)/2;
        if(times[mid]<=point) lo=mid+1;
        else hi=mid;
    }
    return lo?lo-1:SIZE_MAX;
}
