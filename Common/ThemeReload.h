#pragma once
#include <stdint.h>
#include <stdbool.h>
#include <sys/stat.h>
// Compare identity and sub-second timestamps so same-size edits and atomic
// replacement are noticed without decoding every PNG during a pull.
typedef struct {
    uint64_t dev,ino,size,mtime,mnano,ctime,cnano;
} CCDIYStamp;
static inline CCDIYStamp CCDIYFileStamp(const struct stat *s) {
#ifdef __APPLE__
    struct timespec mt=s->st_mtimespec,ct=s->st_ctimespec;
#else
    struct timespec mt=s->st_mtim,ct=s->st_ctim;
#endif
    return (CCDIYStamp){s->st_dev,s->st_ino,s->st_size,mt.tv_sec,mt.tv_nsec,ct.tv_sec,ct.tv_nsec};
}
typedef enum { CCDIYIgnore, CCDIYBaseline, CCDIYCheckAgain, CCDIYApply } CCDIYAction;
static inline CCDIYAction CCDIYResolve(bool valid,bool current,bool sameLibrary,
                                      bool changed,bool stable) {
    if (!valid || !current) return CCDIYIgnore;
    if (!sameLibrary || !changed) return CCDIYBaseline;
    return stable?CCDIYApply:CCDIYCheckAgain;
}
static inline bool CCDIYReloadImage(bool active,bool mapped,bool newAsset,
                                    bool newPass,bool external) {
    return mapped && (newAsset || (active && newPass && external));
}
