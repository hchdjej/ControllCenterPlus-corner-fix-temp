"""Replay interrupted swipes with the production module lifecycle on a Linux host."""
import sys, subprocess, tempfile, pathlib
root=pathlib.Path(sys.argv[1]).resolve() if len(sys.argv)>1 else pathlib.Path(__file__).resolve().parents[1]
helpers=(root/'Tests/GlowHosts45.m').read_text().split('int main(void)')[0]
simulated="""static BOOL isBackgrounded;
#define UIApplicationStateBackground 2
@interface UIApplication:NSObject
+(UIApplication *)sharedApplication;
-(NSUInteger)applicationState;
@end
@implementation UIApplication
+(UIApplication *)sharedApplication{static UIApplication *app;if(!app)app=[self new];return app;}
-(NSUInteger)applicationState{return isBackgrounded?UIApplicationStateBackground:0;}
@end
"""
if 'static BOOL isBackgrounded;' not in helpers:helpers=helpers.replace('#include "logic.inc"',simulated+'\n#include "logic.inc"')
program=r"""
static int runs,failures;
static int perCase[20],errors[20];
static const char *names[20];
static void check(int idx,const char *name,BOOL ok) {
    perCase[idx]++;names[idx]=name;runs++;
    if(!ok){failures++;errors[idx]++;}
}
int main(void){
    UIViewController *owner=[UIViewController new];
    UIView *other=[UIView new];
    grid=[UIView new];grid.window=owner;[owner add:grid];
    for(int i=0;i<7;i++){
        UIView *v=make(CCUIContentModuleContainerView.class,grid,1,1);
        UIView *content=make(CCUIContentModuleContentContainerView.class,v,1,1);
        make(CCUIButtonModuleView.class,content,1,1);
        if(!i)rootTile=v;
    }
    make(CCUIContentModuleContainerView.class,grid,3,2);
    master=on=YES;
    for(int s=0;s<7;s++)for(int n=1;n<=5;n++)for(int j=0;j<4;j++) {
        style=s;width=n;
        double p=(double[]){0.,.12,.36,.65}[j];
        CCPGlowPresent(owner);flush();
        assert(count==8 && mounted.count==8);
        CCPGlowProgress(owner,p);
        CCPGlowVisibility(nil,YES);
        CCPGlowProgress(owner,1);
        CCPGlowVisibility(nil,NO);flush();
        check(0,"foreground after interrupted drag",count==8 && seenAlpha==1);
        CCPGlowPresent(owner);flush();
        CCPGlowGridVisibility(owner,p);
        owner.hidden=YES;CCPGlowVisibility(owner,YES);
        owner.hidden=NO;CCPGlowVisibility(owner,NO);flush();
        check(1,"reopen after window loss on grid fade",count==8 && seenAlpha==1);
        CCPGlowPresent(owner);flush();
        CCPGlowExpanded(YES);
        CCPGlowProgress(owner,p);CCPGlowExpanded(NO);flush();
        check(2,"expand and collapse with a stray sample",count==8 && seenAlpha==1);
        CCPGlowPresent(owner);flush();
        CCPGlowProgress(owner,p);CCPGlowExpanded(YES);
        CCPGlowExpanded(NO);flush();
        check(3,"expand and collapse after partial fade",count==8 && seenAlpha==1);
        CCPGlowPresent(owner);flush();
        CCPGlowProgress(owner,p);
        CCPGlowVisibility(other,YES);CCPGlowVisibility(other,NO);flush();
        check(4,"unrelated window preserves native drag",count==8 && fabs(seenAlpha-CCGVisibility(p))<1e-8);
        CCPGlowPresent(owner);flush();
        CCPGlowProgress(owner,p);CCPGlowClosing(owner);
        CCPGlowVisibility(nil,YES);CCPGlowVisibility(nil,NO);flush();
        check(5,"no resurrection during closing",!count && !job);
        CCPGlowPresent(owner);flush();
        check(6,"confirmed cancellation restores tiles",count==8 && seenAlpha==1);
        CCPGlowDismiss();flush();
        CCPGlowOpening(owner,YES,p);flush();
        CCPGlowVisibility(nil,YES);CCPGlowVisibility(nil,NO);flush();
        check(7,"preserve unconfirmed opening",count==8 && fabs(seenAlpha-CCGVisibility(p))<1e-8);
        CCPGlowPresent(owner);flush();
        CCPGlowProgress(owner,p);CCPGlowVisibility(nil,NO);flush();
        check(8,"unpaired activation does not change brightness",count==8 && fabs(seenAlpha-CCGVisibility(p))<1e-8);
        CCPGlowDismiss();flush();
        check(9,"no mounts or observers after dismissal",!count && !listening && !job);
        CCPGlowPresent(owner);flush();CCPGlowProgress(owner,p);
        on=NO;CCPGlowPreferences();flush();
        CCPGlowProgress(owner,.02);CCPGlowLayout();flush();
        check(10,"no observers, work or tiles while off",!count && !listening && !job);
        on=YES;CCPGlowPreferences();flush();
        check(11,"off to on after interrupted fade",count==8 && seenAlpha==1);
        CCPGlowVisibility(nil,YES);owner.hidden=YES;CCPGlowVisibility(owner,YES);
        owner.hidden=NO;CCPGlowVisibility(owner,NO);flush();
        check(12,"foreground and window conditions both required",count==0);
        CCPGlowVisibility(nil,NO);CCPGlowProgress(owner,p);flush();
        check(13,"new progress before queued mount takes precedence",count==8 && fabs(seenAlpha-CCGVisibility(p))<1e-8);
        CCPGlowPresent(owner);flush();
        owner.hidden=YES;CCPGlowVisibility(owner,YES);CCPGlowProgress(owner,p);
        owner.hidden=NO;CCPGlowVisibility(owner,NO);flush();
        check(14,"ignore stray progress in a hidden window",count==8 && seenAlpha==1);
        CCPGlowDismiss();flush();
        CCPGlowPresent(owner);flush();CCPGlowExpanded(YES);CCPGlowVisibility(nil,YES);
        CCPGlowExpanded(NO);flush();
        check(15,"collapse while backgrounded cannot remount",!job && !count);
        CCPGlowDismiss();flush();
        CCPGlowPresent(owner);flush();
        isBackgrounded=YES;CCPGlowVisibility(nil,YES);
        on=NO;CCPGlowPreferences();flush();
        on=YES;CCPGlowPreferences();flush();
        check(16,"off and on in background stays detached",!count && !job);
        isBackgrounded=NO;CCPGlowVisibility(nil,NO);flush();
        check(17,"subsequent activation restores once",count==8 && mounted.count==8 && seenAlpha==1);
        isBackgrounded=YES;CCPGlowVisibility(nil,YES);on=NO;CCPGlowPreferences();flush();
        isBackgrounded=NO;on=YES;CCPGlowPreferences();flush();
        check(18,"foreground while disabled then re-enable",count==8 && seenAlpha==1);
        CCPGlowProgress(owner,p);CCPGlowClosing(owner);
        CCPGlowVisibility(nil,YES);CCPGlowVisibility(nil,NO);flush();
        CCPGlowProgress(owner,0);CCPGlowDismiss();flush();
        check(19,"close through interruption cleans up",!job && !count && !listening);
    }
    for(int i=0;i<20;i++) if(perCase[i]) printf("%s %d/%d %s\n",errors[i]?"FAIL":"PASS",perCase[i]-errors[i],perCase[i],names[i]);
    printf("%d checks, %d failures\n",runs,failures);
    return failures!=0;
}
"""
with tempfile.TemporaryDirectory() as folder:
    t=pathlib.Path(folder)
    (t/'src').symlink_to(root,target_is_directory=True)
    (t/'interrupted.m').write_text(helpers+program)
    build=(root/'Tests/glow_hosts45.sh').read_text()
    build="set -eu\ntmp=$PWD\n"+build[build.index('lib="'):]
    build=build.replace('Runtime/ModuleGlow.m','src/Runtime/ModuleGlow.m').replace('Tests/GlowHosts45.m','interrupted.m')
    sys.exit(subprocess.run(['bash','-c',build],cwd=folder).returncode)
