#pragma once
#include "VideoPolicy.h"
#include "ModuleIDs.h"
#include "ModuleGIFTargets.h"
// Slot zero is the full overlay. Resolve short bundle names only for
// metadata verified by the caller, never by substring matching.
static inline int CCVModule(const char *name) {
    if (!name || !*name) return -1;
    if (CCPVPN112(name)) return CCVVPN112;
    CCModuleMatch m=CCMatchModule(name);
    if (m.kind==CCModuleConnectivity) return 1;
    if (m.kind==CCModuleBrightness) return 2;
    if (m.kind==CCModuleVolume) return 3;
    const char *wide=m.kind==CCModuleWide?m.key:NULL;
    static const char *const wideKeys[CCVCount]={
        [5]="ccb2x1_OrientationLockModule",[6]="ccb2x1_AppearanceModule",[7]="ccb2x1_MuteModule",
        [8]="ccb2x1_LowPowerModule",[9]="ccb2x1_ReplayKitModule",[10]="ccb2x1_ShazamModule",
        [11]="ccb2x1_FlashlightModule",[13]="ccb2x1_TimerModule",[14]="ccb2x1_airplaymirroring"
    };
    if (wide) for (int i=5;i<CCVCount;i++) if (wideKeys[i] && !strcmp(wide,wideKeys[i])) return i;
    static const struct {const char *target;int slot;} extra[]={
        {"AccessibilitySoundDetectionControlCenterModule",34},{"SoundDetection",34},
        {"FeedbackAssistantModule",17},{"FeedbackAssistant",17},
        {"PerformanceTraceModule",49},{"PerformanceTrace",49},
        {"HomeControlCenterCompactModule",50},{"com.apple.Home.CompactControlCenter",50},
        {"com.apple.control-center.Volume",3},{"com.apple.control-center.Audio",3},
        {"com.apple.mediaremote.controlcenter.volume",3},{"MediaControlsVolumeModule",3},
        {"FCCCModule",4},{"FocusControlCenterModule",4},{"FocusUIModule",4},{"FocusModule",4},{"DoNotDisturbModule",4},{"FocusUI",4},
        {"QRCodeModule",12},{"CodeScannerModule",12},{"QRCodeReaderModule",12},{"QRCodeScannerModule",12},
        {"ScreenRecordingModule",9},{"MusicRecognitionModule",10},{"ScreenMirroringModule",14},
        {"com.apple.control-center.Focus",4},{"com.apple.FocusUIModule",4},
        {"com.apple.control-center.QRCode",12},{"com.apple.control-center.Shazam",10},
        {"com.apple.control-center.Flashlight",11},{"com.apple.control-center.Connectivity",1},
        {"com.apple.control-center.OrientationLock",5},{"com.apple.control-center.Mute",7},
        {"com.apple.control-center.Appearance",6},{"com.apple.control-center.Display",2}
    };
    char clean[260];size_t len=strlen(name);
    if (len>=sizeof(clean)) return -1;
    memcpy(clean,name,len+1);
    if (len>7 && !strcasecmp(clean+len-7,".bundle")) clean[len-7]=0;
    char *last=strrchr(clean,'.'); last=last?last+1:clean;
    for (size_t i=0;i<sizeof(extra)/sizeof(extra[0]);i++)
        if (!strcasecmp(clean,extra[i].target)||!strcasecmp(last,extra[i].target)) return extra[i].slot;
    int gif=CCGIFTarget(name);
    // Shared catalog names: Now Playing through Safari, without moving
    // previously saved panel, volume or control assignments.
    if (gif==20) return 13; // Timer already has a saved slot.
    if (gif>=18 && gif<=50) return gif-3;
    static const int legacy[]={3,2,11,12,5,14,4,6,7,8,9,10};
    if (gif>=6 && gif<18) return legacy[gif-6];
    return -1;
}
