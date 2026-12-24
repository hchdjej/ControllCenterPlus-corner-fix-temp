"""Compare 69 and 70 on the SAME mono input across all supported widths.
The paired regression addresses FFT arithmetic only, not stereo lane choice.
"""
from pathlib import Path
import subprocess,sys,tempfile
root=Path(__file__).resolve().parents[1]
base=Path(sys.argv[1]).resolve()
src=r'''
#include "FMLegacyDSP.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
static uint32_t seed=10012019;
static float noise(void){
    seed=seed*1664525u+1013904223u;
    return ((seed>>8)/8388608.f)-1;
}
int main(void){
    FMLegacyDSP d;
    FMLegacyPrepare(&d);
    const unsigned sizes[]={32,48,64,127,128,192,255,256,441,480,511,512,1024};
    for(unsigned w=0;w<=96;w++) for(unsigned i=0;i<260;i++){
        float buf[1024];unsigned n=sizes[i%13];
        for(unsigned j=0;j<n;j++){
            float tone=.37f*sinf(.013f*(w+1)*j);
            float x=noise();
            buf[j]=i<20?0:i<45?x*1.e-7f:i<80?tone:(i<115?x*3.f:tone+x*.32f);
        }
        if(i%50==0)buf[n/2]=NAN;
        FMLegacyFrame out;
        assert(FMLegacyAnalyze(&d,buf,n,w,i+1,&out));
        assert((out.metadata>>56)==w);
        assert(fwrite(out.words,1,72+w,stdout)==72+w);
    }
}
'''
with tempfile.TemporaryDirectory() as tmp:
    exe=Path(tmp)/'dsp'
    def levels(folder):
        subprocess.run(['cc','-std=c11','-O3','-Wall','-Wextra','-Werror','-I'+str(folder/'Audio'),
             '-x','c','-','-o',str(exe),'-lm'],input=src.encode(),check=True)
        return subprocess.check_output([str(exe)])
    a,b=levels(base),levels(root)
    assert len(a)==len(b)==97*260*120
    delta=[abs(i-j) for i,j in zip(a,b) if i!=j]
    maximum=max(delta,default=0)
    print('widths=97 windows=25220 levels=%d differing=%d max_delta=%d/255'%(len(a),len(delta),maximum))
    assert maximum<=1 and len(delta)<len(a)//1000
