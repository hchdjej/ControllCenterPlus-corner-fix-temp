"""Check both staged packages, the common UI schema and playback separation.
Run from the source root. Two CLI args point to the DEBs in either order.
"""
from pathlib import Path
import hashlib, json, plistlib, subprocess, sys, tempfile
from verify_package import verify

def cmd(*args):
    return subprocess.check_output(args).decode().strip()

def separation():
    entry=Path('Runtime/Entry.m').read_text()
    slider=Path('Runtime/Sliders.m').read_text()
    video=Path('Runtime/VideoBackdrop.m').read_text()
    prefs=Path('Prefs/Settings.m').read_text()
    importer=Path('Prefs/VideoImport.m').read_text()
    assert entry.index('CCVConfigure(next);') < entry.index('if (video) return;') < entry.index('CCUpdateSliders(nil);')
    registration=slider.split('void CCRegisterVideoSliders(',1)[1].split('static void update(',1)[0]
    assert 'registerVideoTarget' in registration and 'update(' not in registration
    for word in ('setValue:', 'addGestureRecognizer:', 'setUserInteractionEnabled:YES','exportAsynchronouslyWithCompletionHandler:', 'AVAssetExportSession','AVAudioSession'):
        assert word not in video,word
    assert 'cover.userInteractionEnabled=NO;' in video
    assert 'CCVDeliveryRate(' in video and 'CCVAllocate(' in video
    assert 'CCVReaderSilent(' in video and 'CCVRetryLayer(' in video
    assert 'overlay.window.screen.isCaptured' in video
    assert 'CCVSetTilesPaused(' in prefs and 'UIScreen.mainScreen.isCaptured' in prefs
    assert 'CCVCompleteCopy(' in importer and 'rename(work.fileSystemRepresentation,result.fileSystemRepresentation)' in importer
    assert 'if (flow.phase!=CCVHidden || streams[key] || clip.preparing)' in video
    print('PASS static checks for video-only preference changes, gesture separation, off-main import path, suspended cache creation and deferred replacement')
def components(deb):
    verify(deb)
    hidden=cmd('dpkg-deb','-f',deb,'Architecture')=='iphoneos-arm64e'
    with tempfile.TemporaryDirectory() as tmp:
        dest=Path(tmp)
        subprocess.run(['dpkg-deb','-R',deb,dest],check=True)
        assert set(p.name for p in (dest/'DEBIAN').iterdir())=={'control'}
        lib=dest/('Library' if hidden else 'var/jb/Library')
        bundle=lib/'PreferenceBundles/ControllCenterPlusPrefs.bundle'
        info=plistlib.loads((bundle/'Info.plist').read_bytes())
        binary=bundle/info['CFBundleExecutable']
        config=json.loads((bundle/'Settings.json').read_text())
        assert config==json.loads(Path('Prefs/Resources/Settings.json').read_text())
        assert 'Vòng xoay' in config['Video'][-1]['footer']
        assert len(config['Video'])==16
        assert config['Video'][0]['rows'][0]['key']=='ccbVideoMasterEnabled'
        files={}
        for p in lib.rglob('*'):
            assert not p.is_symlink()
            if p.is_file() and p!=binary and p.name!='MusicPlus' and p.suffix!='.dylib':
                files[str(p.relative_to(lib))]=hashlib.sha256(p.read_bytes()).hexdigest()
        return hidden,files
if __name__=='__main__':
    separation()
    assert len(sys.argv)==3
    a,b=map(components,sys.argv[1:])
    assert a[0]!=b[0] and a[1]==b[1] and len(a[1])>=5
    print('PASS identical common payload resources across both variants, total',len(a[1]),'files. No package maintenance scripts.')
