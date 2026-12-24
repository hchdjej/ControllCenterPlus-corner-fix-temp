"""Replay matching 1x1 tiles and larger controls through the actual module lifecycle.
Optionally supply the v54 source directory for a like-for-like operation count.
Requires the same Linux toolchain as glow_hosts45.sh.
"""
import os, subprocess, sys, tempfile
from pathlib import Path
def run(root):
    code=(root/'Tests/GlowHosts45.m').read_text().split('int main(void)')[0]
    job=r"""
int main(void){
    UIViewController *owner=[UIViewController new];grid=[UIView new];grid.window=owner;[owner add:grid];
    for(int i=0;i<7;i++) {
        UIView *tile=make(CCUIContentModuleContainerView.class,grid,1,1);
        UIView *content=make(CCUIContentModuleContentContainerView.class,tile,1,1);
        make(CCUIButtonModuleView.class,content,1,1);
        if(!i)rootTile=tile;
    }
    for(int i=0;i<5;i++) {
        int w=i<2?3:2,h=i<2?2:1;
        UIView *tile=make(CCUIContentModuleContainerView.class,grid,w,h);
        make(CCUIContentModuleContentContainerView.class,tile,w,h);
    }
    for(int i=0;i<3;i++){
        group[i]=make(CCUIContentModuleContainerView.class,grid,2,1);
        group[i].layer.bounds=CGRectMake(0,0,172,88);
    }
    master=on=YES;
    int delivered=0,writes=0,changed=0,runs=0;
    for (int k=0;k<7;k++) for(int lv=1;lv<=5;lv++) for(int hz=60;hz<=120;hz+=60) {
        width=lv;style=k;
        CCPGlowPresent(owner);flush();assert(count==15);
        int before=adds,op=updates,tx=transactions;
        for(int step=0;step<=hz;step++) {
            double p=(double)step/hz;
            double v=p<=.35?1-.68*(p/.35):p<=.5?.32:p<=.70?.32+.53*(p-.5)/.20:.85*(1-p)/.30;
            CCPGlowProgress(owner,v);
            delivered++;
            assert(fabs(seenAlpha-CCGVisibility(v))<1e-7);
        }
        assert(before==adds && count==15 && !job && !seenAlpha);
        changed+=transactions-tx;writes+=updates-op;runs++;
        CCPGlowDismiss();flush();assert(!count);
    }
    printf("%d %d %d %d\n",runs,delivered,changed,writes);
}
"""
    with tempfile.TemporaryDirectory() as td:
        t=Path(td)
        (t/'src').symlink_to(root,target_is_directory=True)
        (t/'replay.m').write_text(code+job)
        loader=(root/'Tests/glow_hosts45.sh').read_text().split("sed -e",1)[1]
        cmd='set -eu\ntmp="$PWD"\nlib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"\ninc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"\nsed -e'+loader.replace('Runtime/ModuleGlow.m','src/Runtime/ModuleGlow.m').replace('Tests/GlowHosts45.m','replay.m')
        line=subprocess.check_output(['bash','-c',cmd],cwd=td,text=True)
        return [int(x) for x in line.strip().split()]
now=run(Path(__file__).resolve().parents[1])
assert now[0]==70 and now[1]==6370 and now[2]*15==now[3]
print('PASS 7 styles x 5 thicknesses x 2 model rates. 7 single, 5 large and 3 joined surfaces.')
print('current replay cycles / samples / changed samples / opacity-setter invocations:',*now)
if len(sys.argv)>1:
    old=run(Path(sys.argv[1]).resolve())
    assert old[:3]==now[:3] and old[2]*7==old[3]
    print('v54 replay cycles / samples / changed samples / opacity-setter invocations:',*old)
    print("PASS current source gates all surfaces including group slices, v54 gated only singles. No timing measurement.")
