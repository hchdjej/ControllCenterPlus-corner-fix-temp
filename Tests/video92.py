"""Exercise the production cache-retirement paths with delayed, simulated
UIKit events. Substitute storage and the main queue, keep C policies intact.
Run from the release source root with python3 Tests/video92.py.
"""
from pathlib import Path
import os
import subprocess
import tempfile

source=Path("Runtime/VideoBackdrop.m").read_text()
def section(first,last):
    i=source.index(first)
    return source[i:source.index(last,i)]

retire=section("static void retireClip(", "static void trimSources(")
retire=retire.replace("NSString *key","int key").replace("CCVClip *old","Clip *old")
retire=retire.replace("old.", "old->").replace("[clips removeObjectForKey:key];","clips[key]=NULL;")
trim=section("static void trimSources(","// Keep a fast close")
idle=section("static void trimAfterIdle(","static void prepare(")
begin=idle.index("    dispatch_after(")
start=idle.index("        if (ticket!=",begin)
end=idle.index("    });",start)
callback="static void fire(unsigned long ticket,uint64_t generation){\n"+idle[start:end]+"}\n"
idle=idle[:begin].replace("!clips.count","!clipCount()") + "    posted=true;postTicket=ticket;postGeneration=generation;\n}\n"
callback=callback.replace("(__bridge CGImageRef)clips[choice[i]].thumbnail","(clips[choice[i]]?clips[choice[i]]->thumbnail:nil)")
warning=section("static void trimVideoMemory(void)", "@implementation CCVEvents")
pressure=section("        if (trimPending || memoryPressure) {","    } @finally {")
reveal=section("            // An offscreen source evicted","            if (!clip.loaded || !clip.thumbnail)")
reveal=reveal.replace("[key isEqual:choice[0]]","key==choice[0]")
assert "if (clip.retired) return;" in source
assert "CCVDeliveryRate(env,i,zoomed,plan.total)" in source
assert "mayStart(startup,now,admitted)" in source

mock=r"""
#include "VideoResources.h"
#include <stdio.h>
#include <assert.h>
#include <string.h>
#define YES true
#define NO false
#define nil NULL
typedef bool BOOL;
typedef unsigned long NSUInteger;
typedef struct { size_t row,height; } Image;
typedef Image *CGImageRef;
#define CGImageGetBytesPerRow(a) ((a)->row)
#define CGImageGetHeight(a) ((a)->height)
typedef struct { bool retired; Image *thumbnail,*poster; void *asset; } Clip;
static bool remoteVolume,configured=true,trimPending,memoryPressure,posted;
static NSUInteger idleTicket,postTicket;
static uint64_t postGeneration;
static unsigned schedules,discarded,remoteClears;
static CCVMask sourceBit[CCVCount],reloaded;
static int choice[CCVCount];
static CCVTransition flow;
static Image large={3840,960};
static Clip storage[CCVCount+1],*clips[CCVCount+1];
static unsigned clipCount(void){
    unsigned n=0;
    for(int i=1;i<=CCVCount;i++) n+=!!clips[i];
    return n;
}
static void prepare(int key,bool big){
    assert(key>0 && key<=CCVCount && !clips[key] && big==(key==choice[0]));
    reloaded|=CCVBit(key-1);
    clips[key]=&storage[key];
    storage[key]=(Clip){false,&large,&large,&large};
}
static void discardClips(void){discarded++;memset(clips,0,sizeof clips);}
static void schedule(void){schedules++;}
static void publishVolume(unsigned v){assert(!v);remoteClears++;}
static void populate(int shared) {
    memset(clips,0,sizeof clips);
    for(int i=0;i<CCVCount;i++){
        int id=shared?i%shared:i;
        choice[i]=id+1;sourceBit[i]=CCVBit(id);
        if(!clips[id+1])prepare(id+1,!id);
    }
    reloaded=0;
}
"""
body=mock+retire+trim+idle+callback+warning+"static void reconcile(CCVMask exposed){\n"+pressure+"}\n"
body+="static void reveal(CCVMask exposed){for(int i=0;i<CCVCount;i++)if(exposed&CCVBit(i)){int key=choice[i];Clip *clip=clips[key];\n"+reveal+"}}\n"
body+=r"""
int main(void) {
    flow.phase=CCVPresented;
    unsigned scenarios=0;
    for(int sharing=0;sharing<=7;sharing++){
        for(unsigned v=0;v<=0x7fff;v++){
            populate(sharing);
            memoryPressure=false;
            reconcile(v);
            assert(clipCount()==(unsigned)(sharing?sharing:CCVCount));
            unsigned before=schedules;
            trimVideoMemory();
            assert(trimPending && schedules==before+1 && !discarded);
            reconcile(v);
            assert(!trimPending);
            CCVMask expected=0;
            for(int i=0;i<CCVCount;i++) if(i==0 || i==3 || (v&CCVBit(i)))
                expected|=CCVBit(choice[i]-1);
            for(int i=0;i<CCVCount;i++){
                int id=choice[i];
                bool keep=!!(expected&CCVBit(id-1));
                assert(!!clips[id]==keep);
                Clip t=storage[id];
                assert(keep!=t.retired && !!t.thumbnail==keep && !!t.asset==keep && !!t.poster==keep);
            }
            reveal(v);assert(!reloaded);
            reveal(UINT64_MAX);
            assert(clipCount()==(unsigned)(sharing?sharing:CCVCount));
            assert(!(reloaded&expected));
            memoryPressure=true;reconcile(v);
            for(int i=0;i<CCVCount;i++)assert(!!clips[choice[i]]==!!(expected&sourceBit[i]));
            scenarios++;
        }
    }
    bool released=false;
    for(int shared=0;shared<15;shared++) {
        memoryPressure=false;populate(shared);flow.phase=CCVHidden;posted=false;
        unsigned initial=clipCount();trimAfterIdle();
        if(initial<=4){assert(!posted);continue;}
        assert(posted);
        CCVMoveTo(&flow,CCVOpening);CCVMoveTo(&flow,CCVHidden);
        fire(postTicket,postGeneration);assert(clipCount()==initial);
        trimAfterIdle();unsigned long old=postTicket;trimAfterIdle();
        fire(old,postGeneration);assert(clipCount()==initial);
        fire(postTicket,postGeneration);
        assert(clipCount()==(initial>6?6:initial));
        if(initial==CCVCount)released=clipCount()==6;
        for(int i=0;i<4;i++)assert(clips[choice[i]]);
    }
    assert(released);
    // Oversize entries must not prevent later smaller sources from fitting.
    // Missing jobs and unbounded row costs must not wrap the allowance.
    populate(0);
    size_t cost[CCVCount]={0};
    cost[4]=SIZE_MAX;cost[5]=20;cost[6]=31;cost[7]=30;
    assert(CCVIdleSources(sourceBit,cost,50)==(15u|CCVBit(5)|CCVBit(7)));
    // If warning and settings-disable race, do not begin a new trim cycle.
    configured=false;trimVideoMemory();assert(!discarded && !trimPending);
    configured=true;
    populate(0);trimVideoMemory();assert(discarded==1 && !clipCount() && !remoteClears);
    populate(0);remoteVolume=true;trimVideoMemory();
    assert(discarded==2 && remoteClears==1 && !clipCount());
    CCVEnvironment env={.presented=true};
    CCVRequest r={.ready=0x7fff,.movie=0x7fff,.compact=0x7ff0,.settled=true};
    uint64_t times[2]={0};
    for(int i=0;i<CCVCount;i++){
        r.sources[i]=CCVBit(i);
        assert(CCVPreloadSlot(i,false) && CCVPreloadSlot(i,true)==(i==0 || i==3));
    }
    CCVPlan plan=CCVAllocate(env,&r);
    assert(plan.total==15 && plan.live==0x7fff);
    for(int p=0;p<2;p++){
        CCVTransition live={.phase=CCVPresented};
        for(unsigned i=0;i<plan.total;i++){
            uint64_t now=live.nextStartNS;
            CCVEnvironment e=CCVStartBudget(env,p,i);
            assert(CCVAdmitPlayer(&live,e,now,i,plan.total)==CCVStart);
            assert(live.nextStartNS-now==(p && i>=3?33333334u:16666667u));
            if (i<4)assert(now==(uint64_t)i*16666667u);
            times[p]=now;
        }
    }
    assert(times[1]>times[0]);
    env.hot=true;assert(!CCVAllocate(env,&r).total);
    env.hot=false;env.reduce=true;assert(!CCVAllocate(env,&r).total);
    printf("PASS %u visible/shared memory-warning and reveal cases, stale trim cancellation, hidden 64 to 6 posters at 960x960, 15 eligible readers, preserved thermal protection.\n",scenarios);
}
"""
with tempfile.TemporaryDirectory() as d:
    binary=Path(d)/"check"
    subprocess.run([os.environ.get("CC_FOR_BUILD","cc"),"-std=c11","-O2","-Wall","-Wextra","-Werror",
                    "-fsanitize=address,undefined","-fno-sanitize-recover=all","-no-pie",
                    "-ICommon","-xc","-","-lm","-o",str(binary)],input=body,text=True,check=True)
    subprocess.run([str(binary)],check=True)
