"""Run the glow entry and exit callbacks from SRC 122 on GNU ObjC layer doubles.
Optionally supply extracted 120 and 121 trees to reproduce both regressions.
No UIKit or phone rendering is simulated by this host test.
"""
import os
from pathlib import Path
import subprocess
import sys
import tempfile

root=Path(__file__).resolve().parents[1]
gcc=Path(os.environ.get('OBJC_GCC_DIR') or Path(subprocess.check_output(
    ['gcc','-print-libgcc-file-name'],text=True).strip()).parent)
def portion(s,a,b):
    start=s.index(a)
    return s[start:s.index(b,start)]
def harness(src,old=False,base121=False):
    module=(src/'Runtime/ModuleGlow.m').read_text()
    drv=(src/'Runtime/GlowOverlay.m').read_text()
    content=(src/'Runtime/GlowContent111.h').read_text()
    # Reuse the 120 view, split and GIF doubles. In this test the mock mask
    # field holds an optional, separate CA presentation snapshot.
    base=(root/'Tests/Tint35/mocks.h').read_text()
    assert 'presentationLayer{return nil;}' in base
    code=base.replace('presentationLayer{return nil;}','presentationLayer{return self.mask;}')
    code+=portion((root/'Tests/Refresh54.m').read_text(),'#define CCPSplitOrder','@interface NSMutableArray(Refresh)')
    code+=portion((root/'Tests/connection120.py').read_text(),'#include "GlowSync111.h"','static BOOL hide,solid;')
    code+=content[content.index('@interface CCPGlowContent111'):]
    code+=r"""
#include "GlowCell56.h"
#define NSHashTable NSMutableArray
#define NSRunLoopCommonModes nil
#define CCPTransitionRate114(a,b,c) ((void)0)
#define CCPMusicProgress95(a,b) ((void)0)
#define CCVSystemReturn116(a) ((void)0)
#define CCGSetThermal(v,b,t) ((void)0)
#define CCVSystemExit116(a,b,c) ((void)0)
#define checkReturn(x) ((void)0)
#define CACurrentMediaTime() now121
static double now121; static int writes; static BOOL interactiveClose;
static int refreshes,activeLinks,maxLinks;
@interface CADisplayLink:NSObject
+(id)displayLinkWithTarget:(id)x selector:(SEL)cmd;
-(void)addToRunLoop:(id)loop forMode:(id)mode;
-(void)invalidate;
@end
@implementation CADisplayLink
+(id)displayLinkWithTarget:(id)x selector:(SEL)cmd { return [self new]; }
-(void)addToRunLoop:(id)loop forMode:(id)mode {activeLinks++;if (activeLinks>maxLinks) maxLinks=activeLinks;}
-(void)invalidate {assert(activeLinks==1);activeLinks--;}
@end
@interface NSRunLoop:NSObject
+(id)mainRunLoop;
@end
@implementation NSRunLoop
+(id)mainRunLoop {return nil;}
@end
@interface CATransaction:NSObject
+(void)begin; +(void)setDisableActions:(BOOL)b; +(void)commit;
@end
@implementation CATransaction
+(void)begin {} +(void)setDisableActions:(BOOL)b {} +(void)commit {}
@end
@interface UIViewController(Coordinator)
-(UIViewController *)transitionCoordinator;
-(BOOL)isInteractive;
@end
@implementation UIViewController(Coordinator)
-(UIViewController *)transitionCoordinator {return self;}
-(BOOL)isInteractive {return interactiveClose;}
@end
#define CCPGlowObserveWindows(b) ((void)0)
#define CCGRemove(v) do {(v).alpha=0;} while(0)
@interface UIViewController(Open)
-(UIView *)viewIfLoaded;
@end
@implementation UIViewController(Open)
-(UIView *)viewIfLoaded {return self;}
@end
static UIViewController *driver;
static G57Motion motion;
static G58Pull pull;
static unsigned sampleSerial,recoveryTicket,generation;
static Class stateClass;
static id token;
static double fraction;
static BOOL touch;
static void stateOriginal(id owner,SEL cmd,id state,id completion) {}
static void CCGSetPresentation(UIView *host,double value,double duration) {
    assert(isfinite(value) && value>=0 && value<=1);
    writes++;host.alpha=value; // test output slot, independent of layer opacity
}
"""
    if not old:
        code+=portion(drv,('BOOL CCPGlowTracksOpen121(' if base121 else 'static double fraction122='), 'static void resetDriver(')
    code+=portion(module,'static __weak UIViewController *panel;', 'void CCPGlowThermal(')
    # Keep the real driver update, replacing only Apple's message ABI.
    state=portion(drv,'static void state(', 'static id beginTransition(')
    state=portion(state,'static void state(', '        double p=')+"""
        double p=fraction;
        BOOL interactive=touch;
"""+state[state.index('        if (isfinite(p)'):]
    code+=state
    code+=portion(drv,'static void resetDriver(', 'void CCPGlowPrepareDriver(')
    if not old and not base121:
        code+=portion(module,'static BOOL changed122;', 'static void refreshGlows(')
    code+=r"""
void CCPGlowClosing(UIViewController *owner);
static BOOL installNow;
static UIView *single,*wide,*split,*glyph,*content,*symbol;
static CALayer *clip;
static BOOL enabled(void) {return watching && !expanded && !suspended;}
static void refreshGlows(BOOL resume) {
    refreshes++;
    if (!installNow) return;
    lastWindow=panel.window;
    if (!mounted.count) {
        [mounted addObject:single];[mounted addObject:wide];[mounted addObject:split];
    }
    bindContent111(single,YES);bindContent111(wide,NO);bindContent111(split,YES);
    applyGlows(0);follow111();
}
static void CCPGlowLayout(void) {if(installNow)refreshGlows(NO);}
static void adoptPanel(UIViewController *ctrl) {panel=ctrl;watching=YES;usingGrid=NO;edge=1;}
CLASS(CCUIContentModuleContentContainerView,UIView)
"""
    code+=portion(module,'void CCPGlowFirstLayout(', 'void CCPGlowLanding(')
    code+=portion(module,'void CCPGlowOpening(', 'void CCPGlowWillClose111(')
    code+=portion(module,'void CCPGlowWillClose111(', 'void CCPGlowProgress(')
    code+=portion(module,'static void clearGlows(', 'static void interruptGlows(')
    code+=portion(module,'void CCPGlowDismiss(', 'void CCPGlowVisibility(')
    code+=portion(module,'void CCPGlowProgress(', 'void CCPGlowDismiss(')
    code+=r"""
static UIViewController *o,*other;
static void tick(double dt) {
    now121+=dt;
    if(clock111) [CCPGlowSampler111 sample:clock111];
}
static void progress(double v,BOOL interactive) {
    fraction=v;touch=interactive;
    state(o,NULL,o,nil);
}
static void start(BOOL install) {
    stop111();mounted=[NSMutableArray array];panel=nil;
    windowLost=expanded=suspended=closing111=NO;
    watching=NO;installNow=install;
    resetDriver(o,G57Begin(true,true));pull.finger=pull.descending=true;
    CCPGlowOpening(o,YES,0);
}
static void dark(void) {
    assert(!single.alpha && !wide.alpha && !split.alpha);
}
static void lit(void) {
    // The existing renderer treats opacity <= .001 (less than one
    // 8-bit level) as invisible. Assert that cutoff as well.
    double w=content.layer.opacity<=.001?0:content.layer.opacity;
    assert(single.alpha==glyph.layer.opacity && wide.alpha==w && split.alpha==1);
}
int main(void) {
    setbuf(stdout,NULL);
    o=[UIViewController new];other=[UIViewController new];stateClass=UIViewController.class;
    single=[CCUIButtonModuleView new];glyph=[UIImageView new];[single add:glyph];
    wide=[UIView new];content=[CCUIContentModuleContentContainerView new];[wide add:content];
    split=[CCPConnectionTile new];symbol=[UIImageView new];symbol.hidden=YES;[split add:symbol];
    hiddenLayer=symbol.layer;
    single.window=wide.window=split.window=o;
    [o add:single];[o add:wide];[o add:split];
"""
    if not old: code+=(root/'Tests/swipe122.m').read_text()
    code+=r"""
    int count=0,missed=0;
    // A direct 0 -> 1 or .15 -> 1 followed by a long wait for didAppear.
    // The oracle is the visible glyph/content, independent of G111Ramp.
    for (int rate=60;rate<=120;rate+=30) for (int kind=0;kind<4;kind++) {
        single.layer.mask=wide.layer.mask=split.layer.mask=nil;
        start(YES);
        if (kind&1) progress(.15,YES);
        progress(1,kind&2?YES:NO);
        tick(1./rate);dark();
        single.layer.mask=[CALayer layer];wide.layer.mask=[CALayer layer];split.layer.mask=[CALayer layer];
        glyph.layer.opacity=.25;content.layer.opacity=.5;
        for(int frame=0;frame<rate;frame++) {
            if (frame==2) glyph.layer.opacity=content.layer.opacity=1;
            tick(1./rate);
            count++;
            if (single.alpha!=glyph.layer.opacity || wide.alpha!=content.layer.opacity || split.alpha!=1) missed++;
        }
        assert(!clock111 && !activeLinks);
        CCPGlowSetCeiling(o,1,YES);lit();
    }
    printf("v%d fast-entry checks: %d/%d samples missed at 60/90/120 Hz (model).\n",OLD?120:(BASE121?121:122),missed,count);
    if (OLD) {assert(missed==count);return 0;}
    assert(!missed);
    if(BASE121)return 0;
    // A real endpoint callback must wake an expired clock, even if it
    // does not change the old cap. Keep an inactive or hidden panel dark.
    start(YES);o.hidden=YES;tick(.4);dark();assert(!clock111);
    o.hidden=NO;progress(1,NO);assert(clock111);tick(.01);lit();
    // A sealed close must stay hidden despite late progress. Reopen with
    // no intermediate callback, both before and after a late first layout.
    for(int cycle=0;cycle<500;cycle++) {
        start(cycle%2);
        if(!installNow) {installNow=YES;CCPGlowFirstLayout(o);}
        if(cycle%3) progress(.15,YES);
        if(cycle%5) progress(1,NO);
        tick(1./120);lit();
        resetDriver(o,(G57Motion){G57Sealed,0,false,false});
        progress(.85,YES);tick(.01);dark();assert(!activeLinks);
    }
    puts("PASS 500 close/reopen cycles, delayed endpoint, hidden window and idle clock");
    // Delayed mount, unrelated owner, hidden and zero-size presentation.
    start(NO);progress(.15,YES);
    CCPGlowFirstLayout(other);assert(firstLayout && !mounted.count);
    CCPGlowFirstLayout(o);assert(firstLayout && !mounted.count);
    installNow=YES;CCPGlowFirstLayout(o);assert(mounted.count==3);
    single.layer.mask.opacity=0;wide.layer.mask.bounds=CGRectMake(0,0,0,0);split.hidden=YES;
    tick(.01);dark();
    single.layer.mask.opacity=.125;wide.layer.mask.bounds=CGRectMake(0,0,200,90);split.hidden=NO;
    tick(.01);lit(); // CA already applies .125, do not square it
    single.window=other;tick(.01);assert(!single.alpha);single.window=o;
    hiddenLayer=glyph.layer;tick(.01);assert(!single.alpha && wide.alpha==1);
    hiddenLayer=symbol.layer;tick(.01);lit();
    // The numeric cap remains zero both before and after cancellation.
    CADisplayLink *oldLink=clock111;
    resetDriver(o,(G57Motion){G57Sealed,0,false,false});dark();
    progress(1,YES);[CCPGlowSampler111 sample:oldLink];dark();
    // Reverse a short pull and reopen. A late endpoint must not relight it.
    start(YES);progress(.19,YES);tick(.01);lit();
    progress(.08,YES);tick(.01);lit();
    progress(0,YES);dark();progress(1,NO);tick(.01);dark();
    progress(.23,YES);tick(.01);lit();
    progress(0,NO);dark();
    // Native-only progress, zero veto, then a real fresh fraction.
    start(YES);CCPGlowLegacyPull111(o,YES);
    CCPGlowProgress(o,.15);CCPGlowProgress(o,1);tick(.01);lit();
    CCPGlowProgress(o,0);dark();CCPGlowProgress(o,1);tick(.01);dark();
    CCPGlowProgress(o,.22);tick(.01);lit();
    // A real native retreat can beat a late positive overlay fraction.
    for (int appeared=0;appeared<2;appeared++) {
        start(YES);progress(.5,YES);CCPGlowProgress(o,.4);tick(.01);lit();
        if (appeared) CCPGlowPresent(o);
        CCPGlowProgress(o,0);dark();progress(1,NO);tick(.01);dark();
        CCPGlowProgress(o,.4);tick(.01);lit();
    }
    // Verified completion releases a veto after a native zero.
    CCPGlowProgress(o,0);dark();
    motion=(G57Motion){G57Idle,1,false,false};
    CCPGlowSetCeiling(o,1,YES);lit();assert(!clock111);
    start(YES);progress(.15,YES);tick(.01);lit();
    // A visible GIF supersedes its hidden stock glyph.
    clip=[CALayer layer];clip.name=@"CCPModuleGIFClip";clip.opacity=.375;
    [single.layer addSublayer:clip];hiddenLayer=glyph.layer;
    bindContent111(single,YES);tick(.01);assert(single.alpha==.375);
    clip.opacity=0;tick(.01);assert(!single.alpha);
    [clip removeFromSuperlayer];hiddenLayer=symbol.layer;
    // A new opening must not accept the prior link or a foreign driver.
    start(YES);[CCPGlowSampler111 sample:oldLink];dark();
    driver=other;tick(.01);dark();
    start(YES);tick(.01);lit();expanded=YES;applyGlows(0);dark();tick(.01);dark();
    start(YES);tick(.01);lit();CCPGlowClosing(o);dark();
    progress(1,YES);tick(.01);dark();assert(!activeLinks && maxLinks==1);
    start(YES);int passes=refreshes;
    for (int i=1;i<120;i++) {
        double p=i/120.;
        glyph.layer.opacity=(float)p;content.layer.opacity=(float)(p*p);
        progress(p,YES);tick(1./120.);lit();
    }
    assert(refreshes==passes);
    glyph.layer.opacity=content.layer.opacity=1;
    CCPGlowClosing(o);dark();assert(!clock111);
    puts("PASS staggered buttons, split, GIF, hidden/late host, reversal, zero, cancel, stale owner/link, expansion, close, no per-tick layout or second clock");
}
"""
    code=code.replace('__weak ','')
    with tempfile.TemporaryDirectory() as tmp:
        p=Path(tmp)
        (p/'src').symlink_to(root,target_is_directory=True)
        (p/'probe.m').write_text(code)
        subprocess.run([os.environ.get('CC_OBJC','clang'),'--ld-path=/usr/bin/ld','-O2',
            '-fobjc-runtime=gcc','-fconstant-string-class=NSString','-Werror','-DOLD='+str(int(old)),'-DBASE121='+str(int(base121)),
            '-I.','-I'+str(src/'Common'),'-idirafter',str(gcc/'include'),'probe.m',
            str(gcc/'libobjc.a'),'-lm','-o','probe'],cwd=p,check=True)
        subprocess.run(['./probe'],cwd=p,check=True,timeout=10)
if not __debug__ or len(sys.argv)>3:
    raise SystemExit('python3 -B Tests/opening121.py [path/to/src120 [path/to/src121]]')
if len(sys.argv)>=2: harness(Path(sys.argv[1]).resolve(),old=True)
if len(sys.argv)==3: harness(Path(sys.argv[2]).resolve(),base121=True)
harness(root)
