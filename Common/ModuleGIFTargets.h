#pragma once
#include "ModuleGIFPolicy.h"
#include "StackIdentity.h"
// Accept the exact external module name (including the final component
// of a reverse-DNS ID). Do not claim arbitrary VPN apps or controls.
static inline bool CCPVPN112(const char *key) {
    if (!key || !*key || strchr(key,'/') || strlen(key)>255) return false;
    char name[256];size_t n=strlen(key);
    if (n>7 && !strcasecmp(key+n-7,".bundle")) n-=7;
    memcpy(name,key,n);name[n]=0;
    const char *last=strrchr(name,'.');last=last?last+1:name;
    return !strcasecmp(last,"CCVPN") || !strcasecmp(last,"CCVPNModule") ||
           !strcasecmp(last,"CCVPNControlCenterModule");
}
// Match the Apple identifier or a validated system bundle basename.
// Bundle names may be exposed instead of reverse-DNS names by CCSupport.
static inline int CCGIFTarget(const char *key) {
    if (!key || !*key || strlen(key)>255 || strchr(key,'/')) return -1;
    if (!strcmp(key,"com.saoqiang.controllcenter.musicplus")) return CCGIFMusicPlus;
    char name[256];
    size_t len=strlen(key);
    if (len>7 && !strcasecmp(key+len-7,".bundle")) len-=7;
    memcpy(name,key,len);name[len]=0;
    const char *piece=strrchr(name,'.');
    if (piece && !CCPAppleID(name)) return -1;
    if (piece) piece++; else piece=name;
    if (!strcasecmp(piece,"Connectivity") || !strcasecmp(piece,"ConnectivityModule")) return -2;
    static const struct { const char *name;int slot; } targets[]={
        {"VolumeModule",6},
        {"MediaControlsVolumeModule",6},
        {"AudioModule",6},
        {"MediaControlsAudioModule",6},
        {"com.apple.mediaremote.controlcenter.audio",6},
        {"com.apple.mediaremote.controlcenter.volume",6},
        {"com.apple.control-center.Volume",6},
        {"com.apple.control-center.Audio",6},
        {"DisplayModule",7},
        {"BrightnessModule",7},
        {"com.apple.control-center.Display",7},
        {"FlashlightModule",8},
        {"Flashlight",8},
        {"QRCodeModule",9},
        {"QRCodeReaderModule",9},
        {"QRCodeScannerModule",9},
        {"CodeScannerModule",9},
        {"QRCode",9},
        {"QRCodeScanner",9},
        {"CodeScanner",9},
        {"OrientationLockModule",10},
        {"OrientationLock",10},
        {"RotationLockModule",10},
        {"RotationLock",10},
        {"AirPlayMirroringModule",11},
        {"ScreenMirroringModule",11},
        {"airplaymirroring",11},
        {"ScreenMirroring",11},
        {"FCCCModule",12},
        {"FocusControlCenterModule",12},
        {"FocusUIModule",12},
        {"FocusModule",12},
        {"FocusUI",12},
        {"Focus",12},
        {"DoNotDisturbModule",12},
        {"DoNotDisturb",12},
        {"AppearanceModule",13},
        {"DarkModeModule",13},
        {"Appearance",13},
        {"DarkMode",13},
        {"MuteModule",14},
        {"Mute",14},
        {"SilentModeModule",14},
        {"SilentMode",14},
        {"LowPowerModule",15},
        {"LowPowerModeModule",15},
        {"LowPowerMode",15},
        {"LowPower",15},
        {"ReplayKitModule",16},
        {"ScreenRecordingModule",16},
        {"screencapture",16},
        {"ScreenRecording",16},
        {"ShazamModule",17},
        {"MusicRecognitionModule",17},
        {"Shazam",17},
        {"MusicRecognition",17},
        {"MediaControlsModule",18},
        {"NowPlayingModule",18},
        {"nowplaying",18},
        {"MusicPlus",19},
        {"TimerModule",20},
        {"timer",20},
        {"AlarmModule",21},
        {"alarm",21},
        {"StopwatchModule",22},
        {"stopwatch",22},
        {"CalculatorModule",23},
        {"calculator",23},
        {"CameraModule",24},
        {"camera",24},
        {"VoiceMemosModule",25},
        {"VoiceMemos",25},
        {"voicememo",25},
        {"NotesModule",26},
        {"Notes",26},
        {"QuickNoteModule",27},
        {"SystemPaperControlCenterModule",27},
        {"QuickNote",27},
        {"QuickNotes",27},
        {"WalletModule",28},
        {"Wallet",28},
        {"PassbookModule",28},
        {"HomeModule",29},
        {"HomeControlCenterModule",29},
        {"HomeControlCenterCompactModule",29},
        {"Home",29},
        {"com.apple.Home.ControlCenter",29},
        {"com.apple.Home.CompactControlCenter",29},
        {"TVRemoteModule",30},
        {"AppleTVRemoteModule",30},
        {"TVRemote",30},
        {"AppleTVRemote",30},
        {"SpokenNotificationsModule",31},
        {"AnnounceNotificationsModule",31},
        {"SpokenNotifications",31},
        {"AnnounceNotifications",31},
        {"TextSizeModule",32},
        {"AccessibilityTextSizeModule",32},
        {"TextSize",32},
        {"com.apple.accessibility.controlcenter.text.size",32},
        {"AccessibilityShortcutsModule",33},
        {"AccessibilityShorcutsModule",33},
        {"AccessibilityShortcuts",33},
        {"com.apple.accessibility.controlcenter.general",33},
        {"HearingAidsModule",34},
        {"AccessibilityHearingAidsModule",34},
        {"HearingModule",34},
        {"hearingdevices",34},
        {"hearing",34},
        {"MagnifierModule",35},
        {"Magnifier",35},
        {"GuidedAccessModule",36},
        {"AccessibilityGuidedAccessControlCenterModule",36},
        {"GuidedAccess",36},
        {"SoundRecognitionModule",37},
        {"AccessibilitySoundRecognitionControlCenterModule",37},
        {"SoundRecognition",37},
        {"BackgroundSoundsModule",38},
        {"BackgroundSounds",38},
        {"AccessibilityBackgroundSoundsModule",38},
        {"VoiceControlModule",39},
        {"VoiceControl",39},
        {"NFCControlCenterModule",40},
        {"NFCReaderModule",40},
        {"NFCModule",40},
        {"NFCReader",40},
        {"NFC",40},
        {"NightShiftModule",41},
        {"NightShift",41},
        {"CarModeModule",42},
        {"DrivingModule",42},
        {"CarMode",42},
        {"KeyboardBrightnessModule",43},
        {"KeyboardBrightness",43},
        {"StageManagerModule",44},
        {"StageManager",44},
        {"WindowingModeModule",44},
        {"WindowingMode",44},
        {"MicrophoneModeModule",45},
        {"MicModeModule",45},
        {"MicMode",45},
        {"MicrophoneMode",45},
        {"VideoEffectsModule",46},
        {"VideoEffects",46},
        {"AppleWatchMirroringModule",47},
        {"AppleWatchMirroring",47},
        {"WatchMirroringModule",47},
        {"LiveCaptionsModule",48},
        {"LiveCaptions",48},
        {"TranslateModule",49},
        {"Translate",49},
        {"SafariModule",50},
        {"Safari",50},
    };
    for (size_t i=0;i<sizeof(targets)/sizeof(targets[0]);i++)
        if (!strcasecmp(name,targets[i].name) || !strcasecmp(piece,targets[i].name)) return targets[i].slot;
    return -1;
}
// The 2×1 page inherited the key AudioModule for Hearing. This alias
// is restricted to layout preferences. The actual audio slider remains 6.
static inline int CCGIFLayoutTarget(const char *bundle) {
    if (bundle && !strcmp(bundle,"AudioModule")) return 34;
    return CCGIFTarget(bundle);
}
static inline bool CCGIFCorner(int slot) {
    return slot==CCGIFMusicPlus || slot==CCGIFNowPlaying;
}
