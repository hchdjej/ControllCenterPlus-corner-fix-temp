#pragma once
#include "ModuleGIFPolicy.h"

// Short-lived payload retained on a real panel dismissal. Never reserve
// space out of the live budget or count the same UUID twice.
enum { CCGIFRecentCount119=4, CCGIFRecentMS119=900 };
static inline bool CCGIFCanPark119(size_t used,size_t count,size_t bytes,bool spacious) {
    size_t max=(spacious?8u:4u)<<20;
    return bytes && count<CCGIFRecentCount119 && used<max && bytes<=max-used;
}
static inline bool CCGIFReuse119(size_t bytes,size_t fittedShare,size_t share,bool pressure) {
    // Fitted atlases are valid only for the same budget. A larger grant
    // must re-open the original, a smaller grant must be fitted anew.
    return !pressure && bytes && bytes<=share && (!fittedShare || fittedShare==share);
}
static inline bool CCGIFKnownHosts119(CCGIFMask wanted,CCGIFMask attached,bool samePanel) {
    return wanted && samePanel && (attached&wanted)==wanted;
}
