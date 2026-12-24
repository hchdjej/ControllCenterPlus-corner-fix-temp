"""Adapt the production UIView implementation to GNU libobjc's legacy ABI.
Uses Tint35's small view hierarchy and injects package/image providers.
"""
from pathlib import Path
s=Path('src/Runtime/SliderTheme.m').read_text().replace('#import "SliderTheme.h"','')
a=s.index('@implementation CCPLevelArtwork {')
b=s.index('- (instancetype)initWithFrame:',a)
ivars=s[a:b].split(' {',1)[1].replace('__weak ','')
s=s[:a]+'@implementation CCPLevelArtwork\n'+s[b:]
s=s.replace('p[CCTheme]', 'p').replace('@[@"activeGlyphView",@"glyphContainerView",@"glyphView",@"inactiveGlyphView"]','keys()')
Path('subject.inc').write_text('@interface CCPLevelArtwork : UIView {'+ivars+'\n@end\n'+s)
mock=Path('src/Tests/Tint35/mocks.h').read_text().split('static id CCField(')[0]
mock=mock.replace('CLASS(UIImageView,UIView)','')
Path('mocks.inc').write_text(mock)

# Exercise the production getter, including stale associated state.
theme=Path('src/Runtime/Themes.m').read_text()
fn=theme[theme.index('NSString *CCLevelPackageState('):theme.index('BOOL CCLevelThemePackage(')]
Path('state.inc').write_text(fn)
