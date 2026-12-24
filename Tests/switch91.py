"""Exercise the production standby pair with deterministic delayed reads.
Replace only ObjC object/message syntax and the async queue with C doubles."""
from pathlib import Path
import subprocess as sp,tempfile
source=Path('Runtime/ModuleGIFRuntime.m').read_text()
s=source[source.index('static int spareSlot='):source.index('// A stock side has no completion')]
a=s.index('        spareReads[j]=[CCPModuleFrames prefetch:')
b=s.index('            if (serial!=spareGeneration)',a)
c=s.index('        }];',b)
s=s[:a]+'        spareReads[j]=enqueue(j,other,serial);\n'+s[c+len('        }];'):]+'\nstatic void deliver(int j,NSUInteger serial,CCPModuleFrames *asset){\n'+s[b:c]+'}\n'
s=s.replace('__weak ','').replace('[spareReads[j] cancel];','cancelRead(spareReads[j]);').replace('[spareReads[1-j] cancel];','cancelRead(spareReads[1-j]);').replace('spareHost.window','(spareHost && spareHost->window)').replace('[a isEqual:b]','(a && b && *a==*b)')
for j,field in enumerate(('Asset','Scale','X','Y')):
    s=s.replace('CCGIFVariant(i,mode,@"'+field+'")','(i*0+mode*4+'+str(j)+')')
pre=r'''
#include "ModuleGIFPlayback.h"
#include <assert.h>
#include <stdio.h>
typedef struct {double scale,x,y;} CCPBadgeLayout;
typedef int NSString,CCPModuleFrames;
typedef unsigned long NSUInteger;
typedef struct {int window;} UIView;
typedef struct {int index;NSString *key;NSUInteger serial;int cancelled;} CCPModuleRead;
typedef struct {NSString *token;double value;} NSDictionary;
typedef bool BOOL;
#define YES true
#define NO false
#define nil NULL
static CCGIFMask activeSlots,onVariants,offVariants,badgeOn,badgeOff,badgeWanted,ready,badgeReady;
static BOOL shown=true,configured=true,obscured,enabled;
static CCGIFProfile profile=CCGIFNormal;
static struct {unsigned waiting;} selections[64];
static CCPModuleFrames *frames[64],*badgeFrames[64];
static NSString *tokens[64],*badgeTokens[64];

static double scales[64],offsetX[64],offsetY[64];
static CCPBadgeLayout badgeLayout[64];
static NSDictionary options[24];
static CCPModuleRead queue[16];
static int n;
#define CCFlag(p,k) enabled
#define CCActive() options
#define CCNumber(obj,d,l,h) CCGIFBound((obj).value,d,l,h)
#define CCGIFToken(obj) ((obj).token)
static BOOL observing(int i){return !!((onVariants|offVariants|badgeOn|badgeOff)&CCGIFBit(i));}
static void cancelRead(CCPModuleRead *r){if (r) r->cancelled=1;}
static CCPModuleRead *enqueue(int j,NSString *key,NSUInteger serial){
    assert(n<16);
    queue[n]=(CCPModuleRead){j,key,serial,0};
    return &queue[n++];
}
'''
main=r'''
int main(void) {
    int checks=0;
    UIView host={1};
    int keys[]={1,2,3,4,5,6};
    for (int i=8;i<51;i++) if(CCGIFStateful(i) && CCGIFHasRight(i)){
        CCGIFMask bit=CCGIFBit(i);
        for(int pattern=0;pattern<256;pattern++){
            dropPair();n=0;
            enabled=pattern&1;badgeWanted=pattern&2?bit:0;
            onVariants=enabled && (pattern&4)?bit:0;
            offVariants=enabled && (pattern&8)?bit:0;
            badgeOn=badgeWanted && (pattern&16)?bit:0;
            badgeOff=badgeWanted && (pattern&32)?bit:0;
            if(!observing(i))continue;
            for(int k=0;k<6;k++){
                options[k*4].token=(k==0 && !(pattern&64)) || (k==3 && !(pattern&128))?NULL:&keys[k];
                options[k*4+1].value=110+k;
                options[k*4+2].value=-25+k;
                options[k*4+3].value=17-k;
            }
            activeSlots=0;
            frames[i]=tokens[i]=pairKey(options,i,0,pairMode(i,0,0));
            badgeFrames[i]=badgeTokens[i]=pairKey(options,i,1,pairMode(i,1,0));
            ready=tokens[i]?bit:0;badgeReady=badgeTokens[i]?bit:0;
            updatePair(&host,i,true,false);
            int loads=n;
            assert(n<=2);
            for(int j=n-1;j>=0;j--)deliver(queue[j].index,queue[j].serial,queue[j].key);
            for(int j=1;j<=100;j++){
                activeSlots=(j&1)?bit:0;
                updatePair(&host,i,true,true);
                int l=pairMode(i,0,j&1),r=pairMode(i,1,j&1);
                assert(n==loads && spareSlot==i);
                assert(tokens[i]==pairKey(options,i,0,l) && frames[i]==tokens[i]);
                assert(badgeTokens[i]==pairKey(options,i,1,r) && badgeFrames[i]==badgeTokens[i]);
                assert(!!(ready&bit)==!!frames[i] && !!(badgeReady&bit)==!!badgeFrames[i]);
                if(frames[i])assert(scales[i]==110+l && offsetX[i]==-25+l && offsetY[i]==17-l);
                if(badgeFrames[i])assert(badgeLayout[i].scale==110+r && badgeLayout[i].x==-25+r && badgeLayout[i].y==17-r);
                checks++;
            }
            updatePair(&host,i,false,false);
            assert(spareSlot<0 && !spares[0] && !spares[1]);
        }
    }
    // Both sides requested. A partial, late or failed read cannot publish
    // half a standby pair, or populate the next owner after closing.
    int i=10; CCGIFMask bit=CCGIFBit(i);
    onVariants=offVariants=badgeOn=badgeOff=badgeWanted=bit;
    enabled=1;activeSlots=0;
    frames[i]=tokens[i]=&keys[2];badgeFrames[i]=badgeTokens[i]=&keys[5];
    n=0;updatePair(&host,i,true,false);assert(n==2);
    deliver(0,queue[0].serial,queue[0].key);
    activeSlots=bit;updatePair(&host,i,true,true);
    assert(!spares[0] && queue[1].cancelled && frames[i]==&keys[2] && badgeFrames[i]==&keys[5]);
    activeSlots=0;updatePair(&host,i,true,false);assert(n==4);
    deliver(1,queue[1].serial,queue[1].key);assert(!spares[1]);
    deliver(0,queue[2].serial,NULL);
    deliver(1,queue[3].serial,queue[3].key);
    assert(!applyPair(i,true,options));
    pairPressure=true;updatePair(&host,i,true,false);
    assert(spareSlot<0 && !spares[1]);
    pairPressure=false;updatePair(&host,i,true,false);assert(n==6);
    shown=false;dropPair();deliver(0,queue[4].serial,queue[4].key);
    assert(!spares[0] && !spares[1] && !spareReads[0] && !spareReads[1]);
    // Multiple visible controls must not keep competing for I/O.
    shown=1;lastWideSlot=-1;
    int other=13;
    CCGIFMask all=bit|CCGIFBit(other);
    activeSlots=0;ready=badgeReady=all;onVariants=offVariants=badgeOn=badgeOff=badgeWanted=all;
    frames[other]=tokens[other]=&keys[2];badgeFrames[other]=badgeTokens[other]=&keys[5];
    n=0;UIView second={1};
    updatePair(&second,other,true,false);assert(spareSlot==other && n==2);
    updatePair(&host,i,true,false);assert(spareSlot==i && n==4 && queue[0].cancelled && queue[1].cancelled);
    deliver(1,queue[1].serial,queue[1].key);
    assert(!spares[1]);
    for(int j=0;j<10000;j++) {
        updatePair(&second,other,true,false);updatePair(&host,i,true,false);
    }
    assert(n==4);
    activeSlots=CCGIFBit(other);
    updatePair(&second,other,true,true);
    assert(spareSlot<0 && queue[2].cancelled && queue[3].cancelled);
    frames[other]=tokens[other]=&keys[1];badgeFrames[other]=badgeTokens[other]=&keys[4];
    updatePair(&second,other,true,false);
    assert(spareSlot==other && n==6);
    for(int j=0;j<10000;j++)updatePair(&host,i,true,false);
    assert(n==6 && spareSlot==other);
    dropPair();
    // Same asset in opposite states, different scale. No reload.
    options[2*4].token=&keys[1];options[5*4].token=&keys[4];
    updatePair(&second,other,true,false);
    activeSlots=0;updatePair(&second,other,true,true);
    assert(scales[other]==112 && badgeLayout[other].scale==115 && n==6);
    assert(frames[other]==&keys[1] && badgeFrames[other]==&keys[4]);
    dropPair();
    puts("PASS one reserve per panel, two hosts, no reloading across 30000 stable callbacks, same token with different transforms.");
    printf("PASS %d immediate independent state changes without repeat reads, missing states, partial pair, pressure, stale completions, resize and close.\n",checks);
}
'''
with tempfile.TemporaryDirectory() as d:
    exe=Path(d)/'switch'
    sp.run(['cc','-ICommon','-std=c11','-fsanitize=address,undefined','-fno-sanitize-recover=all','-no-pie','-O2','-Wall','-Wextra','-Werror','-x','c','-','-lm','-o',exe],input=pre+s+main,text=True,check=True)
    sp.run([exe],check=True)
