"""Read self-contained GIF89a timing fixtures with Pillow, then exercise the
real v83 import and discrete-animation timing functions. No iOS emulation."""
from pathlib import Path
from tempfile import TemporaryDirectory
from PIL import Image,ImageSequence
from io import BytesIO
from struct import pack
import ctypes as C,subprocess as sp,os
def gif(delays):
    # Alternating indexed pixels, saved without encoder delay normalization.
    out=bytearray(b'GIF89a'+pack('<HHBBB',1,1,128,0,0)+bytes.fromhex('000000 ffffff'))
    for i,ms in enumerate(delays):
        assert ms%10==0
        out.extend(b'!\xf9\x04\x04'+pack('<H',ms//10)+b'\0\0')
        out.extend(b','+pack('<HHHHB',0,0,1,1,0))
        out.extend(bytes([2,2,68+8*(i%2),1,0]))
    return bytes(out+b';')
cases={
 '20fps': [50]*40,
 '25fps': [40]*50,
 '30fps average': [30,30,40]*60,
 '50fps': [20]*300,
 '60fps average': [20,10,20]*160,
 '100fps': [10]*2000,
 'variable': [100,40,10,600,20,5000,70,655350,30,10,20,30,200],
 'threshold 120': [20,40]*60,
 'threshold 121': [20,40]*60+[10],
 'short cycle': [10,10],
}
with TemporaryDirectory() as d:
    so=Path(d)/'test.so'
    sp.run(['cc','-std=c11','-O2','-shared','-fPIC','-x','c','-','-ICommon','-lm','-o',so],
       env={**os.environ,'PATH':os.defpath+':'+os.environ['PATH']},check=True,input=b'''
#include "ModuleGIFPlayback.h"
int readTimes(unsigned *ms,unsigned n,double *boundaries){
    CCPMArtHeader h=CCGIFSharpInput(n,512,true);
    if(!CCGIFValid(h,CCGIFLength(h)) || h.count!=n) return 0;
    CCGIFSchedule out;
    uint32_t delays[CCPMArtSourceLimit];
    for(unsigned i=0;i<n;i++) delays[i]=CCGIFDelayMS(ms[i]/1000.);
    if(!CCGIFPlan(delays,n,&out)) return 0;
    for(unsigned i=0;i<=out.n;i++)boundaries[i]=out.time[i]*out.seconds*1000.;
    return out.n+1;
}
''')
    fn=C.CDLL(str(so)).readTimes
    fn.argtypes=[C.POINTER(C.c_uint),C.c_uint,C.POINTER(C.c_double)]
    fn.restype=C.c_int
    for title,expected in cases.items():
        with Image.open(BytesIO(gif(expected))) as img:
            actual=[v.info['duration'] for v in ImageSequence.Iterator(img)]
        assert expected==actual
        n=len(actual)
        times=(C.c_double*(n+1))()
        assert fn((C.c_uint*n)(*actual),n,times)==n+1
        assert times[0]==0 and round(times[n])==sum(expected)
        assert [round(times[k+1]-times[k]) for k in range(n)]==expected
        print('PASS',title,n,'frames',n+1,'boundaries',sum(expected),'ms')
code=Path('Common/ModuleGIF.m').read_text()
view=Path('Prefs/ModuleGallery.m').read_text()
runtime=Path('Runtime/ModuleGIFRuntime.m').read_text()
importer=Path('Prefs/MusicArtImport.m').read_text()
assert 'CCGIFImportModule(p,' in view
assert 'prepareModule(source,work,&failure)' in importer
assert 'CCGIFDelayMS(delay.doubleValue)' in importer
for flags in ('NO,YES,NO','NO,NO,NO','YES,NO,NO','YES,NO,YES'):
    assert f'importArt(provider,{flags},completion)' in importer
assert 'i<=schedule.n' in code and 'a.keyTimes=_times;' in code and 'kCAAnimationDiscrete' in code
assert 'a.preferredFrameRateRange=' in code and 'maximumFramesPerSecond' in code
assert 'lowPowerModeEnabled' in code and 'limit=60' in code
for s in (view,runtime,code,Path('Common/ModuleGIF.h').read_text()):
    for forbidden in ('isCaptured','UIScreenCapturedDidChangeNotification','CADisplayLink','NSTimer'):
        assert forbidden not in s,forbidden
print('PASS capture-independent path in editor and runtime; Music Plus import routes kept separate.')
