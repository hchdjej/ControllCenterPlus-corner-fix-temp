"""Compare this release with the user-supplied R6 source directory passed as argument."""
from pathlib import Path
import subprocess,sys,tempfile,numpy as np
ref=Path(sys.argv[1]).resolve()
assert (ref/'Module/FMVisuals.m').exists()
s=(ref/'Module/FMVisuals.m').read_text()
orig=s[s.index('static double FMRingEnvelope'):s.index('// 0x35360')]
code=Path('drive.c').read_text()
audio=ref/'Audio'
code=code.replace('#include "../../MusicPlus/AlbumMath.h"','#include "FMDSP.h"\n#include "FMAlbumRings.h"\n'+orig).replace('../../Audio/','').replace('#include "../../MusicPlus/FMArtworkMath.h"','').replace('#include "../../Common/MusicGeometry.h"','')
code='\n'.join(line for line in code.splitlines() if 'CCPMAlbumAngle' not in line)
import wave
with wave.open('audio.wav') as f: inp=(np.frombuffer(f.readframes(f.getnframes()),dtype='<i2').astype('f')/31000).tobytes()
with tempfile.TemporaryDirectory() as tmp:
 exe=tmp+'/r6'
 subprocess.run(['cc','-std=c11','-I'+str(ref/'Module'),'-I'+str(audio),'-O2','-x','c','-','-lm','-o',exe],check=True,input=code.encode())
 def process(x):return np.frombuffer(subprocess.check_output([x],input=inp),dtype='d').reshape(-1,76)
 a=process(exe);b=process('./drive')
 for name,idx in [('spokes',slice(0,72)),('energy',72),('zoom',73),('paired radius',75)]:
  diff=abs(a[:,idx]-b[:,idx])
  print(name,diff.size,'max error',diff.max());assert diff.max()<1e-10
