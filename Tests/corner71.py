"""Schema and safety checks. Optional path runs GIF data through the real C frame planner using Pillow on the host."""
from pathlib import Path
import json, struct, sys, subprocess, tempfile, os
from ctypes import CDLL, Structure, c_uint, c_double, POINTER, c_size_t
root=Path(__file__).resolve().parents[1]
read=lambda name:(root/name).read_text()
rows=json.loads(read('Prefs/Resources/Settings.json'))['MusicLayout'][1]['rows']
assert rows[1]['title']=='Tùy chọn khác'
toggle=rows[2]
assert toggle['kind']=='toggle' and toggle['title']=='GIF Trung Tâm Điều Khiển' and toggle['default'] is False
manual=rows[3]
assert manual['kind']=='toggle' and manual['key']=='ccbMusicCornerGIFManual98'
assert manual['default'] is False and manual['requires']==toggle['key']
assert len(toggle['children'])==len(manual['children'])==2
controls=toggle['children']+manual['children']
assert [(r['kind'],r['key'],r.get('default')) for r in controls]==[
 ('cornerGIF','ccbMusicCornerGIFAsset',''),('musicRange','ccbMusicCornerGIFSize',50),
 ('musicRange','ccbMusicCornerGIFPosition95X',150),('musicRange','ccbMusicCornerGIFPosition95Y',0)]
assert [(r['min'],r['max'],r['step']) for r in controls[1:]]==[(1,300,1),(0,150,1),(0,100,1)]
assert toggle['children'][0]['title']=='Thêm GIF'
ui=read('Prefs/Settings.m')
picker=ui.split('- (void)chooseCornerGIF {')[1].split('- (void)tableView:')[0]
assert all(s in picker for s in ('PHPickerViewController','AssetRepresentationModeCurrent','cancelCornerGIF','CCPMCommitCorner','page.cornerRevision!=ticket','if (!provider'))
assert 'preview' not in picker.lower() and 'UIImageView' not in picker
imp=read('Prefs/MusicArtImport.m')
assert 'corner && !cover && (!gif || count<2)' in imp and 'NSDataWritingAtomic' in imp
assert imp.index('writeToURL:') < imp.index('BOOL saved=CCMutate') < imp.index('removeItemAtURL:assetURL(corner,expectedToken,cover)')
panel=read('MusicPlus/MusicPlus.m')
view=read('MusicPlus/CCPMCornerView.m')
assert 'self.view.clipsToBounds=YES' in panel and 'addSubview:_cornerGIF' in panel and 'self.layer.zPosition=100' in view and 'self.alpha=' not in view
assert '[_cornerGIF endPresentation]' in panel.split('- (void)controlCenterDidDismiss {')[-1]
assert 'self.userInteractionEnabled=NO' in view and 'rev!=view->_revision' in view and 'ticket==view->_closeTicket' in view
assert all(x not in view for x in ('NSTimer','CADisplayLink','CGImageSource','dataWithContentsOf'))
assert '[host addSubview:_cornerGIF]' in panel and '[window addSubview:_cornerGIF]' not in panel
assert 'CCPMCornerCanMount95' in panel and 'CCPMHostClosing95' in panel
assert 'self.image=nil' not in read('Prefs/CornerIcon.m')
assert 'CCPMButtonSample94' not in read('Prefs/MusicButtons.m') and 'CCPMDrag94' not in read('Prefs/MusicGallery94.m')
assert 'path.row==2' in read('Prefs/MusicButtons.m') and '?3:1;' in read('Prefs/MusicButtons.m')
print('PASS settings, picker, cancellation, replacement order, visibility and animation source checks')
if len(sys.argv)<2: sys.exit()
from PIL import Image,ImageSequence
class Header(Structure):
    _fields_=[('magic',c_uint),('side',c_uint),('count',c_uint)]
class Plan(Structure):
    _fields_=[('h',Header),('first',c_uint*120),('delay',c_uint*120)]
with tempfile.TemporaryDirectory() as tmp:
    so=Path(tmp)/'test.so'
    subprocess.run([os.environ.get('CC_FOR_BUILD','cc'),'-shared','-fPIC','-I'+str(root/'Common'),'-o',str(so),'-xc','-','-lm'],input=b'''
#include "CornerGIF.h"
size_t run(unsigned *ds,unsigned n,unsigned edge,CCPMCornerPlan *plan,double *total) {
  for(unsigned j=0;j<n;j++) ds[j]=CCPMDelayMilliseconds(ds[j]/1000.);
  if (!CCPMPlanCorner(ds,n,edge,plan)) return 0;
  double keys[120];
  if (!CCPMArtTimes(plan->delay,plan->header.count,keys,total)) return 0;
  return CCPMCornerLength(plan->header);
}
unsigned rate(CCPMCornerPlan *plan,unsigned fps) {
  double keys[120],duration;
  unsigned indices[120];
  if (!CCPMArtTimes(plan->delay,plan->header.count,keys,&duration)) return 0;
  return CCPMCornerKeys(keys,plan->header.count,duration,fps,indices);
}
''',check=True)
    c=CDLL(str(so))
    c.run.restype=c_size_t
    c.run.argtypes=[POINTER(c_uint),c_uint,c_uint,POINTER(Plan),POINTER(c_double)]
    c.rate.argtypes=[POINTER(Plan),c_uint]
    with Image.open(sys.argv[1]) as gif:
        assert gif.format=='GIF' and 2<=gif.n_frames<=2000
        ds=(c_uint*gif.n_frames)(*(f.info.get('duration',0) for f in ImageSequence.Iterator(gif)))
        plan=Plan()
        duration=c_double()
        size=c.run(ds,len(ds),max(gif.size),plan,duration)
        assert size and abs(duration.value*1000-sum(ds))<1.e-5
        h=plan.h
        payload=bytearray(bytes(h)+struct.pack('<%dI'%h.count,*plan.delay[:h.count]))
        alpha=False
        for j in plan.first[:h.count]:
            gif.seek(j)
            img=gif.convert('RGBA')
            img.thumbnail((h.side,h.side))
            rgba=Image.new('RGBA',(h.side,h.side))
            rgba.paste(img,((h.side-img.width)//2,(h.side-img.height)//2))
            alpha|=rgba.getchannel('A').getextrema()==(0,255)
            payload.extend(rgba.convert('RGBa').tobytes('raw','BGRa'))
        assert len(payload)==size and size<=24*1024*1024+492
        rates=[c.rate(plan,r) for r in [25,12,8,0]]
        assert rates[0]>=rates[1]>=rates[2]>=2 and rates[3]==0
        print('PASS host GIF',gif.size,len(ds),'frames',sum(ds),'ms. Edge',h.side,'payload',size,'bytes. Transparency:',alpha,'keys 25/12/8/static:',rates)
