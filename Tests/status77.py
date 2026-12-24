"""Compile the shipping status method and fake only the notify transport."""
from pathlib import Path
from tempfile import TemporaryDirectory
from subprocess import run
root=Path(__file__).resolve().parents[1]
s=(root/'MusicPlus/CCPMMeter.m').read_text()
v=s[s.index('- (void)publishSignalReport:'):s.index('- (void)sendDemand:')]
v='static void publish(int failed)'+v[v.index('{'):].replace('BOOL','int')
source='''
#include <assert.h>
#include <stdio.h>
#include "FMSignalReport.h"
#include "AlbumSignal.h"
static int _readerFlat,_auxiliary=0,_modern=0,_reportedBars=0,_ackToken=-1,_stageToken=-1,_reportToken=-1,_captureToken=-1;
static int _readerCapture=1,_readerTried=0,_readerAvailable=0,_readerChoice=0;
static FMSignalSummary _signal={.start=50000};
static uint64_t nowClock=52000,_readerLocalStamp=0,_readerSourceStamp=0;
static uint64_t FMNowMS(void){return nowClock;}
'''+v+'''
static unsigned result(int t){return FMDecodeReport(nowClock,sharedState[t]);}
int main(void){
 failAfter=failWrite=failRead=replaceOnRead=-1;
 publish(0);assert(result(_reportToken)==FMNoReply && result(_captureToken)==FMNoReply);
 for(int j=0;j<=1;j++){
  _modern=j;_readerChoice=j?CCPMDirect:CCPMWave;
  _readerSourceStamp=nowClock;publish(0);assert(result(_captureToken)==FMWaveformLive);
  _readerFlat=1;publish(0);assert(result(_captureToken)==FMWaveformStatic);
  _readerFlat=0;_readerSourceStamp=nowClock-301;publish(0);assert(result(_captureToken)==FMDropped);
 }
 _readerChoice=CCPMWaiting;_modern=0;
 _readerTried=1;publish(0);assert(result(_captureToken)==FMUnavailable);
 _readerAvailable=1;publish(0);assert(result(_captureToken)==FMLocalPending);
 _readerLocalStamp=nowClock;_readerChoice=CCPMLocal;publish(0);
 assert(result(_captureToken)==FMLocalWaveLive);
 _readerCapture=0;_readerChoice=CCPMDirect;
 for(unsigned i=0;i<300000;i++){
  ++nowClock;FMObserveSignal(&_signal,nowClock,1,1);publish(0);
  assert(result(_reportToken)==FMHealthy && result(_captureToken)==FMLocalWaveLive);
 }
 nowClock++;publish(0);assert(result(_captureToken)==FMNoTest);
 puts("PASS remote live, repeated, dropped, unavailable, pending, local. 300000 normal updates preserved the separate recording report. Expired at +300001 ms.");
}
'''
with TemporaryDirectory() as d:
 exe=Path(d)/'status'
 run(['cc','-O2','-ITests/Fakes','-IAudio','-IMusicPlus','-x','c','-','-o',exe,'-lm'],cwd=root,input=source,text=True,check=True)
 run([exe],check=True)
