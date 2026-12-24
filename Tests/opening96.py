"""Run the production progress gate against a minimal host and notification sink."""
from pathlib import Path
import subprocess, tempfile, os
src=Path('Runtime/Entry.m').read_text()
start=src.index('static void willPresent(')
assert src.index('musicPresented95(controller,YES)',start)<src.index('willPresentOriginal(controller',start)
assert 'musicPresented95(controller,NO)' in src[src.index('static void didPresent('):]
method=src[src.index('void CCPMusicProgress95('):src.index('static void musicClosing95(')]
method=method.replace('NSThread.isMainThread','true').replace('owner.viewIfLoaded','owner->viewIfLoaded').replace('controller.viewIfLoaded','controller->viewIfLoaded')
method=method.replace('[NSNotificationCenter.defaultCenter postNotificationName:CCPMHostClosing95 object:host]','closed++')
test=r"""
#include "Common/CCPMContinuity.h"
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
typedef bool BOOL;
typedef int UIView;
typedef struct {UIView *viewIfLoaded;} UIViewController;
#define NO false
static UIViewController *overlay;
static UIView *musicHost95;
static uint64_t musicTicket95;
static bool musicHeld95,musicOpening96;
static double musicPeak98;
static int shown,closed;
static void musicShown96(UIView *host){assert(host==overlay->viewIfLoaded);shown++;}
""" + method + r"""
int main(void){
    UIView host=0;
    UIViewController owner={&host},other={&host};
    overlay=&owner;
    for(int k=0;k<10000;k++){
        shown=closed=0;
        musicPresented95(overlay,true);
        for(int i=0;i<=100;i++) CCPMusicProgress95(overlay,i*.01);
        assert(shown==1 && !closed);
        musicPresented95(overlay,false);
        CCPMusicProgress95(&other,.4);
        assert(shown==2 && !closed);
        for(int i=0;i<=100;i++) CCPMusicProgress95(overlay,i*.01);
        assert(shown==2 && !closed && !musicHeld95);
        for(int i=100;i>=0;i--) CCPMusicProgress95(overlay,i*.01);
        assert(closed==1 && musicHeld95);
        for(int i=0;i<=100;i++) CCPMusicProgress95(overlay,i*.01);
        assert(shown==3 && !musicHeld95);
        musicPresented95(overlay,false);
        CCPMusicProgress95(overlay,.72);
        CCPMusicProgress95(overlay,.83);
        CCPMusicProgress95(overlay,NAN);
        assert(!musicHeld95);
        CCPMusicProgress95(overlay,.80);
        assert(musicHeld95 && closed==2);
        musicHost95=NULL;
        CCPMusicProgress95(overlay,0);
        assert(closed==2);
    }
    puts("PASS 10000 early openings, unrelated hosts, closing and reversal sequences");
}
"""
with tempfile.TemporaryDirectory() as tmp:
    exe=Path(tmp)/'opening'
    subprocess.run([os.getenv('CC_FOR_BUILD','cc'),'-I.','-Wall','-Werror','-std=c11','-xc','-','-o',exe],input=test,text=True,check=True)
    subprocess.run([exe],check=True)
