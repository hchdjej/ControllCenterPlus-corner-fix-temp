"""Exercise the production state reader and observer with mock iOS controls.
Only the synchronous focus traversal is unrolled into an immediate child loop.
"""
from pathlib import Path
from tempfile import TemporaryDirectory
import os, subprocess as sp
s=Path('Runtime/ModuleGIFRuntime.m').read_text()
state=s[s.index('static BOOL toggleState('):s.index('static void attachButton(')]
state=state.replace('__block BOOL','BOOL').replace('CCVisit(button,5,^(UIView *v) {','for (UIView *v in button.subviews) {').replace('        });','        }')
observer=s[s.index('void CCPGIFObserve('):s.index('// The clip is a plain layer')]
observe=s[s.index('static BOOL observing('):s.index('static BOOL buttonLoadQueued;')]
mock=Path('Tests/Tint35/mocks.h').read_text()
preamble=r'''
#include "src/Common/ModuleGIFPolicy.h"
@implementation UIView(UIKitSelection)
-(BOOL)isSelected{return self.selected;}
@end
static CCGIFMask activeSlots,onVariants,offVariants,badgeOn,badgeOff;
static int changes;
static void queueSelection(void){changes++;}
'''
tests=r'''
int main(void){
    UIView *button=[CCUIButtonModuleView new];
    ModuleSignals *owner=[ModuleSignals new]; button.owner=owner;
    assert(!toggleState(button,13));
    CCPGIFObserve(13,YES);
    assert(activeSlots==0 && changes==0);
    onVariants=offVariants=CCGIFBit(13);
    for(int i=0;i<10000;i++){
        BOOL dark=(i%2==0);
        button.selected=dark;
        BOOL actual=toggleState(button,13);
        assert(actual==dark);
        CCPGIFObserve(13,actual);
        CCPGIFObserve(13,actual);
        assert(changes==i+1);
        assert(CCGIFMode(13,!!(activeSlots&CCGIFBit(13)),true,true)==(dark?1:2));
        assert(CCGIFMode(13,actual,true,false)==(dark?1:0));
        assert(CCGIFMode(13,actual,false,true)==(dark?0:2));
        assert(CCGIFMode(13,actual,false,false)==0);
    }
    onVariants=offVariants=0;badgeOn=badgeOff=CCGIFBit(13);
    for (int i=0;i<2000;i++) {
        button.selected=i%2;CCPGIFObserve(13,toggleState(button,13));
        int side=CCGIFRightMode(13,!!(activeSlots&CCGIFBit(13)),true,true);
        assert(side==(i%2?4:5));
        assert(CCGIFMode(13,!!(activeSlots&CCGIFBit(13)),false,false)==0);
    }
    button.selected=NO;
    puts("PASS 2000 Dark Mode changes with only right-side variants enabled.");
    owner.selected=YES;assert(toggleState(button,13));owner.selected=NO;
    button.accessibilityTraits=UIAccessibilityTraitSelected;
    assert(toggleState(button,13));button.accessibilityTraits=0;
    for(int slot=8;slot<64;slot++){
        if(!CCGIFStateful(slot)) continue;
        button.selected=NO;mockSaving=NO;assert(!toggleState(button,slot));
        button.selected=YES;mockSaving=slot==15;assert(toggleState(button,slot));
    }
    button.selected=NO;mockSaving=NO;
    int signals[][2]={{16,9},{17,10},{8,11},{20,13},{22,13},{11,14}};
    for(int i=0;i<6;i++){
        owner->state=signals[i][1];assert(toggleState(button,signals[i][0]));
        owner->state=0;assert(!toggleState(button,signals[i][0]));
    }
    UIView *group=[UIView new],*activity=[FCUIActivityControl new];
    [group add:activity];activity.selected=YES;
    assert(toggleState(group,12));activity.selected=NO;assert(!toggleState(group,12));
    assert(!readFlag(owner,@"isEnabled",YES));
    owner->state=1;assert(readFlag(owner,@"isEnabled",NO));
    assert(readFlag(nil,@"isEnabled",YES));
    puts("PASS 10000 Dark Mode changes with duplicate notifications, all GIF fallbacks, selected traits, module signals, Focus and power state.");
}
'''
with TemporaryDirectory() as tmp:
    root=Path(tmp)
    (root/'src').symlink_to(Path.cwd())
    path=root/'selectors.m'
    path.write_text(mock+preamble+observe+observer+state+tests)
    exe=root/'selectors'
    inc=os.getenv('OBJC_INCLUDE') or sp.check_output(['gcc','-print-file-name=include'],text=True).strip()
    lib=os.getenv('OBJC_LIB') or sp.check_output(['gcc','-print-file-name=libobjc.so'],text=True).strip()
    sp.run([os.getenv('CC_OBJC','clang'),'--ld-path=/usr/bin/ld','-std=gnu11','-O1','-fobjc-runtime=gcc','-fconstant-string-class=NSString','-Werror','-Wno-shadow-ivar','-I'+str(root),'-I'+inc,str(path),'-o',str(exe),lib,'-Wl,-rpath,'+str(Path(lib).parent),'-lm'],check=True)
    sp.run([exe],check=True)
