"""Run with the path to a local 1.2.6-32 source tree to compare volume fills."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess,sys
before=Path(sys.argv[1]).resolve()
now=Path(__file__).resolve().parents[1]
assert 'Version: 1.2.6-32\n' in (before/'control').read_text()
assert 'CCPVolumeEdge' in (before/'Runtime/VolumeFace.m').read_text()
assert 'CCPVolumeEdge' not in (now/'Runtime/VolumeFace.m').read_text()
for f in ('Common/SliderReadout.m','Runtime/VideoBackdrop.m','Runtime/Sliders.m','Runtime/WideTrack.m'):
    assert (now/f).read_bytes()==(before/f).read_bytes()
program=r'''
#include "VolumeVisual.h"
#include <stdio.h>
#include <assert.h>
int main(void) {
    for(int s=1;s<=3;s++) for(int e=0;e<2;e++)
    for(int x=0;x<2;x++) for(int size=0;size<6;size++) for(int v=0;v<=100;v++) {
        double small=48.+size*12.5, large=(e?254.:110.)+size*21.;
        CCVolumeMeter m=CCVVolumeMeter(x?large:small,x?small:large,s,v/100.,x,e);
        assert(m.valid);
        double fields[]={m.fill.x,m.fill.y,m.fill.width,m.fill.height,m.alpha};
        assert(fwrite(fields,sizeof(double),5,stdout)==5);
    }
}
'''
with TemporaryDirectory() as t:
    src=Path(t)/'meter.c'
    src.write_text(program)
    def meter(tree):
        exe=Path(t)/'test'
        subprocess.run(['cc','-std=c11','-O2','-I',tree/'Common',src,'-lm','-o',exe],check=True)
        return subprocess.check_output([exe])
    a,b=meter(before),meter(now)
    assert len(a)==7272*5*8 and a==b
    print('PASS 7272 fill rectangles and opacity values byte-identical to 1.2.6-32 across 0-100%, both axes and sizes, 1x/2x/3x')
    print('PASS unchanged readout, wide track, video playback and gesture sources')
