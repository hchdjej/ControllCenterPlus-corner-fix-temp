"""Compile the original Objective-C module manager from each tree with test
views. Count fresh attachments, not CCGAttach cache hits or rendered frames."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess,sys
def replay(root,old):
    h=(root/'Tests/GlowHosts45.m').read_text().split('int main(void)')[0]
    if 'static int width,count,adds,style;' in h:
        h=h.replace('static int width,count,adds,style;','static int width,count,adds,style,creations;')
        h=h.replace('if(fresh)count++;','if(fresh){count++;creations++;}')
    main=r"""
int main(void){
    UIViewController *owner=[UIViewController new];grid=[UIView new];grid.window=owner;[owner add:grid];
    for(int i=0;i<12;i++){
        int w=i<7?1:2;
        UIView *tile=make(CCUIContentModuleContainerView.class,grid,w,1);
        UIView *content=make(CCUIContentModuleContentContainerView.class,tile,w,1);
        if(i<7)make(CCUIButtonModuleView.class,content,1,1);
        if(!i)rootTile=tile;
    }
    for(int i=0;i<3;i++){
        group[i]=make(CCUIContentModuleContainerView.class,grid,2,1);
        group[i].layer.bounds=CGRectMake(0,0,172,88);
    }
    master=on=YES;
    int remount=0,clears=0,probes=0,passes=0,late=0;
    for (int s=0;s<7;s++)for(int lv=1;lv<=5;lv++){
        style=s;width=lv;CCPGlowPresent(owner);flush();assert(count==15);
        int start=creations;
        for(int j=0;j<20;j++){
            CCPGlowLayout();CCPGlowExpanded(YES);flush();
            if(!count)clears++;
            CCPGlowProgress(owner,.20);
            CCPGlowExpanded(NO);if(job)late++;
            flush();assert(count==15 && seenAlpha==1);
            passes++;
        }
        remount+=creations-start;
        int before=updates;
        CLOSE;
        assert(updates-before<=15);
        probes+=updates-before;
        CCPGlowDismiss();flush();assert(count==0);
    }
    printf("%d %d %d %d %d\n",passes,remount,clears,late,probes);
}
"""
    main=main.replace('CLOSE','CCPGlowClosing(owner,YES,YES)' if old else 'CCPGlowClosing(owner)')
    with TemporaryDirectory() as tmp:
        d=Path(tmp);(d/'src').symlink_to(root,target_is_directory=True)
        (d/'replay.m').write_text(h+main)
        loader=(root/'Tests/glow_hosts45.sh').read_text()
        loader='set -eu\ntmp="$PWD"\n'+loader[loader.index('lib="'):]
        loader=loader.replace('Runtime/ModuleGlow.m','src/Runtime/ModuleGlow.m').replace('Tests/GlowHosts45.m','replay.m')
        return tuple(map(int,subprocess.check_output(['bash','-c',loader],cwd=d,text=True).split()))
print('cycles / fresh mounts on return / complete teardowns / queued return passes / close writes')
if len(sys.argv)>1:
    old=replay(Path(sys.argv[1]).resolve(),True)
    print('v54',*old)
    assert old==(700,10500,700,700,0)
new=replay(Path(__file__).resolve().parents[1],False)
print('current',*new)
assert new==(700,0,0,0,525)
print('PASS 15 stable hosts with 7 styles and 5 levels, no geometry or owner changes')
