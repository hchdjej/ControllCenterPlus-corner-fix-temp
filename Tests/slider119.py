"""Exercise the 119 slider traversal on Linux with Clang and libobjc-14-dev."""
import os
from pathlib import Path
import subprocess
import tempfile

src = Path(__file__).resolve().parents[1]
sliders = (src / 'Runtime/Sliders.m').read_text()
entry = (src / 'Runtime/Entry.m').read_text()
mocks = (src / 'Tests/Refresh54.m').read_text()
themes = (src / 'Runtime/Themes.m').read_text()
assert 'BOOL CCThemeMayRefresh119(void)' in themes

def section(text, start, end):
    i = text.index(start)
    return text[i:text.index(end, i)]

# The native traversal calls its blocks synchronously. The GNU mock never
# moves a block from the stack, and must not retain any captured objects.
code = section(mocks, '#import', '@interface NSDictionary')
code += section(mocks, 'CLASS(CCUIContinuousSliderView', '#include "sliders.inc"')
code += r'''
#undef NSStringFromClass
#define NSStringFromClass(cls) (names++, [NSString from:class_getName(cls)])
static unsigned names;
static BOOL active, reload;
static id CCActive(void) { return active?@"on":nil; }
static BOOL CCThemeMayRefresh119(void) { return reload; }
void *_NSConcreteStackBlock[32], *_NSConcreteGlobalBlock[32];
void _Block_object_assign(void *d,const void *o,int flags) { abort(); }
void _Block_object_dispose(const void *o,int flags) { assert(flags==8); }
static void reset(void) { visits=themes=updates=faces=video=cleaned=names=0; }
'''
code += section(entry, 'void CCVisit(', 'BOOL CCInside(').replace('visit(root);', 'visits++; visit(root);')
code += section(sliders, 'static BOOL continuous(UIView *v) {', 'void CCPRefreshGIFSliders(')
code += section(sliders, 'void CCUpdateSliders(', 'static BOOL horizontalExpansion(')
code += r'''
int main(void) {
    UIView *panel=[UIView new],*outside=[UIView new],*host=[MRUVolumeView new];
    UIView *track=[CCUIContinuousSliderView new],*icon=[UIImageView new];
    [panel add:track];[track add:icon];[panel add:host];
    for (int i=0;i<96;i++) [panel add:[FCUIActivityControl new]];
    remote=[MRUContinuousSliderView new];[outside add:remote];
    liveSliders=[NSArray array];[liveSliders addObject:track];[liveSliders addObject:remote];
    // Fully disabled pull, then a real disable/restore pass.
    CCUpdateSliders(panel);
    assert(!visits && !updates && !themes && !faces && !names);
    CCRefreshPanelSliders(panel,YES);
    assert(visits==100 && !themes && updates==2 && faces==1);
    assert(track.selected && remote.selected && outside.selected && panel.selected);
    assert([(UIView *)panel.subviews.lastObject selected]);
    reset();active=YES;
    CCUpdateSliders(panel);
    assert(visits==100 && !themes && updates==1 && video==1 && !cleaned);
    assert(names<=5);unsigned coldNames=names;
    // Reparenting and late materialization must be visible on the next pull.
    UIView *branch=[UIView new],*first=[MRUContinuousSliderView new],*second=[MRUContinuousSliderView new];
    [host add:branch];[branch add:first];[branch add:second];
    reset();CCUpdateSliders(panel);
    assert(visits==103 && !themes && updates==3 && !video && cleaned==1);
    assert(first.accessibilityTraits==1 && second.accessibilityTraits==1);
    reset();updateVolumeWrapper(host,YES);
    assert(updates==2 && cleaned==1 && !video);
    [host.subviews removeAllObjects];branch.superview=nil;
    reset();CCUpdateSliders(panel);
    assert(visits==100 && video==1 && !cleaned && updates==1);
    // A theme may need restoration in suspended modules even after OFF.
    reset();active=NO;reload=YES;
    CCUpdateSliders(panel);
    assert(visits==100 && themes==100 && updates==1 && icon.hidden);
    reset();local=track;leaf=icon;icon.hidden=NO;
    CCRefreshPanelSliders(panel,YES);
    assert(visits==101 && themes==101 && updates==2 && faces==1 && icon.hidden);
    reset();CCUpdateSliders(nil);
    assert(updates==2 && faces==1 && themes==3);
    printf("PASS 119 slider mock: 100 views, 0 visits when off, %u class-name resolutions on, live theme restore, remote, late/dual volume and detach\n",coldNames);
}
'''
gcc = Path(os.environ.get('OBJC_GCC_DIR') or Path(subprocess.check_output(
    ['gcc', '-print-libgcc-file-name'], text=True).strip()).parent)
with tempfile.TemporaryDirectory() as name:
    directory = Path(name)
    (directory / 'src').symlink_to(src, target_is_directory=True)
    (directory / 'check.m').write_text(code)
    subprocess.run([os.environ.get('CC_OBJC','clang'),'--ld-path=/usr/bin/ld','-O2','-fobjc-runtime=gcc',
        '-fconstant-string-class=NSString','-fblocks','-Werror','-DLEGACY=0',
        '-I.', '-idirafter', str(gcc / 'include'), 'check.m', str(gcc / 'libobjc.a'),
        '-lm', '-o', 'check'], cwd=directory, check=True)
    subprocess.run(['./check'], cwd=directory, check=True, timeout=10)
