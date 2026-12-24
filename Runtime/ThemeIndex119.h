#pragma once
#include "../Common/ThemeReload.h"
#include <string.h>

// The optional fast index lives in memory only. Track directories to catch
// arrivals/renames and every supported file to catch in-place edits too.
// Keep the full walk as the fallback for incomplete or especially large trees.
enum { CCThemeIndexBudget119 = 1024 * 1024 };
static inline bool CCThemeIndexFresh119(const void *data,size_t size) {
    if (!data || !size || size>CCThemeIndexBudget119) return false;
    const unsigned char *p=data;
    while (size) {
        CCDIYStamp previous;
        if (size<=sizeof previous) return false;
        memcpy(&previous,p,sizeof previous);
        p+=sizeof previous;size-=sizeof previous;
        const unsigned char *end=memchr(p,0,size);
        struct stat st;
        if (!end || end==p || lstat((const char *)p,&st)) return false;
        CCDIYStamp current=CCDIYFileStamp(&st);
        if (memcmp(&previous,&current,sizeof current)) return false;
        size-=(size_t)(end-p)+1;
        p=end+1;
    }
    return true;
}
