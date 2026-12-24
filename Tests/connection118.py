"""Wiring checks for the production animation and surface lifecycle."""
from pathlib import Path
def read(f): return Path('Runtime',f+'.m').read_text()
source,motion,split=map(read,('VideoBackdrop','SplitMotion','Split'))
assert 'if (videoGeometryChanged) CCVConnectionChanged()' in split
assert split.index('CCVConnectionLanded118(host);') < split.index('CCPGlowLanding();',split.index('CCVConnectionLanded118(host);'))
assert 'CCPSplitGlowTiles(tile)' in source and 'maskConnection118(s,compactParts)' in source
clip=source[source.index('static void maskConnection118'):source.index('void CCVConnectionLanded118')]
assert 'CGPathAddRoundedRect' in clip and 'base.mask==s.connectionMask' in clip
assert 'part.hidden' in clip and 'convertRect:part.layer.bounds toLayer:base' in clip
copy=source[source.index('@interface CCVConnectionCopy'):source.index('static NSMutableArray<CCVSurface *> *moreActivities')]
assert not any(x in copy for x in ('AVAssetReader','AVPlayer','dispatch_sync','imageWithContentsOfFile','snapshotView','CADisplayLink'))
assert 'if (panel && panel!=connectionPanel118) return;' in copy
assert 'streams[copy.key]==stream' in copy and 'connectionSample118' in copy
assert 'deliverConnection118(self,sample)' in source
assert 'self.connectionSample118=nil;' in source
assert 'if (_panel) CCVEndConnection118(_panel);' in motion
assert motion.index('[window addSubview:_canvas];')<motion.index('[self prepareMedia118:tiles area:group]')
assert motion.count('clock:clock span:travelSpan samples:a]')==2
assert 'track(layer,@"position",clock,span' in motion and 'track(layer,@"transform",clock,span' in motion
assert 'CCVConnectionFit118(' in motion
assert 'CCVBeginConnection118(_panel)' in motion
assert 'CCVConnectionCopy118(_panel,_panel,k)' in motion
assert 'CCVConnectionCopy118(_panel,strip,-1)' in motion
assert 'if (slot==1 || !video' in read('VideoTintView')
print('PASS 118: transition registration, frame sharing, cutouts, cleanup, retained native icon colors')
