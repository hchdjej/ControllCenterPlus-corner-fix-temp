"""Check the Objective-C wiring that native C tests cannot exercise on Linux."""
from pathlib import Path
import re, plistlib
def read(path):
    return Path(path).read_text()
def section(text,start,end):
    i=text.index(start)
    return text[i:text.index(end,i+len(start))]
gallery=read('Prefs/VideoGallery.m')
refresh=section(gallery,'- (void)refresh {','- (void)warn:')
assert refresh.index('_refreshing=YES') < refresh.index('[self stateChanged]') < refresh.index('CCVLibrary(music)')
assert refresh.index('self.revision!=rev') < refresh.index('[self.grid reloadData]') < refresh.index('self.refreshing=NO')
assert '_grid.allowsSelection=!_busy && !_refreshing' in gallery
assert gallery.count('dispatch_async(libraryQueue114(),^{')==2
assert 'if (!_busy && !_refreshing && (NSUInteger)path.item<_items.count' in gallery
save=section(gallery,'- (BOOL)selectToken:', '- (void)collectionView:')
assert save.index('CCMutate') < save.index('isReadableFileAtPath') < save.index('if (exists) p[key]=token')
assert '@"info.plist"' in save and '@"poster.jpg"' in save
assert '[remaining removeObject:item]' in gallery
runtime=read('Runtime/VideoBackdrop.m')
imp=read('Prefs/VideoImport.m')
assert 'CCVSubmitLoop114(&_admission' in runtime
assert 'plan.sourceLimit&CCVBit(i)' in runtime and 'CCVSourceLimit114:CCVNeedsTile' in runtime
assert 'case CCVSourceLimit114:' in gallery and 'case CCVNeedsTile:' in gallery
assert 'CCVVisible114((int)i,hidden114)' in runtime
assert 'CCVVisible114(CCVPart112(k),hidden)' in imp and 'CCVVisible114(i,hidden)' in imp
for code in ['Queued','Running','Ready','Small','Space','Invalid','Failed','Paused','Size','Incomplete','Write']:
    assert 'CCVT'+code in imp and 'case CCVT'+code+':' in gallery
assert 'if (!cancelRequested) report114(state)' in imp
assert 'if ([key isEqual:CCVSelection(current,self.slot)])' in gallery
art=read('Common/MusicArt.m')
assert '[times addObject:@1.0]' in art and '[keys addObject:@1.0]' in art
assert art.count('loop.duration=_duration;')==2 and '_captureKeys96[i]=keys[i]' in art
assert 'CCGIFShare114' in read('Common/ModuleGIF.m')
assert 'CCGIFPreferredHz(_shortest114,maximum)' in art
settings=read('Prefs/Settings.m')
catalog=read('Prefs/ModuleCatalog.m')
assert catalog.count('[groups addObject:offer114(key)]')==2
assert 'if (!video && !vpn && lastFree)' in catalog
change=section(settings,'- (void)setLink114:', '- (void)manageLinks114:')
assert '[slots containsObject:@(i)]' in change and '![old isEqual:p[system]]' in change
assert 'removeItem' not in change and 'CCVPrepareSelectedTiles' in change
assert 'onlyMaster' in settings and 'CCPGridEmpty114' in settings
assert 'CCPGridEmpty114' in read('Prefs/ConnectionEditor.m')
assert 'critical114=critical' in read('Runtime/ModuleGIFRuntime.m')
assert 'CCPGridEmpty114(CCPGridForOptions(next))' in settings
assert 'setTitle:CCText84(@"Xong")' in read('Prefs/SpectrumPalette.m')
assert 'CCPMinimum114(fps,_recording)' in read('MusicPlus/CCPMAlbum.m')
for name in ['ModuleGlow','GroupAppearance','VideoBackdrop']:
    assert 'CCPTransitionRate114(' in read('Runtime/'+name+'.m')
version=re.search(r'^Version: (.+)$',read('control'),re.M)[1]
for folder in ['MusicPlus','Prefs']:
    info=plistlib.loads(Path(folder+'/Resources/Info.plist').read_bytes())
    assert version==info['CFBundleShortVersionString']+'-'+info['CFBundleVersion']
assert 'iPhoneOS16.5.sdk' in read('Tools/linux-build.sh')
print('PASS 114 source wiring: media, timing, visibility, settings, UI cadence, bundle versions')

# Compile the actual reservation loop with scalar doubles for the Foundation
# collection and NSNumber operations. A bit represents one physical slot.
import subprocess, tempfile
loop=section(catalog,'    BOOL vpn=NO;', '    return slots;')
loop=loop.replace('NSString *key=settings[video?CCVSystemKey112(i):CCGIFKey(i,@"System")];','int key=settings[i];')
loop=loop.replace('[key isEqual:@"CCVPN"]','(key==2)').replace('lastFree=@(i)','lastFree=i')
loop=loop.replace('[slots addObject:@(i)]','slots|=CCVBit(i)').replace('[slots removeObject:lastFree]','slots&=~CCVBit(lastFree)')
model=r'''
#include <stdio.h>
#include <assert.h>
#include "VideoPlan.h"
#include "ModuleGIFPolicy.h"
#define BOOL bool
#define NO false
#define YES true
#define CCPValidSystemID(k) ((k)==1)
static uint64_t slotsFor(int *settings,bool video) {
    uint64_t slots=0;
    int lastFree=0;
''' + loop + r'''
    return slots;
}
int main(void) {
    unsigned cases=0;
    for(int vpn=-1;vpn<13;vpn++) for(unsigned mask=0;mask<8192;mask++) {
        int keys[64]={0};
        uint64_t assigned=0;
        for(int k=0;k<13;k++) {
            int index=k+51;
            if(k==vpn) keys[index]=2;
            else if(mask&(1u<<k)) { keys[index]=1; assigned|=CCVBit(index); }
        }
        uint64_t slots=slotsFor(keys,false);
        assert((slots&assigned)==assigned);
        assert(__builtin_popcountll(slots)==((vpn<0 && mask==8191)?13:12));
        if(vpn>=0) assert(!(slots&CCVBit(51+vpn)));
        assert(slotsFor(keys,true)==(UINT64_C(127)<<57));
        cases++;
    }
    printf("PASS %u slot reservations including CCVPN, full and legacy configurations\n",cases);
}
'''
with tempfile.TemporaryDirectory() as temp:
    binary=Path(temp)/'slots114'
    subprocess.run(['cc','-std=c11','-O2','-Wall','-Wextra','-Werror','-ICommon','-xc','-','-lm','-o',binary],
                   input=model,text=True,check=True)
    subprocess.run([binary],check=True)
