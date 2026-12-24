"""Check the native wiring around the release116.c policy without loading UIKit."""
from pathlib import Path
runtime=Path('Runtime/VideoBackdrop.m').read_text()
driver=Path('Runtime/GlowOverlay.m').read_text()
def block(start,end):
    pos=runtime.index(start)
    return runtime[pos:runtime.index(end,pos+len(start))]
assert 'CCVSystemExit116(owner,p,interactive);' in driver
assert 'CCVSystemReturn116(owner);' in driver
assert driver.index('if (!entering) CCVSystemBegin116(owner,interactive);') < driver.index('id result=original(owner,cmd,animated,interactive);')
assert 'notifyWhenInteractionChangesUsingBlock:' in runtime
assert 'ticket!=flow.generation' in runtime
assert 'cover.alpha=' not in runtime and 'cover.alpha =' not in runtime
observe=block('- (void)observeDismissal:(UIView *)view {','- (void)dismissal:')
for side in ['YES','NO']:
    assert 'CCPSystemDismissPan116(currentController,'+side+')' in observe
assert 'removeTarget:self action:@selector(dismissal:)' in observe
assert 'panGestureRecognizer]==pan' in observe and '[_pans containsObject:(UIPanGestureRecognizer *)g]' in observe
assert 'addGestureRecognizer:' not in runtime and 'dispatch_sync(' not in runtime
assert 'cover.userInteractionEnabled=NO' in runtime
hide=block('static void finishHidden(void) {','static BOOL startSplit113(')
assert hide.index('if (!CCVMoveTo(&flow,CCVHidden)) return;') < hide.index('clearAll();')
assert 'panelExit=(CCVPanel117){0}' in hide
assert 'CCPanelWrite(' not in hide and 'publishHealth116(health)' in hide
assert 'dispatch_async(statusQueue116(),^{CCPanelWrite(status);});' in runtime
clear=block('static void clearAll(void) {','static void schedule(void) {')
assert clear.index('[stream stop]') < clear.index('[surfaces[i] detach]')
assert 'if (flow.phase!=CCVHidden) [_video flushAndRemoveImage]' in runtime
assert 'if (slot && layer.opacity!=opacity)' in runtime
assert 'CCVFrame117(&panelExit,flow.phase' in runtime
assert 'CCVArm117(&panelExit,flow.phase,nativeSheet || expandedSlot)' in runtime
assert 'if (before.phase==G57Leaving)\n            CCVSystemExit116' in driver
assert 'if (opening || !choice[0] || nativeSheet || expandedSlot || !panelExit.tracking' in runtime
assert 'if (mode!=CCVTintToggle)' in runtime
tint=Path('Runtime/VideoTintView.m').read_text()
assert 'if (slot==1 || !video' in tint and 'selectedStateBackgroundView' not in tint
assert 'CCVExitSample116(' not in runtime
print('PASS 117: single wallpaper writer, gated gestures, early release, cleanup, no white Connectivity overlay')
