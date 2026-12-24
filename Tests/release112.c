#include "../Common/VideoTargets.h"
#include "../Common/VideoResources.h"
#include "../Common/VideoStatus.h"
#include <assert.h>
#include <stdio.h>

// Bundle names from System/Library/ControlCenter/Bundles (SDK metadata 16.4).
int main(void) {
    static const struct { const char *name; int slot; } expected[]={
        {"AccessibilityGuidedAccessControlCenterModule.bundle",33},
        {"AccessibilityShorcutsModule.bundle",30},
        {"AccessibilitySoundDetectionControlCenterModule.bundle",34},
        {"AccessibilityTextSizeModule.bundle",29},
        {"AirPlayMirroringModule.bundle",14},
        {"AlarmModule.bundle",18},
        {"AppearanceModule.bundle",6},
        {"CalculatorModule.bundle",20},
        {"CameraModule.bundle",21},
        {"ConnectivityModule.bundle",1},
        {"DisplayModule.bundle",2},
        {"FeedbackAssistantModule.bundle",17},
        {"FlashlightModule.bundle",11},
        {"HearingAidsModule.bundle",31},
        {"HomeControlCenterCompactModule.bundle",50},
        {"HomeControlCenterModule.bundle",26},
        {"KeyboardBrightnessModule.bundle",40},
        {"LowPowerModule.bundle",8},
        {"MagnifierModule.bundle",32},
        {"MediaControlsAudioModule.bundle",3},
        {"MediaControlsModule.bundle",15},
        {"MuteModule.bundle",7},
        {"OrientationLockModule.bundle",5},
        {"PerformanceTraceModule.bundle",49},
        {"QRCodeModule.bundle",12},
        {"QuickNoteModule.bundle",24},
        {"ShazamModule.bundle",10},
        {"SpokenNotificationsModule.bundle",28},
        {"StopwatchModule.bundle",19},
        {"TVRemoteModule.bundle",27},
        {"TimerModule.bundle",13},
        {"VoiceMemosModule.bundle",22},
        {"WalletModule.bundle",25},
    };
    CCVMask found=0;
    for (unsigned i=0;i<sizeof expected/sizeof *expected;i++) {
        int slot=CCVModule(expected[i].name);
        assert(slot==expected[i].slot && slot>0 && slot<CCVSplit112);
        assert(!(found & CCVBit(slot)));
        found|=CCVBit(slot);
    }
    assert(CCVModule("CCVPN")==48 && CCVModule("com.example.ccvpn")==48);
    assert(CCVModule("CCVPNModule.bundle")==48 && CCVModule("CCVPNControlCenterModule")==48);
    assert(CCVModule("com.vendor.GenericVPN")==-1 && CCVModule("NotCCVPN")==-1);
    assert(CCVModule("com.saoqiang.controllcenter.musicplus")==16);
    assert(CCVModule("Timer")==13);
    assert(CCVPart112(-1)==-1 && CCVPart112(6)==-1);
    assert(!CCVBit(-1) && !CCVBit(64) && CCVFirst(0)==CCVCount);
    uint64_t pages[CCVPages112]={0};
    CCVRequest r={.settled=true};
    for (int i=0;i<64;i++) {
        pages[i/16]=CCVSetCode(pages[i/16],i%16,(CCVSlotState)(1+i%10));
        r.sources[i]=CCVBit(i);
        assert(CCVFirst(r.sources[i])==(unsigned)i);
    }
    for (int i=0;i<64;i++) assert((int)CCVCode112(pages,i)==1+i%10);
    CCVEnvironment env={.presented=true};
    for (int k=0;k<6;k++) {
        assert(CCVPart112(k)==51+k && CCVIsSplit112(51+k));
        r.ready|=CCVBit(CCVPart112(k));
    }
    r.movie=r.compact=r.ready;
    CCVPlan p=CCVAllocate(env,&r);
    assert(p.live==r.ready && p.total==6 && p.full==0);
    for (int k=0;k<6;k++) r.sources[CCVPart112(k)]=CCVBit(63);
    p=CCVAllocate(env,&r);
    assert(p.live==r.ready && p.total==1 && p.keys==CCVBit(63));
    assert(CCVNeededSources(r.sources,r.ready)==CCVBit(63));
    for(int i=0;i<64;i++) r.sources[i]=CCVBit(i);
    r.movie=r.compact=r.ready=UINT64_MAX;
    r.expanded=63;
    p=CCVAllocate(env,&r);
    assert(p.total==15 && (p.live&CCVBit(63)));
    r.sources[60]=CCVBit(0);
    p=CCVAllocate(env,&r);
    assert(p.total==15 && (p.live&CCVBit(60)));
    env.hot=true;
    assert(!CCVAllocate(env,&r).live);
    puts("PASS 112: 33 unique SDK bundles, CCVPN, six split feeds, sharing, 64-bit status and budget");
}
