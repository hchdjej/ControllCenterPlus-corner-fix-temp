"""Use GNU Objective-C doubles to exercise the split glow and motion tint.
Optional argument: extracted source of 119, to reproduce both errors first.
"""
import os
from pathlib import Path
import subprocess
import sys
import tempfile

src = Path(__file__).resolve().parents[1]
gcc = Path(os.environ.get('OBJC_GCC_DIR') or Path(subprocess.check_output(
    ['gcc', '-print-libgcc-file-name'], text=True).strip()).parent)

def check(folder, baseline):
    motion = (folder / 'Runtime/SplitMotion.m').read_text()
    glow = (folder / 'Runtime/GlowContent111.h').read_text()
    module = (folder / 'Runtime/ModuleGlow.m').read_text()
    assert '_panel.backgroundColor=material();' in motion
    assert 'tile.backgroundColor=_panel.backgroundColor;' in motion
    assert 'registerHost(next,part,changed,resume,YES);' in module
    assert 'following111()?localTarget111(host,value):value' in module
    # Use the production implementations. The host runtime has no ARC.
    glow = glow[glow.index('@interface CCPGlowContent111'):].replace('__weak ', '')
    material = motion[motion.index('static UIColor *material(void)'):motion.index('@implementation CCPExpandedFace')]
    support = (src / 'Tests/Refresh54.m').read_text().split('@interface NSMutableArray(Refresh)')[0]
    code = support + r'''
#include "GlowSync111.h"
#include "ConnectionMotion.h"
@interface NSMapTable<K,V>:NSObject { id keys[16],values[16]; int count; }
+(instancetype)weakToStrongObjectsMapTable;
-(id)objectForKey:(id)k;
-(void)setObject:(id)v forKey:(id)k;
@end
@implementation NSMapTable
+(instancetype)weakToStrongObjectsMapTable {return [self new];}
-(id)objectForKey:(id)k {
    for(int i=0;i<count;i++) if(keys[i]==k) return values[i];
    return nil;
}
-(void)setObject:(id)v forKey:(id)k {
    assert(count<16); keys[count]=k;values[count++]=v;
}
@end
@interface CCPConnectionTile(Symbol)
-(UIView *)compactSymbol;
@end
@implementation CCPConnectionTile(Symbol)
-(UIView *)compactSymbol {return self.subviews.lastObject;}
@end
typedef struct {double m11,m12,m21,m22;} CATransform3D;
#define CATransform3DIsAffine(t) YES
static CALayer *hiddenLayer;
@interface CALayer(Glow)
-(BOOL)hidden;
-(NSArray *)sublayers;
-(CATransform3D)transform;
@end
@implementation CALayer(Glow)
-(BOOL)hidden {return self==hiddenLayer;}
-(NSArray *)sublayers {
    NSMutableArray *layers=[NSMutableArray array];
    if(leaf) [layers addObject:leaf];
    return layers;
}
-(CATransform3D)transform {return (CATransform3D){1,0,0,1};}
@end
static BOOL hide,solid;
static double tintWhite,tintAlpha;
static id CCActive(void) {return @"active";}
static BOOL CCFlag(id p,NSString *key) {
    assert([p isEqual:@"active"] && [key isEqual:@"ccbHideModuleBackground"]);
    return hide;
}
static BOOL UIAccessibilityIsReduceTransparencyEnabled(void) {return solid;}
@interface UIColor(Material)
+(UIColor *)clearColor;
+(UIColor *)colorWithWhite:(double)white alpha:(double)alpha;
@end
@implementation UIColor(Material)
+(UIColor *)clearColor {tintWhite=tintAlpha=0;return [self new];}
+(UIColor *)colorWithWhite:(double)white alpha:(double)alpha {
    tintWhite=white;tintAlpha=alpha;return [self new];
}
@end
''' + glow + material + r'''
int main(void) {
    int late=0, black=0;
    for (int k=0;k<6;k++) {
        CCPConnectionTile *part=[CCPConnectionTile new];
        UIImageView *symbol=[UIImageView new];[part add:symbol];
        symbol.layer.opacity=.25;
        bindContent111(part,YES);
        assert(localTarget111(part,.8)==.25);
        // The real themed icon now belongs to a sibling. Rebind the same
        // host with a hidden fallback while pulling and then reversing.
        symbol.hidden=YES;hiddenLayer=symbol.layer;
        bindContent111(part,YES);
        for (int step=0;step<=240;step++) {
            double cap=G111Ramp(1-abs(step-120)/120.);
            double actual=localTarget111(part,cap);
            assert(actual>=0 && actual<=cap);
            if (actual!=cap) {assert(actual==0);late++;}
        }
        CALayer *clip=[CALayer layer];clip.name=@"CCPModuleGIFClip";
        [part.layer addSublayer:clip];clip.opacity=.375;
        bindContent111(part,YES);
        assert(localTarget111(part,.8)==.375);
        clip.opacity=0;assert(localTarget111(part,.8)==0);
        [clip removeFromSuperlayer];
        hiddenLayer=nil;symbol.hidden=NO;
        bindContent111(part,YES);
        assert(localTarget111(part,.8)==.25);
    }
    UIView *ordinary=[CCUIButtonModuleView new];
    UIImageView *image=[UIImageView new];[ordinary add:image];
    hiddenLayer=image.layer;image.hidden=YES;
    bindContent111(ordinary,YES);
    assert(localTarget111(ordinary,1)==0);
    for (int flags=0;flags<4;flags++) {
        hide=flags&1;solid=!!(flags&2);
        tintWhite=tintAlpha=-1;
        assert(material()!=nil);
        if (hide && tintAlpha!=0) black++;
        else if (hide) assert(tintWhite==0);
        else assert(tintWhite==(solid?.069:0) && tintAlpha==(solid?1:.53));
    }
    printf("v%d: missed glow samples %d / 1446, unwanted dark tints %d / 2. Stock, GIF, ordinary controls and normal material OK.\n",
           BASELINE?119:120,late,black);
    if (BASELINE) assert(late>0 && black==2);
    else assert(!late && !black);
}
'''
    with tempfile.TemporaryDirectory() as tmp:
        directory = Path(tmp)
        (directory / 'src').symlink_to(src, target_is_directory=True)
        (directory / 'check.m').write_text(code)
        subprocess.run([os.environ.get('CC_OBJC','clang'),'--ld-path=/usr/bin/ld',
            '-O2','-fobjc-runtime=gcc','-fconstant-string-class=NSString','-Werror',
            '-DBASELINE='+str(int(baseline)),'-I.', '-I'+str(folder/'Common'),
            '-idirafter',str(gcc/'include'),'check.m',str(gcc/'libobjc.a'),
            '-lm','-o','check'],cwd=tmp,check=True)
        subprocess.run(['./check'],cwd=tmp,check=True,timeout=10)

if not __debug__ or len(sys.argv)>2:
    raise SystemExit('python3 -B Tests/connection120.py [path/to/src119]')
if len(sys.argv)==2:
    check(Path(sys.argv[1]).resolve(),True)
check(src,False)
