"""Compile the production spectrum selection and interpolation with fake audio sources."""
from pathlib import Path
import os,subprocess as sp,tempfile
root=Path(__file__).resolve().parents[1]
s=(root/'MusicPlus/CCPMMeter.m').read_text().split('- (void)copySpectrum:',1)[1].split('- (void)copyBarInput:',1)[0]
body=s[s.index('{'):].replace('[self copyLevels:frame count:demand ring:NO]', 'fill(frame,demand,0)').replace('[_alternate copyLevels:levels count:count ring:NO]', 'fill(levels,count,1)')
code=r'''
#include <assert.h>
#include <stdio.h>
#include <string.h>
#include "Common/MusicBars.h"
#include "Common/CCPMContinuity79.h"
#define FMNowMS() 3000u
static int _active=1,_captured=0;
static uint64_t _lastUpdate=3000;
static float _raw[64],_legacyRing[72];
struct Source { uint64_t _lastUpdate; float _raw[64]; };
static struct Source other={._lastUpdate=3000};
#include "MusicPlus/AlbumSignal.h"
#include "Audio/FMLegacyDSP.h"
#include "Audio/CCPMMeasured.h"
static CCPMLocalProfile *_nativeFrame;
typedef size_t NSUInteger;
typedef double CGFloat;
#define MIN(a,b) ((a)<(b)?(a):(b))
static unsigned requested,auxiliary;
static void fill(double *out,unsigned count,int wave) {
    if (wave) auxiliary=count; else requested=count;
    for(unsigned i=0;i<count;i++)out[i]=.3*wave+.1+.5*i/(count==1?1:count-1.);
}
static void selectSpectrum(double *levels,unsigned count,int bars,int _modern,int _chosen,struct Source *_alternate)
''' +body+ r'''
int main(void) {
    int total=0;
    for(int modern=0;modern<2;modern++) for(int bars=0;bars<2;bars++)
    for(unsigned n=1;n<=96;n++) for(int src=CCPMWaiting;src<=CCPMTempo;src++) {
        requested=auxiliary=0;
        double values[98];
        for(unsigned i=0;i<98;i++) values[i]=-1;
        selectSpectrum(values+1,n,bars,modern,src,&other);
        assert(requested==(src==CCPMDirect?((bars&&!modern)?48:n):0));
        assert(auxiliary==(src==CCPMWave?n:0));
        assert(values[0]==-1 && values[n+1]==-1);
        for(unsigned i=0;i<n;i++) {
            double expect=(src==CCPMDirect || src==CCPMWave)?.1+.3*(src==CCPMWave)+.5*i/(n==1?1:n-1.):0;
            assert(fabs(values[i+1]-expect)<1e-12);
        }
        total++;
    }
    printf("PASS %d spectrum selections: 1..96 columns, mixed album bars, two sources, silence, wait and BPM-only\n",total);
}
'''
with tempfile.TemporaryDirectory() as d:
    out=Path(d)/'meter'
    env={**os.environ,'PATH':os.defpath+':'+os.environ['PATH'],'ASAN_OPTIONS':'detect_leaks=0'}
    sp.run([os.environ.get('CC_FOR_BUILD','cc'),'-I'+str(root),'-std=c11','-Wall','-Wextra','-Werror',
            '-O1','-no-pie','-fsanitize=address,undefined','-fno-sanitize-recover=all','-x','c','-','-lm','-o',out],
            input=code,text=True,env=env,check=True)
    sp.run([out],env=env,check=True)
