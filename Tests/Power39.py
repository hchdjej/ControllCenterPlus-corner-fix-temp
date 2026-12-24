"""Generate a GNU Objective-C test of the actual low-power handler.
Use direct mock calls for Apple objc_msgSend, a synchronous test clock
and an explicit list for delayed callbacks. Never invoke real power APIs.
"""
from pathlib import Path
s=Path('src/Runtime/PowerSync.m').read_text()
assert s.count("powerTapOriginal(vc,cmd,sender);")==1
assert s.count('[service setPowerMode:')==1 and '[service setPowerMode:0 ' in s
assert 'sendActions' not in s and 'addGestureRecognizer:' not in s
assert 'HOOK(cls,"buttonTapped:forEvent:",\'v\',powerEvent);' in s
assert 'HOOK("CCUIToggleViewController","buttonTapped:forEvent:",\'v\',toggleEvent);' in s
assert 'buttonTapped:forEvent:' in Path('src/Runtime/Entry.m').read_text()
assert 'setLowPowerMode:' not in s and 'addTarget:' not in s and 'NSTimer' not in s
assert 'NSProcessInfoPowerStateDidChangeNotification' in s
v=Path('src/Runtime/VideoBackdrop.m').read_text()
assert 'CCVRefreshPowerTint();' in v and 'CCVBatchDiscard(batch,wait,target)' in v
assert 'if (!power && [target isKindOfClass:UIControl.class])' in Path('src/Runtime/VideoTintView.m').read_text()
s=s[s.index('@protocol CCPModeService'):s.index('void CCPInstallPowerSync(')]
s=s.replace('__weak ','').replace('NSThread.isMainThread','onMain')
s=s.replace('((BOOL(*)(id,SEL))objc_msgSend)(vc,@selector(isSelected))','[vc isSelected]')
s=s.replace('((void(*)(id,SEL,BOOL))objc_msgSend)(vc,@selector(setSelected:),system)','[vc setSelected:system]')
s=s.replace('CACurrentMediaTime()', 'mockTime')
s=s.replace('CCField(vc,@"module")','[(CCUIToggleViewController *)vc module]')
start=s.index('    dispatch_after(')
end=s.index('\n}',start)
s=s[:start]+'''    assert(count<64);
    pending[count++]=(Pending){ticket,step,mockTime+delayMS[step]*.001};'''+s[end:]
entry=Path("src/Runtime/Entry.m").read_text()
hook=entry[entry.index('static BOOL hasArgument('):entry.index('void CCVisit(')]
Path('power.inc').write_text(hook+s)
