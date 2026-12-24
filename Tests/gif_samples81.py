"""Decode actual sample GIFs on Linux, feed their delays and lengths to our
portable limits and compare complete loops. This does not emulate ImageIO."""
import ctypes as ct
import hashlib,json,os,subprocess as sp,sys,tempfile
from pathlib import Path
samples=Path(sys.argv[1])
with tempfile.TemporaryDirectory() as d:
    so=Path(d)/'gif.so'
    env=dict(os.environ,PATH=os.defpath+':'+os.environ['PATH'])
    sp.run(['cc','-std=c11','-O2','-shared','-fPIC','-x','c','-','-ICommon','-lm','-o',so],env=env,check=True,input=b"""
#include "ModuleGIFPlayback.h"
double loopDuration(unsigned count,unsigned *delays,size_t bytes){
    CCPMArtHeader h=CCGIFInput(count);
    CCGIFSchedule plan;
    if(!CCGIFValid(h,bytes+sizeof(h)+count*4) || !CCGIFPlan(delays,count,&plan))return -1;
    if(plan.n!=count || plan.time[0]!=0 || plan.time[count]!=1)return -1;
    for(unsigned j=0;j<count;j++)if(fabs((plan.time[j+1]-plan.time[j])*plan.seconds*1000.-delays[j])>1e-7)return -1;
    return plan.seconds;
}
""")
    fn=ct.CDLL(str(so)).loopDuration
    fn.argtypes=[ct.c_uint,ct.POINTER(ct.c_uint),ct.c_size_t];fn.restype=ct.c_double
    files=sorted(samples.glob('*.gif'))
    assert len(files)==9
    for gif in files:
        desc=json.loads(sp.check_output(['ffprobe','-v','error','-show_entries','frame=pts_time,width,height','-of','json',gif]))['frames']
        assert len(desc)==40 and all(f['width']==f['height']==120 for f in desc)
        ms=[round(1000*float(f['pts_time'])) for f in desc]+[2000]
        dt=[b-a for a,b in zip(ms,ms[1:])]
        assert dt==[50]*40
        rgba=sp.check_output(['ffmpeg','-v','error','-xerror','-i',gif,'-fps_mode','passthrough','-pix_fmt','rgba','-f','rawvideo','pipe:1'])
        n=120*120*4
        assert len(rgba)==n*40
        frames=[rgba[j:j+n] for j in range(0,len(rgba),n)]
        assert all(0 in f[3::4] and 255 in f[3::4] for f in frames)
        unique=len({hashlib.sha256(f).digest() for f in frames})
        assert unique>=15
        assert fn(40,(ct.c_uint*40)(*dt),len(rgba))==2
        print('PASS',gif.name,unique,'distinct frames, alpha and 2-second loop')
