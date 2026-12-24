#pragma once
#include "StackPlacement.h"

// Names in a preference are data, never file paths. Matching a new system
// control always requires an exact identifier returned by iOS itself.
static inline bool CCPAppleID(const char *s) {
    if (!s || strncmp(s,"com.apple.",10) || !s[10]) return false;
    size_t i=10;
    for (;s[i];i++) {
        char c=s[i];
        if (i>=255 || (c=='.' && s[i-1]=='.')) return false;
        if (!(c=='.' || c=='-' || c=='_' || (c>='A' && c<='Z') ||
              (c>='a' && c<='z') || (c>='0' && c<='9'))) return false;
    }
    return s[i-1]!='.';
}
static inline int CCPKnownControl(const char *key,const char *file) {
    int index=CCPStackMatch(CCMatchModule(key));
    if (index<0 && file) index=CCPStackMatch(CCMatchModule(file));
    return index;
}
static inline int CCPFindRow(const char *const wanted[3],const char *key,const char *file) {
    if (!CCPAppleID(key)) return -1;
    bool legacy=false;
    for (int i=0;i<3;i++) if (wanted[i]) {
        if (!strcmp(wanted[i],key)) return i;
        if (strncmp(wanted[i],"com.apple.",10)) legacy=true;
    }
    if (!legacy) return -1;
    int index=CCPKnownControl(key,file);
    if (index>=0) for (int i=0;i<3;i++)
        if (wanted[i] && !strcmp(wanted[i],CCPStackItems[index].bundle)) return i;
    return -1;
}
// Return the source slot for each resulting choice. -1 denotes the new item.
static inline int CCPChoiceSource(int slot,int target,int previous) {
    if (slot<0 || slot>=3 || target<0 || target>=3 || previous < -1 || previous>=3) return slot;
    return slot==target?-1:slot==previous?target:slot;
}
