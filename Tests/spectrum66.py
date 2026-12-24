"""Exhaustive row visibility, stored defaults and palette following preview removal."""
import itertools as it,json,re,plistlib
from pathlib import Path
base=Path(__file__).resolve().parent.parent
pages=json.loads((base/'Prefs/Resources/Settings.json').read_text())
assert pages['MusicPlus'][0]['rows'][2]==dict(kind='page',key='MusicSpectrum',title='Phổ Âm Và Thanh Tua',note='Chỉnh Cột Phổ, Thanh Tua Và Nút Kéo')
groups=pages['MusicSpectrum']
assert [g['title'] for g in groups]==['Phổ Âm Thanh','Màu Thanh Tua','Nút Kéo Trên Thanh Tua']
effect,preset=groups[0]['rows'][1:3]
assert effect['default']==0 and len(effect['values'])==6 and preset['requires']==effect['key']
assert preset['default'] is True and all(r['conditions']==groups[0]['rows'][3]['conditions'] for r in (effect,preset))
del groups[0]['rows'][1:3] # Keep exhaustive legacy checks below
assert [len(g['rows']) for g in groups]==[6,4,9]
rows=dict(enumerate([r for g in groups for r in g['rows']],38))
assert [r['title'] for r in rows.values() if r['kind']=='toggle']==['Phổ Âm Thanh','Đổi Màu Thanh Tua','Hiện Nút Kéo','Hạt Ở Nút Kéo']
for i,titles in [(39,['Tuỳ Chỉnh','Theo Bìa','Dải Màu']),(45,['Chuyển Màu','Theo Bìa']),
                 (49,['Tuỳ Chỉnh','Theo Bìa']),(53,['Chuyển Màu','Tuỳ Chỉnh','Theo Bìa'])]:
    assert rows[i]['values']==titles
keys=[r['key'] for r in rows.values()]
assert len(keys)==len(set(keys))==19
allow=(base/'Common/Options.h').read_text()
source=(base/'Common/CCPMTrack.m').read_text()
for i,r in rows.items():
    k=r['key']
    assert k in allow and '@"'+k[8:]+'"' in source
    if r['kind']=='toggle':assert r['default'] is False
    if r['kind']=='color':assert re.fullmatch(r'#[0-9A-F]{6}(/30)?',r['default'])
    for cond in r.get('conditions',[]):
        j=keys.index(cond['key'])+38
        assert j<i and cond['default']==rows[j]['default']
assert [rows[i]['default'] for i in (39,45,49,53)]==[1,0,0,1]
assert [[r[k] for k in ('default','min','max','step','decimals','unit')] for r in [rows[43],rows[51]]]==[[1,.05,1,.01,2,''],[12,5,25,.5,1,' pt']]
def shown(state):
    return {i for i,r in rows.items() if all(state.get(c['key'],c['default'])==c['equals'] for c in r.get('conditions',[]))}
assert shown({})=={38,44,48}
checks=0
for a,b,c,d,m,n,p,q in it.product(*([range(2)]*4),range(3),range(2),range(2),range(3)):
    state={rows[i]['key']:v for i,v in zip([38,44,48,52,39,45,49,53],[a,b,c,d,m,n,p,q])}
    want={38,44,48}
    if a: want|={39}|[{40},{43},{41,42}][m]
    if b: want|={45}|[{46,47},set()][n]
    if c: want|={49,51,52}|[{50},set()][p]
    if c and d: want|={53}|[{54,55},{56},set()][q]
    for size in range(10,51):
        state[rows[51]['key']]=size/2
        assert shown(state)==want
        checks+=1
    # Missing mode keys must select the same rows after a fresh install.
    for i in (39,45,49,53):
        r=rows[i]
        if state[r['key']]==r['default']:del state[r['key']]
    assert shown(state)==want
assert checks==23616
print('PASS 19 settings,',checks,'visibility / size combinations, missing modes and range defaults')
assert not (base/'Prefs/Resources/SpectrumPreview.plist').exists()
assert not (base/'Prefs/SpectrumPreview.m').exists()
assert 'spectrumPreview' not in (base/'Prefs/Settings.m').read_text()
palette=(base/'Prefs/SpectrumPalette.m').read_text()
chips=re.findall(r'@"(#[\dA-F]{6})"',palette)
assert len(set(chips))==len(chips)==50
assert {'#33F4E2','#BB76FF','#FF68C5','#FFDA56','#3CFF99','#41BEFF'}<=set(chips)
print('PASS 50 preset colours, removed sample tracks and player')
