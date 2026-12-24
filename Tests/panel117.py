"""Build a GNU Objective-C test that runs actual panel callbacks with mock views.
Call from an empty temporary directory with a src symlink to the release root.
"""
from pathlib import Path
s=Path('src/Runtime/VideoBackdrop.m').read_text()
def extract(a,b):
    start=s.index(a)
    return s[start:s.index(b,start)]
Path('panel.inc').write_text(extract('static void updatePanel(BOOL returning) {','static void renderSample(')+
    extract('void CCVSystemExit116(UIViewController','static void clearAll(void) {')+
    extract('void CCVProgressChanged(UIViewController','static void transitionCover('))
