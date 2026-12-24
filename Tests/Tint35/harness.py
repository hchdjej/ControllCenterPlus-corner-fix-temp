"""Exercise the production methods on mock UIKit objects using GNU libobjc.
Move ivars to interfaces and synthesize properties for the legacy compiler ABI.
Does not simulate iOS rendering, ARC lifetimes, private selectors or touch delivery.
"""
from pathlib import Path
s=Path('src/Runtime/VideoTintView.m').read_text().split('// No reader')[1]
s='// No reader'+s
s=s.replace('@interface CCVMark : NSObject','@interface CCVMark : NSObject { UIView *_target,*_muted;CALayer *_white,*_blank;BOOL _ready,_expanded; }').replace('@implementation CCVMark','@implementation CCVMark\n@synthesize target=_target, muted=_muted,white=_white,blank=_blank,ready=_ready,expanded=_expanded;').replace('nonatomic,weak','nonatomic,assign').replace('nonatomic,strong','nonatomic,assign')
s=s[:s.index('@implementation CCVTileTint {')]+'@implementation CCVTileTint\n'+s[s.index('- (void)clear {',s.index('@implementation CCVTileTint {')):]
s=s.replace('_marks[i]','[_marks at:i]').replace('_marks.lastObject.expanded','((CCVMark *)_marks.lastObject).expanded')
Path('subject.inc').write_text(s)
v=Path('src/Runtime/VideoBackdrop.m').read_text()
a=v.index('- (void)dim:', v.index('@implementation CCVSurface'))
b=v.index('- (void)bind:',a)
w=Path('src/Runtime/WideTrack.m').read_text()
c=w.index('- (void)tintMovie:',w.index('@implementation ControllCenterPlusHorizontalFill'))
d=w.index('- (void)showAmount:',c)
Path('slider.inc').write_text('''#include "src/Common/VideoGeometry.h"
#include "src/Common/VolumeVisual.h"
@interface Slider:NSObject {
    @public UIView *_dimmed; CGFloat _appliedAlpha,_savedAlpha;
    CALayer *_amount,*_backdrop,*_base,*_meter; UIView *_meterFill; BOOL _meterExpanded;
}
@end
@implementation Slider
'''+v[a:b]+w[c:d]+'@end\n')
