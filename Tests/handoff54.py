"""Run the production lifecycle functions with GNU Objective-C test doubles.
Pass an extracted v53 source root to print a non-gating comparison first.
The clocks, classes and rendering calls are substitutes, not UIKit.
"""
from pathlib import Path
import os,sys,subprocess,tempfile,re
root=Path(__file__).resolve().parents[1]
revision=re.search(r'^Version: [0-9.]+-(\d+)',(root/'control').read_text(),re.M).group(1)
def fragment(t,start,end):
    a=t.index(start)
    return t[a:t.index(end,a)]
def run(folder,legacy):
    split=(folder/'Runtime/Split.m').read_text()
    layout=(folder/'Runtime/Layout.m').read_text()
    motion=(folder/'Runtime/SplitMotion.m').read_text()
    assert ('CCPConnectionEvent(' in split) != legacy
    owner=fragment(split,'static BOOL settledCompact(' if legacy else 'static BOOL reservedBySheet(','static NSArray *controllers(')
    end=fragment(split,'void CCPExpandedTouch(','static void didLayout(')
    teardown=fragment(split,'void CCPSplitSetPresented(' if legacy else 'void CCPConnectivitySheet(','void CCPSplitRefresh(')
    lifecycle=fragment(split,'static void finishCollapse(UIViewController *vc,CCPSplitGate *gate,unsigned retry) {','static void (*subtitleOriginal)')
    clear=fragment(split,'static void clearSession(UIViewController *vc) {','static void updateOwner(')
    # The legacy ABI needs ordinary objectAtIndex calls. Stop at the start of
    # the compact-only placement to count any wrong entries into that branch.
    btn=fragment(layout,'static char savedButtons;', '    BOOL portrait=')
    btn=btn.replace('state[0]','[state at:0]').replace('state[1]','[state at:1]')
    btn+='    compactWrites++;\n}\n'
    gesture='' if legacy else fragment(motion,'- (BOOL)gestureRecognizer:', '- (void)cancelObservation')
    air=fragment(layout,'static void (*airDropOriginal)', 'void CCInstallLayout(')
    air=air.replace('((void(*)(id,SEL))objc_msgSend)(a,expand);','[a expandModule];')
    logic='\n'.join((owner,clear,btn,air,end,teardown,lifecycle))
    logic=logic.replace('__weak ','').replace('NSMapTable<UIView *,NSArray *>','NSMapTable')
    check('Handoff54.m',legacy,{'logic.inc':logic,'gesture.inc':gesture})
    entry=(folder/'Runtime/Entry.m').read_text()
    sliders=(folder/'Runtime/Sliders.m').read_text()
    walk=fragment(entry,'void CCVisit(', 'BOOL CCInside(')
    walk=walk.replace('    visit(root);','    visits++; visit(root);')
    methods=fragment(sliders,'static BOOL continuous(UIView *v) {','static BOOL horizontalExpansion(')
    panel=fragment(entry,'    CCUpdateSliders(nil);\n    UIView *root=' if legacy else '    UIView *root=overlay.viewIfLoaded;\n    if (!root) { CCUpdateSliders(nil);','    if (root.window) dispatch_async(')
    panel=panel.replace('UIView *root=overlay.viewIfLoaded;', 'UIView *root=panel;')
    edits=fragment(entry,'static BOOL stackEditOnly(' if legacy else 'typedef enum { EditNone,','static void refresh(void) {')
    edits=re.sub(r'\b(old|next|a|b)\[(key|k)\]',r'[\1 get:\2]',edits)
    check('Refresh54.m',legacy,{'sliders.inc':walk+methods,'panel.inc':panel,'edit.inc':edits})
def check(file,legacy,sources):
    with tempfile.TemporaryDirectory() as tmp:
        dest=Path(tmp)
        (dest/'src').symlink_to(root,target_is_directory=True)
        for name,content in sources.items(): (dest/name).write_text(content)
        lib=Path(os.environ.get('OBJC_LIB') or subprocess.check_output(['gcc','-print-file-name=libobjc.so'],text=True).strip())
        inc=os.environ.get('OBJC_INCLUDE') or subprocess.check_output(['gcc','-print-file-name=include'],text=True).strip()
        flags=[os.environ.get('CC_OBJC','clang'),'--ld-path=/usr/bin/ld','-O1','-fblocks',
               '-fobjc-runtime=gcc','-fconstant-string-class=NSString','-Werror','-I.', '-idirafter',inc,
               '-DLEGACY='+str(int(legacy)),'-DTEST_REVISION='+revision,str(root/'Tests'/file),str(lib),
               '-L'+str(lib.parent),'-lBlocksRuntime','-Wl,-rpath,'+str(lib.parent),'-lm','-o','check']
        subprocess.run(flags,cwd=dest,check=True)
        subprocess.run(['./check'],cwd=dest,check=True,timeout=35)
if len(sys.argv)>1: run(Path(sys.argv[1]).resolve(),True)
run(root,False)
