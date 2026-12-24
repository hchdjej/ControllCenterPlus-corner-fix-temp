"""Compile the real selection loop and completion guard in C with synthetic
preferences, delayed completions and no UIKit layers or file I/O."""
from pathlib import Path
import subprocess as sp, tempfile,os
source=Path('Runtime/ModuleGIFRuntime.m').read_text()
cfg=source[source.index('static void configure(void) {'):source.index('static void publish(void) {')]
a=cfg.index('        reads[i]=[CCPModuleFrames load:')
b=cfg.index('            if (ticket!=generation[i]')
c=cfg.index('        }];',b)
callback='static void finish(int i,unsigned ticket,int asset){unsigned bit=1u<<i;\n'+cfg[b:c]+'}\n'
cfg=cfg[:a]+'''        queue[n++]=(Read){i,ticket,next};
        assert(n<1024);
'''+cfg[c+len('        }];'):]
cfg=cfg.replace('        [reads[i] cancel];reads[i]=nil;', '        cancel(i);')
cfg=cfg[:cfg.index('    if (detach) {')]+'    assert((detach&ready)==0);\n'+cfg[cfg.index('    requestRefresh(changed);'):]
cfg=cfg.replace('NSDictionary *p=CCActive();','int *p=input;').replace('NSString *next','int next').replace(' || [next isEqual:tokens[i]]','').replace('NSUInteger','unsigned').replace('nil','0')
for i,name in enumerate(('Asset','Scale','X','Y')):
    cfg=cfg.replace('CCGIFKey(i,@"'+name+'")',f'4*i+{i}')
pre=r'''
#include "ModuleGIFPolicy.h"
#include <assert.h>
#include <stdio.h>
typedef struct {int slot;unsigned ticket;int data;} Read;
static Read queue[1024];
static int tokens[10],input[40],frames[10],n;
static double scales[10],offsetX[10],offsetY[10];
static unsigned generation[10],ready,mask,refreshed,cancelled;
static void cancel(int i){
    for(int k=0;k<n;k++)if(queue[k].slot==i && queue[k].ticket+1==generation[i])cancelled++;
}
static bool shown,master,remote;
#define CCNumber CCGIFBound
#define CCGIFGate CCGIFGroup
#define CCFlag(p,g) (master && ((mask>>(g))&1))
#define CCGIFToken(x) (x)
static void requestRefresh(unsigned bits){refreshed|=bits;}
'''
main=r'''
static unsigned rnd=327019;
static unsigned rand81(void){rnd=rnd*1664525u+1013904223u;return rnd;}
static void complete(int index,bool failed) {
    Read event=queue[index];queue[index]=queue[--n];
    unsigned prev=ready;
    int slot=event.slot,before=frames[slot];
    finish(slot,event.ticket,failed?0:event.data);
    if(event.ticket!=generation[slot] || !shown || failed){
        assert(prev==ready && frames[slot]==before);
    }else assert(frames[slot]==event.data && (ready&(1u<<slot)));
}
int main(void){
    unsigned pending=0,accepted=0,errors=0;
    for(int mode=0;mode<2;mode++){
        remote=mode;master=shown=true;mask=31;
        for(int i=0;i<10;i++){input[4*i]=i+1;input[4*i+1]=100;}
        configure();assert(n==(mode?1:10));
        shown=false;configure();
        while(n)complete(0,false);
        assert(!ready);
        for(int j=0;j<200000;j++){
            int i=(rand81()>>8)%10;
            unsigned r=rand81()>>8;
            if (r%13==0) master=!master;
            if (r%5==0) shown=!shown;
            if (r%3==0) mask=(r>>6)&31;
            if (r&2)input[4*i]=(r>>9)%7;
            input[4*i+1]=(r>>7)%500;
            input[4*i+2]=(int)((r>>10)%255)-128;
            input[4*i+3]=(int)((r>>12)%255)-128;
            configure();
            if(n && (n>50 || (r&4))){
                int idx=(r>>3)%n;
                bool failed=(r%23==1);
                errors+=failed;
                if (queue[idx].ticket!=generation[queue[idx].slot])pending++;
                else if(!failed)accepted++;
                complete(idx,failed);
            }
            for (int k=0;k<10;k++){
                bool active=master && shown && (mask&(1u<<CCGIFGroup(k))) && (!remote || k==6);
                assert(tokens[k]==(active?input[4*k]:0));
                if(frames[k])assert(tokens[k]==frames[k]);
                assert(!!frames[k]==!!(ready&(1u<<k)));
                if(tokens[k]){
                    assert(scales[k]>=25 && scales[k]<=400);
                    assert(fabs(offsetX[k])<=64 && fabs(offsetY[k])<=64);
                }
            }
        }
        shown=false;configure();
        while(n)complete(0,false);
        assert(!ready);
    }
    assert(pending && errors && accepted && refreshed==1023 && cancelled>=pending);
    printf("PASS 400000 simulated updates, %u stale replies, %u failures injected, %u valid deliveries. All ten targets and the volume-only process.\n",pending,errors,accepted);
}
'''
with tempfile.TemporaryDirectory() as tmp:
    exe=Path(tmp)/'check'
    env=dict(os.environ,PATH=os.defpath+':'+os.environ['PATH'],ASAN_OPTIONS='detect_leaks=0')
    sp.run(['cc','-std=c11','-Wall','-Wextra','-Werror','-O1','-no-pie','-fsanitize=address,undefined','-fno-sanitize-recover=all','-ICommon','-xc','-','-lm','-o',str(exe)],text=True,input=pre+callback+cfg+main,env=env,check=True)
    sp.run([exe],check=True,env=env)
