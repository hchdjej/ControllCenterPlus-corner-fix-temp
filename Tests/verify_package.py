"""Run from source directory: python3 Tests/verify_package.py packages/*.deb"""
import json
from pathlib import Path
import plistlib
import runpy
import subprocess
import sys
import tempfile
import struct
import hashlib
import re

def check_signatures(data,required,hidden,tweak,audio_component=False):
    def be(pos, count):
        return struct.unpack_from(">"+str(count)+"I",data,pos)
    def le(pos, count):
        return struct.unpack_from("<"+str(count)+"I",data,pos)
    assert be(0,2)==(0xcafebabe,2)
    subtypes=set()
    for i in range(2):
        cpu,sub,off,size,align=be(8+i*20,5)
        magic,cpu2,sub2,_,cmds=le(off,5)
        assert off+size<=len(data) and off%(1<<align)==0
        for literal in required:
            assert literal.encode()+b'\0' in data[off:off+size], (literal,hex(sub))
        assert magic==0xfeedfacf and cpu==cpu2==0x0100000c
        assert (sub&0xffffff)==(sub2&0xffffff)
        subtypes.add(sub2)
        pos=off+32
        signature=minimum=sdk=None
        paths=[]
        libraries=[]
        identity=None
        for _ in range(cmds):
            cmd,n=le(pos,2)
            if cmd==0x32:
                minimum=le(pos+8,2)
                sdk=le(pos+16,1)[0]
            if cmd==0x8000001c:
                paths.append(data[pos+le(pos+8,1)[0]:pos+n].split(b'\0')[0])
            if cmd in (0xc,0xd):
                name=data[pos+le(pos+8,1)[0]:pos+n].split(b'\0')[0]
                if cmd==0xc: libraries.append(name)
                else: identity=name
            if cmd==0x1d: signature=le(pos+8,2)
            pos+=n
        assert minimum==(2,0xf0000) and signature
        assert sdk==0x100500
        jb=b'@loader_path/.jbroot'
        assert jb+b'/Library/Frameworks' in paths and jb+b'/usr/lib' in paths
        rootlib=jb+b'/usr/lib/libroothide.dylib'
        hook=jb+b'/usr/lib/libsubstrate.dylib' if hidden else b'@rpath/CydiaSubstrate.framework/CydiaSubstrate'
        assert (hook in libraries)==tweak
        assert (rootlib in libraries)==hidden
        if hidden:
            assert b'/var/jb' not in data[off:off+size] and (audio_component or b'_jbroot\0' in data[off:off+size])
            assert identity.startswith(jb+b'/Library/')
            assert not any(b'@rpath/CydiaSubstrate' in item for item in libraries)
        else:
            assert b'/var/jb/Library/Frameworks' in paths and b'/var/jb/usr/lib' in paths
            assert identity.startswith(b'@rpath/' if tweak else b'/var/jb/Library/')
        assert all(lib.startswith((b'/System/Library/',b'/usr/lib/')) or lib in (rootlib,hook) for lib in libraries)
        start,ss=signature
        assert start+ss<=size
        sm,length,entries=be(off+start,3)
        assert sm==0xfade0cc0 and length<=ss
        offsets=dict(be(off+start+12+8*j,2) for j in range(entries))
        cd=off+start+offsets[0]
        cm,clen,_,_,hashOffset,_,_,pages,limit=be(cd,9)
        hs,ht,_,pg=data[cd+36:cd+40]
        assert cm==0xfade0c02 and ht==2 and hs==32
        stride=1<<pg
        assert limit==start and pages==(limit+stride-1)//stride
        for k in range(pages):
            sha=hashlib.sha256(data[off+k*stride:off+min(limit,(k+1)*stride)]).digest()
            h=cd+hashOffset+hs*k
            assert sha==data[h:h+hs]
    assert subtypes=={0,0x80000002}

def verify(deb):
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(['dpkg-deb','-R',deb,tmp],check=True)
        root=Path(tmp)
        control=(root/'DEBIAN/control').read_text()
        fields=dict(x.split(': ',1) for x in control.splitlines())
        assert fields['Package']=='com.saoqiang.controllcenter'
        assert fields['Name']=='控制中心合集'
        assert fields['Author']=='saoqiang' and fields['Maintainer']=='saoqiang'
        arch=fields['Architecture']
        assert arch in ('iphoneos-arm64','iphoneos-arm64e')
        hidden=arch=='iphoneos-arm64e'
        assert control==Path('control').read_text().replace('Architecture: iphoneos-arm64','Architecture: '+arch)
        assert 'Replaces' not in fields and 'Conflicts' not in fields
        assert fields['Description']=='控制中心合集 播放器 免挂载 布局'
        lib=root/('Library' if hidden else 'var/jb/Library')
        assert not (root/('var/jb' if hidden else 'Library')).exists()
        loader=next((lib/'PreferenceLoader').rglob('*.plist'))
        entry=plistlib.loads(loader.read_bytes())['entry']
        bundle=lib/'PreferenceBundles'/(entry['bundle']+'.bundle')
        info=plistlib.loads((bundle/'Info.plist').read_bytes())
        assert info['CFBundleIdentifier']==fields['Package']+'.prefs'
        assert entry['label']==fields['Name']==info['CFBundleDisplayName']==info['CFBundleName']
        release=runpy.run_path('Tools/version.py')
        build=release['parts'](fields['Version'])
        assert info['CFBundleShortVersionString']==release['BASE']
        assert info['CFBundleVersion']==(str(build) if build else release['BASE'])
        assert release['successor']('1.2.6')=='1.2.6-1'
        assert release['successor']('1.2.6-1')=='1.2.6-2'
        assert release['successor']('1.2.6-2')=='1.2.6-3'
        assert release['successor']('1.2.6-3')=='1.2.6-4'
        assert release['successor']('1.2.6-9')=='1.2.6-10'
        assert release['successor']('1.2.6-10')=='1.2.6-11'
        assert info['NSPrincipalClass']==entry['detail']
        binary=bundle/info['CFBundleExecutable']
        assert entry['detail'].encode() in binary.read_bytes()
        dylib=next(lib.rglob('ControllCenterPlus.dylib'))
        for name,expected in [('CCPMMixer',{'Executables':['mediaserverd']}),('CCPMRemote',{'Bundles':['com.apple.MediaRemoteUI']})]:
            audio=dylib.with_name(name+'.dylib')
            assert audio.stat().st_mode&0o111==0o111
            assert plistlib.loads(audio.with_suffix('.plist').read_bytes())['Filter']==expected
            assert b'com.binglan.' not in audio.read_bytes()
            channel='mixer' if name=='CCPMMixer' else 'mrui'
            required_audio={fields['Package']+'.album.'+channel+'.demand.cc.v1',fields['Package']+'.album.'+channel+'.wake.v76'}
            if channel=='mixer':
                required_audio.update({'_AudioUnitAddRenderNotify','_AudioUnitRemoveRenderNotify','_AudioUnitAddPropertyListener','_AudioUnitRemovePropertyListenerWithUserData','_AudioUnitInitialize','_AudioUnitRender'})
            else:
                required_audio.update({'MRUWaveformView','MRUWaveformData','setAmplitudes:', 'MRUAudioAnalyzer','setAnalyzing:'})
                for forbidden in (b'setRunning:',b'setActive:',b'MRMediaRemoteSendCommand',b'AVAudioSession'):
                    assert forbidden not in audio.read_bytes(),forbidden
            check_signatures(audio.read_bytes(),required_audio,hidden,True,True)
        assert dylib.stem=='ControllCenterPlus'
        for p in [binary,dylib]:
            assert p.stat().st_mode&0o111==0o111
            data=p.read_bytes()
            for bad in (b'imageWithContentsOfFile:', b'imageByPreparingForDisplay',b'initWithContentsOfFile:cache:'):
                assert bad not in data,(p.name,bad)
            assert data.count(b'_CGImageSourceCreateThumbnailAtIndex')>=2
            assert (fields['Package']+'.settings-changed').encode() in data
            required=set(re.findall(r'"(ccb[A-Za-z0-9_]+)"',Path('Common/Options.h').read_text()))
            required.update(["CCPModuleFrames","CCPModuleRead","display:profile:epoch:","layerImage","setPreferredFrameRateRange:","contentsRect","com.saoqiang.ccp.moduleGIF"])
            required.add("visible114:share:")
            if p==binary:
                required.update(["manageLinks114:","setLink114:video:slot:expected:","addPreparation114:prefs:","setRefreshing:","setShowAll114:"])
            if p==binary: required.update(["configureLanguage84","CCPModuleEditor","CCPGIFSample","CCPModuleImporter","initWithBytes:"])
            else: required.update(["CCPModuleGIFRight","ccbModuleGIF13RightEnabled","ccbModuleGIF13RightOnAsset","ccbModuleGIF13RightOffAsset","CCPLeftGlyphCutout","CCPLeftCutout","CCPGIFBinding","CCPModuleGIFClip","conceal:","ccbModuleGIFQREnabled","CodeScannerModule","selectedGlyphView","ccbModuleGIF13OnAsset","ccbModuleGIF13OffAsset"])
            required.update(['CCPConnectionTile','/Library/Application Support/ControllCenter Plus'])
            required.add("com.saoqiang.controllcenter.stack-health.v17")
            required.update(["com.saoqiang.controllcenter.volume-health.v27","ccbVideoVolumePreferTile"])
            required.update(["com.saoqiang.controllcenter.panel-health.v30",
                             "com.saoqiang.controllcenter.refresh-theme.v30"])
            required.update(["connection-square-v113.mp4","connection-wide-v113.mp4"])
            required.update(["tile-v31.mp4","tile-v85.mp4","tile-v86.mp4","com.saoqiang.controllcenter.tile-ready.v31","com.saoqiang.controllcenter.tiles.v31"])
            # The Settings preview and both custom dial layers must be absent.
            for removed in (b"CCPLevelDial",b"CCPDialFeedback",b"CCPDialPop",b"dialExample",
                            b"#FFD164",b"#68DCFF",b"#FF8839",b"#468DFF"):
                assert removed not in data,(p.name,removed)
            if p==dylib: required.update(["setSquare:","glyphCenter","valueIndicatorClippingView"])
            if p==binary:
                assert b"ControllCenterPlusSliderReadout" not in data
                required.add("CCPMSpectrumPalette")
                for name in (b"CCPMPreviewTrack", b"CCPMPreviewMeteorCanvas", b"CCPMSpectrumPreview"):
                    assert name not in data
                assert b"CCPMMeter\0" not in data and b"CCPMTrack\0" not in data
            if p==dylib:
                required.update(["com.saoqiang.controllcenter.musicplus.closing95","beginPresentationWithLocation:translation:velocity:",
                                 "updatePresentationWithLocation:translation:velocity:",
                                 "cancelPresentationWithLocation:translation:velocity:",
                                 "_beginPresentationAnimated:interactive:", "_beginDismissalAnimated:interactive:",
                                 "_updatePresentationForTransitionState:withCompletionHander:", "_endPresentationWithUUID:",
                                 "CCUIOverlayTransitionState", "clampedPresentationProgress", "currentTransitionUUID",
                                 "_collectionViewDismissalPanGesture", "_headerPocketViewDismissalPanGesture"])
            if p==dylib: required.update(["CCPInnerGlow","CCPGlowTrack","CCPInnerGlowClip","CCPInnerMotion","setInstanceDelay:","setInstanceCount:"])
            if p==binary:
                assert not any(removed in data for removed in (b"CCPMDrag94",b"CCPMButtonSample94",b"moveGIF:",b"preview94"))
                required.update(["CCPMLibraryController94","pauseIcon95","pickMedia94","musicBarStyle","CCPMBarStylePicker","CCPMButtonGallery","CCPMButtonCell","CCPMButtonArt","musicButtons",
                                 "MusicInfo","initForMusicPlus","musicBackground","CCPMCornerIcon","loadCornerIcon:completion:","cornerGIF","chooseCornerGIF","removeCornerGIF","cancelCornerGIF","storeCornerGIF:",
                                 "cancelImport","showSlot:token:","loadFileRepresentationForTypeIdentifier:completionHandler:",
                                 "setSelectionLimit:","setPreferredAssetRepresentationMode:","com.saoqiang.musicplus.gif"])
                required.update(["setStepValue:","glowChoices","glowStyle"])
                assert all(k not in data for k in (b"CCPGlowPreview",b"CCPInnerGlowClip",b"configure:showStyle:"))
                required.update(["volumeInfo","panelInfo","moduleInfo","tileWorkChanged:","refreshTheme"])
                required.update(["CCPVideoGallery","PHPickerViewController","AVPlayerViewController","Video.mp4","clip.mp4","CCSModuleRepository","loadableModuleIdentifiers","/System/Library/ControlCenter/Bundles","CCPStackPicker","prepareForRow:","CCPConnectionEditor","CCPGridCanvas",entry['detail']])
            else:
                required.update(["didMoveToWindow","com.saoqiang.controllcenter.wallpaper",
                    "CCPAudi","CCPAurora","CCPTwin","CCPMeteors","CCPTide","CCPSakura"])
                assert not any(tag in data for tag in (b"CCPHeart\0", b"CCPRace\0"))
                required.update(["CCUILowPowerModuleViewController","isLowPowerModeEnabled","buttonTapped:","setSelected:"])
                required.update(["buttonTapped:forEvent:", "CCUIToggleViewController", "CCUILowPowerModule",
                                 "com.apple.system.lowpowermode", "_PMLowPowerMode",
                                 "setPowerMode:fromSource:withCompletion:", "ControlCenter"])
                assert b"setPowerMode:fromSource:\0" not in data and b"setLowPowerMode:" not in data
                handler=Path("Runtime/PowerSync.m").read_text()
                assert handler.count("[service setPowerMode:")==1
                assert '[service setPowerMode:0 fromSource:@"ControlCenter" withCompletion:' in handler
                assert "if (step==2) recoverOff(ticket);" in handler
                required.update(["setHoldPresentation:","matchesArtworkForTrack:","refreshArtwork","CCPLevelArtwork","displayTrack:state:covered:","mirrorDescription:","setPackageDescription:",
                                 "glyphPackageDescription","speaker.slash.fill","speaker.wave.1.fill","speaker.wave.2.fill",
                                 "speaker.wave.3.fill","sun.min.fill","sun.max.fill","setGlyphVisible:"])
                required.update(["CCPVolumeFace","CCPVolumeAmount","connectTrack:expanded:","updateLevel","setVideoForeground:"])
                required.update(["CCPVideoLevel35","com.saoqiang.controllcenter.tint.plate35","updateMeter:scale:","clearMeter","releasePlate","isFlashlightOn","isTimerRunning"])
                required.update(["CCVTileTint","CCVMark","CCPVideoSelection","CCPVideoPlateMask","CCPVideoTintFade","applyTo:video:slot:expanded:","tintMovie:expanded:","setBrightness:"])
                required.update(["requiresFlushToResumeDecoding","flushAndRemoveImage","setOutputRate:","checkProgressOnce"])
                assert b"CCPVolumeEdge" not in data, "Volume separator is still linked"
                assert b"CCPConnectionRing" not in data
                for forbidden in [b'AVQueuePlayer',b'AVPlayerLooper',b'AVPlayerLayer',b'AVPlayerItem',b'setCategory:withOptions:error:',b'setActive:withOptions:error:',b'CCPStackController',b'CCPInlineStackController',b'CCPStackButton',
                                  b'_instantiateModuleWithMetadata:',b'setAndSaveOrderedUserEnabledModuleIdentifiers:']:
                    assert forbidden not in data
                required.update(["CCPMusicThemeProvider","musicGeneration","musicImage:","musicPackage:",
                                 "MusicPlus.previous","MusicPlus.next","MusicPlus.play","MusicPlus.pause",
                                 "PlayPauseStop","ForwardBackward","com.saoqiang.controllcenter.musicplus.artwork"])
                required.update(["viewWillAppear:", "viewDidAppear:", "viewWillDisappear:", "viewDidDisappear:", "enqueueSampleBuffer:", "copyNextSampleBuffer", "dismissal:", "setPresentationProgress:", "_setPresentationProgress:", "animateAlongsideTransition:completion:"])
                required.update(["CCVPanelCover","motionFrame:","resumeIfParked","setBackdrop:","setPreferredFramesPerSecond:"])
                required.update(["CCPFocusRowVideo","CCPRecognitionFit","CCPRecognitionHeader","renderInContext:","com.saoqiang.controllcenter.volume.grant25","com.saoqiang.controllcenter.volume.need25","setBackdrop:","setSublayerTransform:"])
                required.update(["CCPVideoBackground","CCVStream","CCVSurface","AVAssetReader","AVAssetReaderTrackOutput","AVSampleBufferDisplayLayer","CCPRowSurface","caAnimationContainerView","c2AnimationContainerView","contentModuleContainerViewController:willOpenExpandedModule:","CCPSelectionStyle","_highlightedBackgroundView","CCPGroupBase","CCPGroupJoin","CCPSeamSampler","CCPNativeGroup","CCUIControlCenterPositionProvider","orderedEnabledModuleIdentifiers",
                    "contentModuleContainerViewController:didCloseExpandedModule:",
                    "regenerateRectsWithOrderedIdentifiers:orderedSizes:","layoutRectForIdentifier:","frameForSubview:",
                    "_refreshPositionProviders","CCUIContentModuleContainerViewController","_updateEnabledModuleIdentifiers",
                    "com.saoqiang.controllcenter.stack","CCPPressTracker","sampleGroup:","consumeOrigin","stopSampling","CCPSplitMotion","commitMotion","CCPCompactArtwork","CCPSplitReplicas","configureKind:active:title:detail:glyph:","prepareArtwork","prepareFrame:","stopPreparing","endObservation","endedAt","acceptsMeasurement","takeLayoutCheck","requestUpdate:","refreshStatus:","installTracks","placeFaces","CCPExpandedFace","freezeExpandedLayout","alignCaptionWithWrapper:slot:","takeTransitionIcon","CCPConnectionPulse",
                    "CCPRainbowLine","CCPSpectrum","suppress","CCPSplitSession","CCPSplitLink","CCPNativeTile",
                    "CCPSplitSurface","CCPSplitGate","FCCCModuleViewController",
                    "FCUIActivityControl","CCUIContentModuleContainerView",
                    "ControllCenterPlusWideTrack","ControllCenterPlusSliderReadout",
                    "CCUIConnectivityModuleViewController","setSubtitle:","viewDidLayoutSubviews"])
            check_signatures(data,required,hidden,p==dylib)
        for path in [bundle/'Settings.json',bundle/'Info.plist',dylib.with_suffix('.plist'),loader]:
            original=Path('Prefs/Resources',path.name) if path.parent==bundle else Path('layout/Library')/path.relative_to(lib) if path==loader else Path(path.name)
            assert path.read_bytes()==original.read_bytes()
        assert (lib/'Application Support/ControllCenter Plus').is_dir()
        assert entry['icon']==info['CFBundleIconFile']=='icon.png'
        for suffix,side in [('',29),('@2x',58),('@3x',87)]:
            icon=bundle/('icon'+suffix+'.png')
            data=icon.read_bytes()
            assert data==(Path('Prefs/Resources')/icon.name).read_bytes()
            assert data.startswith(b'\x89PNG\r\n\x1a\n') and struct.unpack_from('>II',data,16)==(side,side)
        assert not (lib/'ControlCenter/Bundles/ControllCenterPlusStack.bundle').exists()
        music=lib/'ControlCenter/Bundles/MusicPlus.bundle'
        config=plistlib.loads((music/'Info.plist').read_bytes())
        assert config['CFBundleIdentifier']=='com.saoqiang.controllcenter.musicplus'
        assert config['CFBundleDisplayName']=='MusicPlus'
        assert config['CFBundleVersion']==info['CFBundleVersion']
        assert config['CFBundleName']==config['CFBundleExecutable']=='MusicPlus'
        assert config['NSPrincipalClass']=='CCPMusicPlusModule' and config['CCSGetModuleSizeAtRuntime']
        for orientation in ('Portrait','Landscape'):
            assert config['CCSModuleSize'][orientation]=={'Width':3,'Height':2}
        assert (bundle/'Settings.json').read_bytes()==Path('Prefs/Resources/Settings.json').read_bytes()
        mod=music/'MusicPlus'
        assert mod.stat().st_mode&0o111==0o111
        blob=mod.read_bytes()
        assert b'FlexMusic' not in blob
        bridge=b'com.binglan.bl23lyricsbridge'
        assert set(re.findall(rb'com\.binglan\.[^\x00]*',blob))=={bridge,bridge+b'/changed'}
        assert b'CCPMSpectrumPreview' not in blob and b'CCPMPreviewTrack' not in blob
        assert b'opticaldisc.fill' not in blob and 'Phát nhạc'.encode('utf-16le') not in blob
        options=set(re.findall(r'"(ccbMusic[A-Za-z0-9_]+)"',Path('Common/Options.h').read_text()))
        assert {f"ccbMusicFX110{i}{m}{k}" for i in range(1,6) for m in "CE" for k in ("Width","Height","X","Y","Gain","Speed")} <= options
        assert {f"ccbMusicZoom110{i}{m}" for i in (0,*range(4,14)) for m in "CE"} <= options
        assert len(options)==178 and {"ccbMusicSpectrumEffect","ccbMusicSpectrumPreset","ccbMusicArtworkScale","ccbMusicExpandedArtworkScale"} <= options and "ccbMusicMysticGain101" in options and "ccbMusicCornerGIFManual98" in options
        assert {"ccbMusicIdleName","ccbMusicCover94","ccbMusicOrbitSeconds","ccbMusicOrbitReverse"} <= options
        assert all("ccbMusic"+n+k in options for n in ("Previous","Play","Pause","Next") for k in ("Offset94","Scale94"))
        assert {"ccbMusicCustomBackgroundEnabled","ccbMusicBackgroundMaterial","ccbMusicCustomBackgroundHideWhenPlaying"} <= options
        assert {'ccbMusicCornerGIF'+s for s in ('Enabled','Asset','Size','Position95X','Position95Y')}<=options
        report=fields['Package']+'.album.display.status.v64'
        assert binary.read_bytes().count(report.encode()+b'\0')>=2
        check_signatures(blob,options|{report,'copyRingLevels:count:','_MPMediaItemPropertyBeatsPerMinute',
            'loadCover94:completion:','renderCover94','showCaption:','artworkScale:offset:','CCPMBarCanvas','copyBarInput:','updateBars:pulse:meter:','layoutBars:','CCPMAlbum','CCPMSpokes','CCPMMeter',fields['Package']+'.album.mixer.demand.cc.v1',
            fields['Package']+'.album.mrui.demand.cc.v1',config['NSPrincipalClass'],'CCPMusicPanel','CCPMPlayback',
            'com.saoqiang.controllcenter.musicplus.closing95','viewWillDisappear:','moduleSizeForOrientation:','moduleLayoutSizeForOrientation:','MRMediaRemoteSendCommand',
            'MRMediaRemoteSetElapsedTime','controlCenterWillPresent','controlCenterDidDismiss',
            'noteDrawing:expected:expanded:','beginPanelResize','endPanelResize','resumeProbeAt:','CCPMLocalWave','MRUWaveformController','MRUWaveformData','setCaptured:',fields['Package']+'.album.capture.status.v76','CCPMPanelSurface','cancelTransportTouches','startPress:','cancelPress:','command:event:','setDetached:','translateTrail:','scheduleVisibleCheck','checkVisibleEffects','checkVisibleClock',
            'restorePersonalAnimation','setOnHealthCheck:','CCPMIdleView','saoqiang','ccpm.idle.char.jump','ccpm.idle.opacity','ccpm.idle.scale',
            'ccpm.idle.inner.circle','ccpm.idle.outer','ccpm.idle.symbol','transform.translation.y',
            'CCPMInfoLine','CCPMLyrics','lyricAt:','enableLyrics:','requestLyrics:','bridgeLyricsFromSnapshot:now:',
            'ccpm.info.flow','ccpm.info.marquee','_MPMediaItemPropertyLyrics',bridge.decode(),bridge.decode()+'/changed',
            'CCPMBackgroundView','CCPMFramePump','AVAssetReader','AVAssetReaderTrackOutput','AVSampleBufferDisplayLayer','loadBackgroundForToken:','CCPMCornerView','loadCorner:compact:completion:','placeIn:modules:presented:empty:','showCaptureFrame96:elapsed:rate:','prepareFrames','showCorner:rate:','openingImage97','layout97:sheet:space:exclusion:','placeCorner97:hidden:','cornerCrop99InPanel:','musicClipShape99:expanded:',
            'CCPMButtonArt','updateIdle','toggleIdle:','setNumberOfTapsRequired:',
            'gestureRecognizer:shouldReceiveTouch:','setPersonalArt:animate:','applyTo:animate:',
            'loadToken:completion:','com.saoqiang.musicplus.gif','CCPMOutputs','CCPMSourceBadge','CCPMTransport','CCPMusicThemeProvider',
            'musicGeneration','musicImage:','musicPackage:','setPrioritizesVideoDevices:',
            'willTransitionToExpandedContentMode:','didTransitionToExpandedContentMode:',
            'preferredExpandedContentWidth','preferredExpandedContentHeight','showPlaying:expanded:',
            'com.saoqiang.controllcenter.musicplus.artwork','setShowsVolumeSlider:',
            'routePickerViewDidEndPresentingRoutes:','currentRoute',
            'CCPMTrack','CCPMMeteorCanvas','stepAt:levels:count:','copySpectrum:count:albumBars:',
            'commitSeek','abortScrub','setDelegate:',fields['Package']+'.settings-changed'},hidden,False)
        for symbol in (b'_OBJC_CLASS_$_AVRoutePickerView',b'_OBJC_CLASS_$_MPVolumeView'):
            assert blob.count(symbol+b'\0')>=2, symbol
        for blocked in (b'setCategory:withOptions:error:',b'setActive:withOptions:error:',b'AVPlayer',b'AVQueuePlayer',b'AVAudioPlayer',b'AVAudioEngine',b'AVSampleBufferAudioRenderer',b'ccbMusicDecorateOnLoss',b'copyRingLevels:count:bpm:elapsed:'):
            assert blocked not in blob
        icons={music/('SettingsIcon@'+n+'x.png') for n in ('2','3')}
        for asset in icons | {music/'Info.plist'}:
            assert asset.read_bytes()==(Path('MusicPlus/Resources')/asset.name).read_bytes()
        # Updates must leave the selected theme and third-party resources alone.
        icon_names={p.stem[len('ccpico_'):] for p in Path('Prefs/Resources').glob('ccpico_*.png') if not p.stem.endswith(('@2x','@3x'))}
        assert len(icon_names)==85
        panel_icons={bundle/f'ccpico_{n}{s}.png' for n in icon_names for s in ('','@2x','@3x')}
        for asset in panel_icons:
            assert asset.read_bytes()==(Path('Prefs/Resources')/asset.name).read_bytes()
        assert {f for f in lib.rglob('*.png')}==icons|{bundle/n for n in ('icon.png','icon@2x.png','icon@3x.png','HeaderBanner.png','HeaderBanner@2x.png','HeaderBanner@3x.png','AuthorCard.png','AuthorCard@2x.png','AuthorCard@3x.png')}|panel_icons
        assert not list((lib/'Application Support').rglob('*.*'))
        assert not list(lib.rglob('*.ca')) and not list(lib.rglob('*.caml'))
        assert {f.name for f in (root/'DEBIAN').iterdir()}=={'control'}
        for binaryPath in [binary,dylib]:
            content=binaryPath.read_bytes()
            for forbidden in ['LuuQuang','Lưu Quang','sbreload','killall','ldrestart']:
                assert forbidden.encode('utf-8') not in content
        assert len([p for p in lib.rglob('*') if p.is_file()])==23+len(panel_icons)
        assert not (bundle/'SpectrumPreview.plist').exists()
        settings=json.loads((bundle/'Settings.json').read_text())
        rootRows=settings["Root"][1]["rows"]
        assert [item["key"] for item in rootRows]==["MusicPlus","Layout","Stack","Video","Connectivity","Slider","Theme","Glow","ModuleGIF"]
        assert rootRows[-1]["title"]=="GIF GIF GIF" and rootRows[-1]["note"]=="Thêm GIF Vào Trung Tâm Điều Khiển"
        keys=set()
        for page,groups in settings.items():
            for group in groups:
                for row in group['rows']:
                    for field in [row,*row.get('children',[])]:
                        key=field['key']
                        assert 'icon' not in field and key not in keys
                        keys.add(key)
                        if field['kind']=='page': assert key in settings
                        if field['kind']=='choice': assert 0<=field['default']<len(field['values'])
                        if field['kind']=='number': assert field['min']<=field['default']<=field['max']
        assert settings["MusicPlus"][0]["rows"][4]["key"]=="MusicBackground"
        assert settings["MusicBackground"][0]["rows"][0]["children"][0]["kind"]=="musicBackground"
        selector=settings["MusicAlbum"][2]["rows"][1]
        assert selector["key"]=="ccbMusicRhythmBarStyle" and selector["default"]==0
        assert selector["values"]==["Chỉ hiện hạt","Hạt nhạc","Quỹ đạo 360°","Pháp trận trăng","Sen pha lê","Song ngư","Tinh vân xoắn","Cực quang","Cánh tinh tú","Quỹ đạo kép 360°","Quỹ đạo huyền ảo"]
        gate,*videoGroups=settings['Video']
        assert gate['rows']==[dict(kind='toggle',title='Công Tắc Tổng',key='ccbVideoMasterEnabled',default=False)]
        assert len(videoGroups)==51
        for slot,group in enumerate(videoGroups):
            switch,media=group['rows']
            assert switch['key']==f'ccbVideo{slot:02d}Enabled' and media['key']==f'ccbVideo{slot:02d}Asset'
            assert media['slot']==slot
        assert len(settings['Layout'][0]['rows'])==28 and len(settings['Layout'])==2
        assert [r['key'] for r in settings['Slider'][-1]['rows']]==['Focus','Radius','ccbHideModuleBackground']
        toggle=settings['Slider'][-1]['rows'][-1]
        assert toggle['title']=='Ẩn Nền Trung Tâm Điều Khiển'
        assert toggle['kind']=='toggle' and toggle['default'] is False
        assert b'ccbHideModuleBackground\0' in dylib.read_bytes()
        assert b'ccpm.cover.rotation93\0' in blob
        groups=settings['Connectivity']
        assert [g.get('split') for g in groups]==[None,False,True,True,None,True]
        assert groups[0]['rows'][0]['default'] is False
        assert groups[0]['rows'][0]['key']=='ccbConnectivitySplitEnabled'
        splitVideo=groups[-1]['rows'][0]
        assert splitVideo['key']=='ccbVideoSplitEnabled' and splitVideo['default'] is False
        assert splitVideo['title']=='Video Connectivity' and len(splitVideo['children'])==6
        assert videoGroups[48]['rows'][0]['title']=='Video CCVPN'
        for k,row in enumerate(splitVideo['children']):
            assert row['slot']==51+k and row['part112']==k and row['kind']=='video'
            assert row['key']==f'ccbVideo{51+k:02d}Asset' and row['default']==''
            assert row['title']==groups[3]['rows'][k]['title']
        selector=groups[1]['rows'][0]['children'][0]
        assert selector['kind']=='choice' and selector['key']=='ccbConnectivityLayoutMode'
        assert selector['default']==1 and selector['title']=='Kích thước'
        assert selector['values']==['2 × 3','4 × 1','1 × 3','3 × 1','3 × 2','3 × 3']
        assert groups[2]['rows'][0]['key']=='ccbConnectivitySplitOrder'
        assert groups[2]['rows'][0]['default']=='pcbwah'
        assert len(groups[3]['rows'])==6
        expected=['Airplane','Cellular','Bluetooth','WiFi','AirDrop','Hotspot']
        for i,item in enumerate(groups[3]['rows']):
            assert item['key']=='ccbConnectivitySize'+expected[i]
            assert item['default']==1 and item['values']==['Tắt','1 × 1','2 × 1'] and item['kind']=='size'
            assert item['title']==groups[4]['rows'][1]['children'][i]['title']
        assert settings['Radius'][0]['rows'][0]['default'] is False
        assert fields['Depends'].split(', ')==['mobilesubstrate','firmware (>= 15.0)','com.opa334.ccsupport','preferenceloader']
        assert not any(path.is_symlink() for path in root.rglob('*'))
        assert len([x for x in root.rglob('*') if x.is_file()])==24+len(panel_icons)
        assert set(plistlib.loads(dylib.with_suffix('.plist').read_bytes())['Filter']['Executables'])=={'SpringBoard','MediaRemoteUI'}
        assert Path('Common/Options.h').read_text()==runpy.run_path('Tools/options.py')['generate']()
        print('PASS',arch,fields['Name'],fields['Version'],fields['Package'],len(keys),'rows, 10 signed slices')
if __name__=='__main__':
    verify(sys.argv[1])
