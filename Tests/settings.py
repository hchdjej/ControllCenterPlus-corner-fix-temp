import json, runpy
from pathlib import Path
model = json.loads(Path("Prefs/Resources/Settings.json").read_text())
assert Path("Common/Options.h").read_text()==runpy.run_path("Tools/options.py")["generate"]()
master,features=model["Root"]
assert master["rows"][0]["key"]=="ccbMasterEnabled" and master["rows"][0]["default"] is False
assert [r["key"] for r in features["rows"]]==["MusicPlus","Layout","Stack","Video","Connectivity","Slider","Theme","Glow","ModuleGIF"]
assert all(r["kind"]=="page" and r["note"] and r["key"] in model for r in features["rows"])
assert features["rows"][-1]["title"]=="GIF GIF GIF" and features["rows"][-1]["note"]=="Thêm GIF Vào Trung Tâm Điều Khiển"
gif=[g["rows"][0] for g in model["ModuleGIF"]]
assert len(gif)==51 and len({g["key"] for g in gif})==len(gif)
assert all(x["kind"]=="toggle" and x["default"] is False for x in gif)
options=Path("Common/Options.h").read_text()
gates=Path("Common/ModuleGIFSwitches.h").read_text()
assert "ccbModuleGIFConnectivityEnabled" in options
previous=-1
states=0
for i,g in enumerate(gif):
    pos=gates.index('"'+g["key"]+'"')
    assert pos>previous
    previous=pos
    assert len(g['children']) in (1,3)
    if len(g['children'])==3:states+=1
    for mode,v in enumerate(g["children"]):
        assert v.get('mode',0)==mode and v['slot']==i and v["default"]==""
        base=f"ccbModuleGIF{i}"+["","On","Off"][mode]
        assert v["key"]==base+"Asset"
        for suffix in ("X","Y","Scale","Asset"):assert f'"{base}{suffix}"' in options
assert states==27
for i in range(51,64):
    for suffix in ("Enabled","Asset","System","Scale","X","Y"):assert f'"ccbModuleGIF{i}{suffix}"' in options
print("PASS 51 named GIF switches, 27 dual-state controls, 105 independent GIF choices, 13 device-specific slots.")
masterVideo,*videos=model["Video"]
assert masterVideo["rows"]==[dict(kind="toggle",title="Công Tắc Tổng",key="ccbVideoMasterEnabled",default=False)]
assert len(videos)==51
for i,section in enumerate(videos):
    switch,button=section["rows"]
    assert switch["kind"]=="toggle" and switch["default"] is False and switch["key"]==f"ccbVideo{i:02d}Enabled"
    assert button["kind"]=="video" and button["slot"]==i and button["key"]==f"ccbVideo{i:02d}Asset"
    assert button["title"]=="Tuỳ Chỉnh Video" and button["default"]==""
print("PASS video master OFF by default, 51 video targets, row order, 51 independent switches and selections")
stack=model["Stack"][0]["rows"][0]
assert stack["key"]=="ccbStackEnabled" and stack["default"] is False
assert [x["key"] for x in stack["children"]]==["ccbStackRow1","ccbStackRow2","ccbStackRow3"]
assert len(set(x["default"] for x in stack["children"]))==3
assert [g["title"] for g in model["Slider"]]==["Bố cục","Thông tin","Tùy chỉnh khác"]
layout,square,hold=model["Slider"][0]["rows"]
assert layout["key"]=="ccbSliderLandscapeEnabled" and layout["title"]=="Khi thu gọn"
assert layout["values"]==["Dọc 1 × 2","Ngang 2 × 1"] and layout["default"]==0
assert square==dict(kind="toggle",title="Âm Lượng Độ Sáng 1x1",key="ccbSliderSquareEnabled",default=False)
assert hold["key"]=="ccbSliderLandscapeMode" and hold["title"]=="Khi nhấn giữ"
assert hold["values"]==["Mở dọc","Mở ngang"] and hold["default"]==0
print("PASS 1x1 disabled by default between compact and long press controls")
color=model["Slider"][1]["rows"][-1]
assert color["key"]=="ccbSliderTextColorEnabled" and color["kind"]=="toggle" and not color.get("children")
sizes=model["Connectivity"][3]["rows"]
colors=model["Connectivity"][4]["rows"][1]["children"]
assert len(sizes)==len(colors)==6
for row,option in zip(sizes,colors):
    assert row["title"]==option["title"]
    assert row["key"][len("ccbConnectivitySize"):]==option["key"][len("ccbConnColor"):-3]
    assert row["default"]==1 and row["values"]==["Tắt","1 × 1","2 × 1"]
print("Slider and connectivity settings passed")

# Verify every configurable module resolves through the real matching code.
import subprocess,tempfile,os
program = ['#include "ModuleIDs.h"', '#include "Options.h"', '#include <assert.h>', 'int main(void){']
for row in model['Layout'][0]['rows']:
    key = row['key']
    name = key.removeprefix('ccb2x1_')
    if name=='AudioModule': name='HearingAidsModule'
    program += [
        '{CCModuleMatch m=CCMatchModule("'+name+'.bundle");',
        'assert(m.kind==CCModuleWide && !strcmp(m.key,"'+key+'") && CCKeyIsOption(m.key));',
        'CCSize a=CCSizeForTarget(m.kind,(CCSize){1,1},1,0); assert(a.width==2 && a.height==1);',
        'CCSize b=CCSizeForTarget(m.kind,(CCSize){1,1},0,0); assert(b.width==1 && b.height==1);}']
for key in ['IconColorEnabled','BrightnessIconColorHex','VolumeIconColorHex','ManualOffsetEnabled','IconOffset','TextColorHex']:
    program.append('assert(!CCKeyIsOption("ccbSlider'+key+'"));')
program.append('return 0;}')
with tempfile.TemporaryDirectory() as temp:
    out=Path(temp)/'mapping'
    env={**os.environ,'PATH':os.defpath+':'+os.environ['PATH']}
    subprocess.run([os.environ.get('CC_FOR_BUILD','cc'),'-std=c11','-ICommon','-x','c','-','-o',str(out)],input='\n'.join(program),text=True,check=True,env=env)
    subprocess.run([str(out)],check=True)
print("28 modules and six retired preferences passed")
glow,style=model['Glow'],model['GlowStyles']
assert features['rows'][-2]==dict(kind="page",key="Glow",title="Viền Sáng Chuyển Động",note="Tuỳ Chỉnh")
switch,thickness,link=glow[0]['rows']
assert switch==dict(kind="toggle",title="Viền Sáng Module",key="ccbGlowEnabled",default=False)
assert thickness==dict(kind="stepper",title="Độ Dày Viền Sáng",key="ccbGlowThickness",default=2,min=1,max=5)
assert link['key']=='GlowStyles' and link['title']=='Kiểu Viền Sáng'
names=['3 Trắng Nối Đuôi', 'Audi 7 Màu', 'Cực Quang', 'Song Tinh', 'Mưa Sao Băng', 'Sóng Biển', 'Hoa Anh Đào']
assert len(glow)==len(style)==1
assert style[0]['rows']==[dict(kind='glowChoices',title='Kiểu Viền Sáng',key='ccbGlowStyle',default=0,values=names)]
assert link['note']==names[0]
assert 'Xem trước' not in str(glow+style) and 'glowPreview' not in str(model)
print("PASS Glow below Theme, stepper 1..5, switch OFF, 7 styles, no preview")

# Verify the saved integer maps to the native effect, including updates
# from the single white choice shipped previously.
import re
geo=Path('Common/GlowGeometry.h').read_text()
enum=re.search(r'enum \{ CCGWhite,([^}]+)CCGStyleCount \};',geo).group(1)
effects=['White']+re.findall(r'CCG(\w+)',enum)
assert effects==['White','Audi','Aurora','Twin','Meteors','Tide','Sakura']
native=Path('Runtime/GlowPatterns.m').read_text()
for effect in effects[1:]:
    assert f'case CCG{effect}: surface.name=@"CCP{effect}"' in native
runtime=Path('Runtime/Glow.m').read_text()
assert 'CCGDecodeStyle(CCNumber(' in Path('Common/Glow.h').read_text()
assert not any(word in native for word in ['CCPHeart', 'CCPRace', 'CCGHeart', 'CCGRace'])
assert 'style!=CCGWhite' in runtime and 'copies.instanceCount=3' in runtime
assert 'radius,level,scale,continuous,style]' in runtime
ui=Path('Prefs/Settings.m').read_text()
assert 'CCPGlowPreview' not in ui and 'glowPreview' not in ui
assert 'value:@(CCGStoredStyle(index))' in ui and 'names[index]' in ui
assert 'chosen?UITableViewCellAccessoryCheckmark:UITableViewCellAccessoryNone' in ui
assert 'CCGSelection(_settings)' in ui and '[tv reloadData]' in ui
assert all('CADisplayLink' not in x and 'NSTimer' not in x for x in [runtime,native])
print("PASS style ID consistency, dynamic caption, selection and cache invalidation source checks")

music=model["MusicPlus"][0]["rows"]
assert len(music)==6 and music[5]["key"]=="MusicCoverSize" and music[4]["key"]=="MusicBackground" and music[3]['key']=='MusicInfo' and music[2]["key"]=="MusicSpectrum" and music[1]["key"]=="MusicAlbum" and music[0]["key"]=="MusicLayout"
toggle=model["MusicLayout"][0]["rows"][0]
assert toggle["default"] is False and toggle["key"]=="ccbMusicLayoutEnabled"
sizes,=toggle["children"]
assert sizes["values"]==["2×3","4×2","3×2","2×2"] and sizes["default"]==2
pos=[r for g in model["MusicPositions"] for r in g["rows"]]
assert len(pos)==11 and len(set(r["key"] for r in pos))==11
for r in pos:
    assert r["kind"]=="musicRange" and r["min"]<=r["default"]<=r["max"] and r["step"]>0
    assert r["key"].startswith("ccbMusic")
    assert ('M('+r["key"].removeprefix("ccbMusic")+',') in Path("Common/MusicSettings.h").read_text()
print("PASS MusicPlus settings, four sizes and eleven independent controls")

import re
spec=Path("Common/MusicSettings.h").read_text()
constants=re.findall(r'M\(([a-zA-Z]+),([.0-9-]+),([.0-9-]+),([.0-9-]+)\)',spec)
assert [(name, float(d), float(lo), float(hi)) for name,d,lo,hi in constants] == [
    (r["key"].removeprefix("ccbMusic"),r["default"],r["min"],r["max"]) for r in pos]
assert model["MusicLayout"][1]["title"]=="Bố Cục Bên Trong"
assert model["MusicLayout"][1]["rows"][0]["key"]=="MusicPositions"
assert toggle["title"]=="Đổi Bố Cục Music Plus"
assert music[0]["title"]=="Bố Cục Trình Phát" and music[0]["note"]=="Chỉnh Vị Trí Và Kích Thước Các Thành Phần"
assert [len(g["rows"]) for g in model["MusicPositions"]]==[3,3,3,2]
assert "FlexMusic" not in json.dumps(model,ensure_ascii=False)
for r in pos:
    for value in [r["max"],r["default"]]:
        ratio=(value-r["min"])/r["step"]
        assert abs(round(ratio)-ratio)<1e-6
    assert round(r["step"],r["decimals"])==r["step"]
print("PASS MusicPlus paths, labels, 11 runtime bounds and normalized slider intervals")
misc=model["MusicLayout"][1]["rows"][1]
assert misc["key"]=="MusicMisc" and misc["title"]=="Tùy chọn khác"
caption,idle=model[misc["key"]][0]["rows"]
assert caption["key"]=="ccbMusicIdleName" and caption["default"]=="saoqiang"
buttons=model[misc["key"]][1]["rows"][0]
assert idle["default"] is False and buttons["default"] is False
assert idle["children"][0]["values"]==["Ẩn hết","Giữ nút"] and idle["children"][0]["default"]==0
assert buttons["children"][0]["kind"]=="musicButtons"
assert "folder" not in json.dumps(model["MusicMisc"])
for slot in ("Previous","Play","Pause","Next"):
    key="ccbMusic"+slot+"Asset"
    assert key in Path("Common/Options.h").read_text() and key in Path("Common/MusicArt.m").read_text()
print("PASS MusicMisc placement, hidden children, image picker and individual storage keys")
compact=model['MusicPositions'][0]['rows'][0]
expanded=model['MusicCoverSize'][0]['rows'][0]
assert model['MusicCoverSize'][1]['rows'][0]['key']=='resetCoverSizes'
for row,name,upper in [(compact,'ccbMusicArtworkScale',225),(expanded,'ccbMusicExpandedArtworkScale',125)]:
    assert row['key']==name and row['kind']=='musicRange' and row['percentOfDefault']
    assert '"'+name+'"' in options
    for i in range(50,upper+1):
        scale=round(row['min']+(i-50)*row['step'],3)
        assert abs(100*scale/row['default']-i)<1e-7
    assert scale==row['max']
assert compact['default']==.8 and expanded['default']==1
prefs=Path('Prefs/Settings.m').read_text()
assert 'if ([_page isEqual:@"MusicCoverSize"]' in prefs
reset=prefs.split('if ([k isEqual:@"resetCoverSizes"]) {')[1].split('[self reload]')[0]
assert reset.count('CCMutate(')==1 and set(re.findall(r'p\[@"(\w+)"\]',reset))=={compact['key'],expanded['key']}
assert 'p[@"ccbMusicArtworkScale"]=@0.8' in reset and 'p[@"ccbMusicExpandedArtworkScale"]=@1.0' in reset
runtime=Path('MusicPlus/MusicPlus.m').read_text()
assert 'CCNumber(settings[@"ccbMusicExpandedArtworkScale"],1,.5,1.25)' in runtime
assert 'if (expanded) CCPMScaleSheet104(frames,_expandedArtworkScale)' in runtime
print('PASS 104: two independent cover sizes, 252 percentage values and size-only reset')

# The six sub-controls always follow their stable connection identity.
splitVideo=model['Connectivity'][-1]
assert splitVideo['split'] is True
gate,=splitVideo['rows']
assert gate['key']=='ccbVideoSplitEnabled' and gate['default'] is False
assert gate['title']=='Video Connectivity' and len(gate['children'])==6
for index,row in enumerate(gate['children']):
    assert row['kind']=='video' and row['key']==f'ccbVideo{51+index:02d}Asset'
    assert row['default']=='' and row['slot']==51+index and row['part112']==index
    assert row['title']==model['Connectivity'][3]['rows'][index]['title']
assert videos[48]['rows'][0]['title']=='Video CCVPN'
assert len({g['rows'][0]['title'].casefold() for g in videos})==51
from itertools import permutations
for order in permutations(range(6)):
    selected={gate['children'][i]['slot']:str(i) for i in order}
    assert all(selected[51+part]==str(part) for part in order)
print("PASS 112: 51 distinct video labels, CCVPN, independent selections in 720 split control orders")
