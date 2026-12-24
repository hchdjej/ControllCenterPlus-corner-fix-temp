from pathlib import Path
import xml.etree.ElementTree as E
import json,base64,sys,subprocess
p=Path(__file__).resolve().parent
if len(sys.argv)!=3:
    raise SystemExit('usage: python3 Preview/model.py /path/to/LuuQuang /path/to/geometry')
theme=Path(sys.argv[1]).resolve()
if not (theme/'Bundle').is_dir(): raise SystemExit('Expected a LuuQuang folder with Bundle/')
geometry=json.loads(subprocess.check_output([str(Path(sys.argv[2]).resolve())],text=True))
def image(f): return 'data:image/png;base64,'+base64.b64encode(f.read_bytes()).decode()
def pack(folder):
    ca=theme/'Bundle'/(folder+'.ca')
    t=E.parse(ca/'main.caml')
    for e in t.iter():e.tag=e.tag.split('}')[-1]
    obj={'layers':{},'states':{}}
    for e in t.iter():
        if e.tag not in ('CATextLayer','CALayer') or not e.get('id'):continue
        key=e.get('id')[1:]
        l={'opacity':float(e.get('opacity','1'))}
        if e.find('contents') is not None: l.update(img=image(ca/e.find('contents').get('src')))
        if e.find('string') is not None:l.update(text=e.find('string').get('value'),size=float(e.get('fontSize')),color=[round(float(n)*255) for n in e.get('foregroundColor').split()[:3]])
        obj['layers'][key]=l
    for state in t.iter('LKState'):
        n=state.get('name')
        val={k:v['opacity'] for k,v in obj['layers'].items()}
        anim=[]
        for e in state.iter('LKStateSetValue'):
            if e.get('keyPath')=='opacity':val[e.get('targetId')[1:]]=float(e.find('value').get('value'))
        for e in state.iter('LKStateAddAnimation'):
            a=e.find('animation')
            if a is None or a.get('type')!='CAKeyframeAnimation':continue
            anim.append(dict(key=e.get('targetId')[1:],prop=a.get('keyPath'),length=float(a.get('duration')),repeat=a.get('repeatCount')=='Inf',times=[float(k.get('value')) for k in a.find('keyTimes')],values=[float(k.get('value')) for k in a.find('values')]))
        obj['states'][n]=dict(opacity=val,anim=anim)
    obj['duration']=float(t.find('.//LKStateTransitionElement/animation').get('duration','0.18')) if t.find('.//LKStateTransitionElement/animation') is not None else .18
    return obj
packs={k:pack(v) for k,v in {'2':'AppearanceModule.bundle/StyleMode','0':'LowPower','6':'Mute','1':'OrientationLock','9':'replaykit-v2','bt':'Bluetooth','wifi':'WiFi','focus':'dnd_cg_02','brightness':'Brightness','volume':'Volume'}.items()}
data={'packs':packs,'icons':{'plane':image(theme/'Assets/AirplaneGlyph@3x.png'),'mobile':image(theme/'Assets/CellularDataGlyph@3x.png'),'star':image(p.parent/'Prefs/Resources/icon@3x.png')},'rows':geometry['rows']}
for key,states in {'0':('disabled','enabled'),'2':('light','dark'),'6':('ringer','silent')}.items():
    for index,name in enumerate(states):
        op=packs[key]['states'][name]['opacity']
        assert op['label'+str(index)]==1 and op['label'+str(1-index)]==0
        assert sum(v for k,v in op.items() if k.startswith('g'))==1
print(json.dumps(data,ensure_ascii=False))
