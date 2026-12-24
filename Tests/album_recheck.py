"""Test production mask conversion and the asynchronous completion guards without UIKit."""
import os, subprocess, tempfile, re
from pathlib import Path
root=Path(__file__).resolve().parents[1]
picker=(root/'Prefs/AlbumMaskPicker.m').read_text()
album=(root/'MusicPlus/CCPMAlbum.m').read_text()
panel=(root/'MusicPlus/MusicPlus.m').read_text()
assert '[_albumView addGestureRecognizer:' in panel and '[_cover addGestureRecognizer:' not in panel
assert '_albumView.accessibilityTraits=UIAccessibilityTraitButton' in panel
assert '[_albumView stop];' in panel
assert 'owner->_maskGeneration!=generation' in album
assert '[CCPMArtToken(CCRead()[@"ccbMusicArtworkMaskMaterial"]) isEqual:current]' in picker
convert=picker[picker.index('BOOL alpha='):picker.index('CGImageRef out=')]
retry=re.search(r'if \((changed \|\| .*?)\) \{',album)[1]
complete=re.search(r'if \((!owner \|\| owner->_maskGeneration.*?)\) return;',album)[1]
complete=complete.replace('![owner->_token isEqual:token]','owner->_token!=token')
body=r'''
#include <stdio.h>
#include <stdbool.h>
#include <stdint.h>
#include <assert.h>
#define YES true
#define NO false
#define BOOL bool
static bool mask(uint8_t *px,size_t w,size_t h) {
  CONVERSION
  return visible && cut;
}
typedef struct {int _token; unsigned _maskGeneration; bool busy,has;} Request;
static unsigned start(Request *s,int token) {
 bool changed=s->_token!=token,_custom=s->has,_loadingMask=s->busy;
 if (RETRY) {
  s->_token=token; s->busy=!!token; s->has=false; return ++s->_maskGeneration;
 }
 return 0;
}
static void finish(Request *owner,int token,unsigned generation,bool ok) {
 if (STALE) return;
 owner->busy=false;owner->has=ok;
}
int main(void) {
 for(int i=0;i<256;i++){
  uint8_t a[]={0,0,0,0,0,0,0,255,0,0,0,i};
  assert(mask(a,1,3)&&a[3]==0&&a[7]==255&&a[11]==i);
  uint8_t b[]={0,0,0,255,255,255,255,255,i,i,i,255};
  assert(mask(b,3,1)&&b[3]==0&&b[7]==255&&b[11]==i);
 }
 uint8_t clear[]={0,0,0,0}, black[]={0,0,0,255}, white[]={255,255,255,255};
 assert(!mask(clear,1,1)&&!mask(white,1,1)&&!mask(black,1,1));
 for(int i=1;i<=10000;i++){
  Request s={0};
  unsigned initial=start(&s,i);assert(initial && !start(&s,i));
  finish(&s,i,initial,false);assert(!s.busy&&!s.has);
  unsigned retry=start(&s,i);assert(retry>initial);
  unsigned other=start(&s,i+1),back=start(&s,i);assert(back>other && other>retry);
  finish(&s,i,retry,true);finish(&s,i+1,other,true);assert(!s.has && s.busy);
  finish(&s,i,back,true);assert(s.has && !s.busy && !start(&s,i));
  start(&s,0);finish(&s,i,back,true);assert(!s.busy&&!s.has);
 }
 puts("PASS 256 alpha levels, 256 luminance levels, empty mask rejection, 10000 modelled retry / A-B-A / removal sequences");
}
'''
body=body.replace('CONVERSION',convert).replace('RETRY',retry).replace('STALE',complete)
with tempfile.TemporaryDirectory() as d:
 out=Path(d)/'mask'
 env=dict(os.environ,PATH=os.defpath+':'+os.environ['PATH'],ASAN_OPTIONS='detect_leaks=0')
 subprocess.run(['cc','-x','c','-std=c11','-O1','-Wall','-Wextra','-Werror','-no-pie','-fsanitize=address,undefined','-fno-sanitize-recover=all','-','-o',out],env=env,input=body.encode(),check=True)
 subprocess.run([out],env=env,check=True)
