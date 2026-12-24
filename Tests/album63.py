import json,re
from pathlib import Path
pages=json.loads(Path('Prefs/Resources/Settings.json').read_text())
assert [r['key'] for r in pages['MusicPlus'][0]['rows']]==['MusicLayout','MusicAlbum','MusicSpectrum','MusicInfo','MusicBackground','MusicCoverSize']
rows=[r for g in pages['MusicAlbum'] for r in g['rows']]
assert len(rows)==29
keys={r['key']:r for r in rows}
code=Path('MusicPlus/CCPMAlbum.m').read_text()+Path('Common/MusicArt.h').read_text()
total=0
for k,r in keys.items():
 assert k in Path('Common/Options.h').read_text()
 assert '@"'+k+'"' in code or '@"'+k[8:]+'"' in code,k
 for dep in ['requires','when']:
  if dep in r: assert r[dep] in keys
 if r['kind']=='musicRange':
  n=(r['max']-r['min'])/r['step']
  assert abs(n-round(n))<1e-7
  for i in range(round(n)+1):
   v=r['min']+i*r['step']
   assert abs(round(v,2)-v)<1e-6
   total+=1
assert '_particles[50]' in code and '20, 0, 50' in code
assert '3, .05, 10' in code and '1,.2,5' in code and '.82, .05, 1' in code
toggles=[k for k,r in keys.items() if r['kind']=='toggle' and not r.get('orbit94')]
for m in range(1<<len(toggles)):
 for mode in range(8):
  states={k:bool(m&(1<<i)) for i,k in enumerate(toggles)}
  states.update({k:bool(mode&(1<<i)) for i,k in enumerate(k for k,r in keys.items() if r['kind']=='choice')})
  visible={k for k,r in keys.items() if all(states[r[a]] for a in ['requires','when'] if a in r)}
  for k in visible:
   if 'when' in keys[k]: assert keys[k]['when'] in visible and states[keys[k]['when']]
  assert set(toggles)<=visible
print('PASS 29 rows,',total,'numeric steps, 1024 toggle/mode combinations')
# Independent visibility model, including defaults and the two separate gradients.
def active(p):
 return {k[8:] for k,r in keys.items()
         if (not r.get('orbit94') or p.get('ccbMusicRhythmBarStyle') in (5,12,13)) and ('requires' not in r or p.get(r['requires'],r.get('requiresDefault',False)))
         and all(p.get(c['key'],c['default'])==c['equals'] for c in r.get('conditions',[]))
         and ('when' not in r or p.get(r['when'],0)==1)}
assert active({})=={k[8:] for k in toggles}|{'ArtworkCornerRadius'}
for bits in range(1024):
 expected={k[8:] for k in toggles}
 cfg={}
 for i,k in enumerate(toggles+['ccbMusicRhythmRingMode','ccbMusicRhythmParticleMode','ccbMusicArtworkMaskMode']):
  cfg[k]=bool((bits>>i)&1)
 if bits&1:expected.update(['ArtworkRingWidth','ArtworkRingColor'])
 if bits&2:
  expected.update(['RhythmRingMode','RhythmRingStrength','RhythmRingFollowAlpha'])
  if bits&128:expected.update(['RhythmRingGradientStartColor','RhythmRingGradientEndColor'])
 if bits&4:expected.add('AlbumBeatScaleStrength')
 if bits&8:
  expected.update(['RhythmBarStyle','RhythmParticleMode','RhythmParticleCount','RhythmParticleAlpha'])
  if bits&256:expected.update(['RhythmParticleGradientStartColor','RhythmParticleGradientEndColor'])
 if bits&16:
  expected.add('ArtworkMaskMode')
  if bits&512:expected.update(['ArtworkMaskMaterial','Cover94'])
 if bits&32:expected.add('RotationSpeed')
 if bits&64:expected.add('ArtworkCornerRadius')
 assert active(cfg)==expected, (bits,active(cfg)^expected)
print('PASS independent visibility oracle and fresh-install state')

selector=pages["MusicAlbum"][2]["rows"][1]
assert selector==dict(kind="musicBarStyle",key="ccbMusicRhythmBarStyle",title="Kiểu Thanh Nhạc",
                      default=0,requires="ccbMusicRhythmParticlesEnabled",
                      values=["Chỉ hiện hạt","Hạt nhạc","Quỹ đạo 360°","Pháp trận trăng","Sen pha lê","Song ngư","Tinh vân xoắn","Cực quang","Cánh tinh tú","Quỹ đạo kép 360°","Quỹ đạo huyền ảo"])
assert "CCPMStylePicker(" in Path("Prefs/Settings.m").read_text()
menu=Path("Prefs/BarStylePicker.m").read_text()
assert "MBPaintScene(" not in menu and "c.text=self.names[ip.row]" in menu
assert "secondaryText" not in menu and "c.image" not in menu and "preferredFontForTextStyle:UIFontTextStyleBody" in menu
assert "UIFontWeightSemibold" not in menu and "UIFontTextStyleTitle2" not in menu
assert "adjustsFontForContentSizeCategory=YES" in menu and "UITableViewCellAccessoryCheckmark" in menu
for style in range(15):
 for on in (False,True):
  visible=active({"ccbMusicRhythmParticlesEnabled":on,selector["key"]:style})
  assert ("RhythmBarStyle" in visible)==on
  assert ('MysticGain101' in visible)==(on and style==13)
  for name in ('OrbitSeconds','OrbitReverse'):
   assert (name in visible)==(on and style in (5,12,13))
assert "MBUsesOrbit(MBStyle(" in Path("Prefs/Settings.m").read_text()
assert '@"Quỹ đạo kép 360°":@"对称双轨道 360°"' in Path("Prefs/Language84.m").read_text()
print("PASS selector after Hạt Theo Nhịp, 11 exact labels, 30 selector/enable states, both orbit options")
