#include "../Common/VideoTargets.h"
#include <assert.h>
#include <stdio.h>
int main(void) {
    const char *name[15]={NULL,"ConnectivityModule","DisplayModule","MediaControlsAudioModule",
        "FocusUIModule","OrientationLockModule","AppearanceModule","MuteModule","LowPowerModule",
        "ReplayKitModule","ShazamModule","FlashlightModule","QRCodeModule","TimerModule","AirPlayMirroringModule"};
    assert(CCVModule(NULL)==-1);
    for(int i=1;i<15;i++) {
        char bundle[160],key[160];snprintf(bundle,sizeof(bundle),"%s.bundle",name[i]);
        snprintf(key,sizeof(key),"com.apple.control-center.%s",name[i]);
        assert(CCVModule(name[i])==i && CCVModule(bundle)==i && CCVModule(key)==i);
    }
    assert(CCVModule("HearingAidsModule")==31 && CCVModule("CameraModule")==21);
    assert(CCVModule("com.apple.replaykit.controlcenter.screencapture")==9);
    assert(CCVModule("com.apple.mediaremote.controlcenter.audio")==3);
    assert(CCVModule("CodeScannerModule")==12);
    assert(CCVModule("com.apple.mobiletimer.controlcenter.timer")==13);
    assert(CCVModule("com.apple.control-center.LowPowerMode")==8);
    unsigned checks=0;
    for(unsigned mask=0;mask<(1<<15);mask++)
        for(unsigned mode=0;mode<32;mode++) {
            CCVEnvironment env={mode&1,mode&2,mode&4,mode&8,mode&16};
            unsigned players=0,seen=0;
            for (int i=0;i<15;i++) {
                unsigned clip=1u<<(i%7);
                CCVAction a=CCVDecide(env,i,mask&(1<<i),true,true,i%5!=4,seen&clip,players);
                if (!env.presented || !(mask&(1<<i))) assert(a==CCVHide);
                else if (env.hot || env.reduce || i%5==4) assert(a==CCVStill);
                if (a==CCVShare) assert(seen&clip);
                if (a==CCVPlay) { assert(!(seen&clip));seen|=clip;players++; }
                assert(players<=CCVLimit(env));checks++;
            }
        }
    printf("PASS overlay and 14 targets, all 32768 toggle masks over 32 environment states, %u slot decisions\n",checks);
}
