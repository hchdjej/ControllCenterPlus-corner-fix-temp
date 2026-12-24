"""Exercise the live selection loop with delayed I/O. Only the model objects,
file queue, retry timer and view refresh are replaced by deterministic doubles.
Run from the project root. Tests/check92.sh includes all three entry points.
"""
from pathlib import Path
import os,subprocess as sp,tempfile
src=Path('Runtime/ModuleGIFRuntime.m').read_text()
def between(a,b):
    start=src.index(a)
    return src[start:src.index(b,start)]
def production():
    job=between('typedef struct {\n    NSUInteger serial;','// Hold at most one visible')
    loop=between('static int pairMode(', 'static BOOL applyPair(')
    loop+=between('static void cancelSelection(', 'static void publish(void) {')
    loop=loop.replace('[job->read[j] cancel];','if(job->read[j])cancelled++;')
    loop=loop.replace('[a isEqual:b]','(a && b && *a==*b)')
    for i,key in enumerate(['Asset','Scale','X','Y']):
        loop=loop.replace('CCGIFVariant(i,mode,@"'+key+'")',f'24*i+4*mode+{i}')
    delay=between('    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,90*NSEC_PER_MSEC),dispatch_get_main_queue(),^{\n        if (currentSelection','\n}')
    assert 'if (currentSelection(i,j,serial)) startSelectionRead(i,j,serial);' in delay
    loop=loop.replace(delay,'    enqueue(i,j,serial,true);')
    load=between('    job->read[j]=[CCPModuleFrames load:', '\n}')
    assert 'finishSelection(i,j,serial,asset);' in load
    loop=loop.replace(load,'    job->read[j]=job->key[j]; enqueue(i,j,serial,false);')
    return pre+job+mock+loop+helpers
pre=r"""
#include "ModuleGIFTargets.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>
#define nil NULL
#define YES true
#define NO false
typedef bool BOOL;
typedef unsigned long NSUInteger;
typedef int NSString,CCPModuleFrames,CCPModuleRead;
typedef struct { double scale,x,y; } CCPBadgeLayout;
typedef struct { NSString *key; double value; } NSDictionary;
static NSDictionary options[24*64];
static int identifiers[64][6];
static bool shown,remote,configured=true;
static CCGIFMask ready,activeSlots,onVariants,offVariants,attachedButtons=UINT64_MAX,enabled;
static CCGIFMask badgeWanted,badgeAttached,badgeReady,badgeOn,badgeOff,refreshed;
static NSString *tokens[64],*badgeTokens[64];
static CCPModuleFrames *frames[64],*badgeFrames[64];
static double scales[64],offsetX[64],offsetY[64];
static CCPBadgeLayout badgeLayout[64];
#define CCActive() options
#define CCGIFGate(i) CCGIFBit(i)
#define CCFlag(p,k) ((enabled&(k))!=0)
#define CCGIFToken(v) ((v).key)
#define CCNumber(v,d,l,h) CCGIFBound((v).value,d,l,h)
"""
mock=r"""
typedef struct {int slot,side;NSUInteger serial;int *asset;bool timer;} Event;
static Event queue[8192];
static int n;
static unsigned published,stale,failed,retried,accepted,cancelled;
static void enqueue(int i,int j,NSUInteger serial,bool retry){
    assert(n<8192 && selections[i].key[j]);
    queue[n++]=(Event){i,j,serial,selections[i].key[j],retry};
}
static unsigned cleanups;
static void clearSelectionHosts(void){cleanups++;}
static void requestRefresh(CCGIFMask bit){refreshed|=bit;}
static void renderSelection(int i,bool removed){
    assert(!selections[i].waiting);
    if(removed) assert(!frames[i] || !badgeFrames[i]);
    published++;requestRefresh(CCGIFBit(i));
}
"""
helpers=r"""
static void init92(void){
    for(int i=0;i<64;i++)for(int m=0;m<6;m++){
        identifiers[i][m]=6*i+m+1;
        NSDictionary *p=options+24*i+4*m;
        p[0].key=&identifiers[i][m];p[1].value=100+m;p[2].value=-2*m;p[3].value=2*m;
    }
}
static void complete(int idx,bool fail){
    assert(idx>=0 && idx<n);
    Event e=queue[idx]; queue[idx]=queue[--n];
    int i=e.slot,j=e.side;
    CCPGIFJob *job=&selections[i];
    int *old=frames[i],*right=badgeFrames[i];
    CCGIFMask before=ready,bb=badgeReady;
    unsigned seen=published;
    bool valid=e.serial==job->serial && (job->waiting&(1u<<j)) && shown && job->on==!!(activeSlots&CCGIFBit(i));
    bool more=(job->waiting&~(1u<<j)) || (fail && !(job->retried&(1u<<j)));
    if(e.timer){
        if(currentSelection(i,j,e.serial)){retried++;startSelectionRead(i,j,e.serial);}
    } else finishSelection(i,j,e.serial,fail?nil:e.asset);
    if(!valid)stale++;
    else if(!e.timer){if(fail)failed++;else accepted++;}
    if(!valid || e.timer || more){
        assert(published==seen && frames[i]==old && badgeFrames[i]==right && ready==before && badgeReady==bb);
    }else{
        assert(published==seen+1);
        assert((j?badgeFrames[i]:frames[i])==(fail?nil:e.asset));
    }
}
static void drain(void){while(n)complete(n-1,false);}
static void clean92(void){
    unsigned before=cleanups;shown=false;configureBoth();drain();assert(cleanups==before+1);
    assert(!ready && !badgeReady);
    for(int i=0;i<64;i++){
        CCPGIFJob *q=&selections[i];
        assert(!q->waiting && !tokens[i] && !badgeTokens[i] && !frames[i] && !badgeFrames[i]);
        for(int j=0;j<2;j++) assert(!q->key[j] && !q->image[j] && !q->read[j]);
    }
}
static uint64_t seed92=1792;
static uint64_t rnd92(void){seed92^=seed92<<13;seed92^=seed92>>7;seed92^=seed92<<17;return seed92;}
static void validate92(void){
    for(int i=0;i<64;i++){
        CCPGIFJob *q=&selections[i];
        CCGIFMask bit=CCGIFBit(i);
        bool on=!!(activeSlots&bit);
        bool left=shown && (enabled&bit) && (!remote || i==6) && (i<8 || (attachedButtons&bit));
        bool right=shown && !remote && (badgeWanted&badgeAttached&bit);
        int lm=CCGIFStateful(i)?(on?(onVariants&bit?1:0):(offVariants&bit?2:0)):0;
        int rm=3+(CCGIFStateful(i)?(on?(badgeOn&bit?1:0):(badgeOff&bit?2:0)):0);
        int *l=left?options[24*i+4*lm].key:nil,*r=right?options[24*i+4*rm].key:nil;
        assert((q->waiting?q->key[0]:tokens[i])==l);
        assert((q->waiting?q->key[1]:badgeTokens[i])==r);
        assert(!!frames[i]==!!(ready&bit) && !!badgeFrames[i]==!!(badgeReady&bit));
        if(frames[i])assert(tokens[i]==frames[i] && scales[i]>=25 && scales[i]<=400 &&
                           fabs(offsetX[i])<=64 && fabs(offsetY[i])<=64);
        if(badgeFrames[i])assert(badgeFrames[i]==badgeTokens[i] && fabs(badgeLayout[i].x)<=64);
        if(q->waiting)continue;
        if(!l)assert(!frames[i]);
        if(!r)assert(!badgeFrames[i]);
    }
}
"""
def run(main):
    with tempfile.TemporaryDirectory() as tmp:
        exe=Path(tmp)/'pairs'
        sp.run(['cc','-std=c11','-Wall','-Wextra','-Werror','-O2','-no-pie','-fsanitize=address,undefined','-fno-sanitize-recover=all','-ICommon','-xc','-','-lm','-o',exe],text=True,input=production()+main,env=dict(os.environ,PATH=os.defpath+':'+os.environ['PATH']),check=True)
        sp.run([exe],check=True)
if __name__=='__main__':
    run(Path('Tests/pairs92.h').read_text())
