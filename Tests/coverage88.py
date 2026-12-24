"""Compare actual 2×1 keys with compiled GIF routing, both languages and stored settings."""
from pathlib import Path
from tempfile import TemporaryDirectory
import json,re,subprocess as sp
m=json.loads(Path('Prefs/Resources/Settings.json').read_text())
groups=m['ModuleGIF']
wide=[v['key'][7:] for g in m['Layout'] for v in g['rows'] if v['key'].startswith('ccb2x1_')]
assert len(wide)==28
d=dict(re.findall(r'@"([^"\n]+)":@"([^"\n]+)"',Path('Prefs/Language84.m').read_text()))
source=r'''
#include "Common/ModuleGIFTargets.h"
#include <stdio.h>
#include <assert.h>
int main(int argc,char **argv) {
    assert(CCGIFTarget("com.apple.mediaremote.controlcenter.audio")==6);
    assert(CCGIFTarget("AudioModule")==6);
    assert(CCGIFTarget("com.apple.accessibility.controlcenter.hearingdevices")==34);
    assert(CCGIFTarget("com.apple.accessibility.controlcenter.guidedaccess")==36);
    assert(CCGIFTarget("com.apple.replaykit.controlcenter.screencapture")==16);
    assert(CCGIFTarget("com.apple.control-center.Appearance")==13);
    assert(CCGIFTarget("com.apple.control-center.LowPowerMode")==15);
    assert(CCGIFTarget("com.apple.control-center.OrientationLock")==10);
    assert(CCGIFTarget("com.apple.control-center.QuickNoteModule")==27);
    for(int k=1;k<argc;k++){
        int i=CCGIFLayoutTarget(argv[k]);
        assert(CCGIFHasRight(i));printf("%d ",i);
    }
    puts("");
    for (int i=0;i<64;i++) if(CCGIFHasRight(i)) printf("%d:%d ",i,CCGIFStateful(i));
    puts("");
}
'''
with TemporaryDirectory() as tmp:
 exe=Path(tmp)/'coverage'
 sp.run(['cc','-std=c11','-Werror','-I.','-x','c','-','-lm','-o',exe],input=source,check=True,text=True)
 ids,slots=sp.check_output([exe,*wide],text=True).strip().splitlines()
 ids=list(map(int,ids.split()))
 slots=dict(tuple(map(int,v.split(':'))) for v in slots.split())
assert len(ids)==28 and len(slots)==28 and sum(slots.values())==13
assert set(ids)|{27}==slots.keys()
assert ids[wide.index('AudioModule')]==34
assert ids[wide.index('GuidedAccessModule')]==ids[wide.index('AccessibilityGuidedAccessControlCenterModule')]==36
allKeys=set()
opt=Path('Common/Options.h').read_text()
for i,g in enumerate(groups):
 rows=g['rows']
 assert len(rows)==1+(i in slots)
 if i not in slots:continue
 left,r=rows
 assert r['kind']=='toggle' and r['default'] is False
 stem=f'ccbModuleGIF{i}Right'
 assert r['key']==stem+'Enabled'
 assert r['title'].startswith('GIF bên phải · ') and '右侧' in d[r['title']]
 assert len(r['children'])==1+2*slots[i]==len(left['children'])
 for k,child in enumerate(r['children']):
  base=stem+['','On','Off'][k]
  assert child['slot']==i and child['mode']==k+3 and child['default']==''
  assert child['key']==base+'Asset' and child['key'] not in allKeys
  allKeys.add(child['key'])
  for suffix in ['Asset','X','Y','Scale']: assert f'"{base}{suffix}"' in opt
assert len(allKeys)==54
print('PASS all 28 layout entries mapped, Hearing distinct from Volume, Guided Access aliases, Quick Note, 28 right switches, 13 dual-state switches, 54 independent choices.')
for name,i in zip(wide,ids):
 print(f'{name:46} {i:2d}  '+('default, on, off' if slots[i] else 'default'))
