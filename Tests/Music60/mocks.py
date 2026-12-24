"""Compile the production transport buttons against lightweight UI doubles."""
from pathlib import Path
m=Path('src/Tests/Tint35/mocks.h').read_text().split('static id CCField(')[0]
m=m.replace('CLASS(UIImageView,UIView)','')
v=Path('src/Tests/Slider36/tests.m').read_text()
m+=v[v.index('#define NSException'):v.index('@interface Track:')]
m=m.replace('assert(host.subviews.count==1);[host.subviews removeAllObjects];','assert(host.subviews.lastObject==self);[host.subviews removeLastObject];')
Path('mocks.inc').write_text(m)
source=Path('src/MusicPlus/CCPMTransport.m').read_text()
start=source.index('@implementation CCPMTransport {')
end=source.index('- (instancetype)initWithFrame:',start)
ivars=source[start:end].split('{',1)[1]
protocol=Path('src/Common/MusicTheme.h').read_text().split('@protocol CCPMThemeProvider')[1]
code='@protocol CCPMThemeProvider'+protocol+'\n'+source[source.index('@protocol CCPMPackageDrawing'):start]
code+='@interface CCPMTransport : UIControl {'+ivars+'\n@end\n@implementation CCPMTransport\n'+source[end:]
Path('subject.inc').write_text(code)
