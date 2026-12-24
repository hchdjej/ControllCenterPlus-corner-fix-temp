"""Cross the live prefetch and cold-load paths in both directions. Feed late
callbacks even after cancellation to exercise independent serial guards."""
from selection92 import between,production
import os,subprocess as sp,tempfile
from pathlib import Path
s=production()
prefetch=between('static int spareSlot=', 'static int pairMode(')
prefetch+=between('static BOOL applyPair(', '// A stock side has no completion')
a=prefetch.index('        spareReads[j]=[CCPModuleFrames prefetch:')
b=prefetch.index('            if (serial!=spareGeneration)',a)
c=prefetch.index('        }];',b)
prefetch=prefetch[:a]+'''        assert(np<4096);
        requests[np++]=(Event){i,j,serial,other,false};
        spareReads[j]=other;
'''+prefetch[c+len('        }];'):]+'\nstatic void standbyFinish(int j,NSUInteger serial,int *asset){\n'+prefetch[b:c]+'}\n'
prefetch=prefetch.replace('__weak ','').replace('spareHost.window','(spareHost && spareHost->window)')
prefetch=prefetch.replace('[spareReads[j] cancel];','if(spareReads[j])cancelled++;')
prefetch=prefetch.replace('[spareReads[1-j] cancel];','if(spareReads[1-j])cancelled++;')
s+='''
#include "ModuleGIFPlayback.h"
typedef struct {bool window;} UIView;
static BOOL obscured;
static CCGIFProfile profile=CCGIFNormal;
static Event requests[4096];
static int np;
static BOOL observing(int i){return !!((onVariants|offVariants|badgeOn|badgeOff)&CCGIFBit(i));}
''' + prefetch
s+=r'''
static void deliverSpare(int idx,bool fail) {
    Event e=requests[idx];requests[idx]=requests[--np];
    standbyFinish(e.side,e.serial,fail?nil:e.asset);
}
static void check(int i) {
    // Exactly one of two complete pairs, irrespective of current target.
    bool leftOn=frames[i]==&identifiers[i][1];
    bool rightOn=badgeFrames[i]==&identifiers[i][4];
    assert(leftOn==rightOn);
    assert(frames[i]==&identifiers[i][leftOn?1:2]);
    assert(badgeFrames[i]==&identifiers[i][leftOn?4:5]);
    assert(scales[i]==(leftOn?101:102));
    assert(badgeLayout[i].scale==(leftOn?104:105));
    assert(!selections[i].waiting || !(spareSlot==i && (spares[0] || spares[1])));
}
int main(void) {
    init92();
    UIView host={1};
    int i=10;
    CCGIFMask bit=CCGIFBit(i);
    enabled=badgeWanted=badgeAttached=onVariants=offVariants=badgeOn=badgeOff=bit;
    shown=true;
    configureBoth();drain();check(i);
    unsigned cold=0,warm=0;
    for(int k=0;k<100000;k++) {
        uint64_t r=rnd92();
        pairPressure=(r%17)==0;
        if(pairPressure)dropPair();
        if(k%23==0) {dropPair();clean92();shown=true;configureBoth();drain();check(i);}
        updatePair(&host,i,true,false);
        if(np && (r&1))deliverSpare(rnd92()%np,r%33==0);
        check(i);
        if(r%3==0)while(np)deliverSpare(rnd92()%np,false);
        activeSlots^=bit;
        updatePair(&host,i,true,true);
        configureBoth();check(i);
        if(selections[i].waiting)cold++;else warm++;
        if(n)complete(rnd92()%n,false);
        check(i);
        if(k%5==0){
            activeSlots^=bit;updatePair(&host,i,true,true);
            configureBoth();check(i);
        }
        if(k%3){
            while(n){complete(rnd92()%n,false);check(i);}
            assert(!selections[i].waiting);
            assert(frames[i]==&identifiers[i][activeSlots?1:2]);
            validate92();
        }
        if(np>12)while(np)deliverSpare(np-1,false);
    }
    dropPair();clean92();while(np)deliverSpare(0,false);
    assert(!spares[0] && !spares[1] && !n && !np && warm && cold);
    printf("PASS 100000 prefetch/normal transitions, %u immediate or reversed and %u pending. No mixed display or retained pair after close.\n",warm,cold);
}
'''
with tempfile.TemporaryDirectory() as tmp:
    exe=Path(tmp)/'mix'
    sp.run(['cc','-std=c11','-Wall','-Wextra','-Werror','-O2','-no-pie','-fsanitize=address,undefined','-fno-sanitize-recover=all','-ICommon','-xc','-','-lm','-o',exe],text=True,input=s,env=dict(os.environ,PATH=os.defpath+':'+os.environ['PATH']),check=True)
    sp.run([exe],check=True)
