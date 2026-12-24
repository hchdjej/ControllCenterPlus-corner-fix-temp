#pragma once
#include "Geometry.h"
#include <stdint.h>
#include <string.h>
#include <strings.h>

// System identifiers, bundle names, and preference keys are separate namespaces.
// Match whole names, especially for audio vs. hearing and display vs. keyboard.
typedef enum {
    CCModuleOther, CCModuleWide, CCModuleVolume, CCModuleBrightness, CCModuleConnectivity, CCModuleMusicPlus
} CCModuleKind;
typedef struct {
    CCModuleKind kind;
    const char *key;
} CCModuleMatch;

static inline CCModuleMatch CCMatchModule(const char *identifier) {
    const CCModuleMatch none = {CCModuleOther, NULL};
    if (!identifier || !*identifier) return none;
    const char *slash = strrchr(identifier, '/');
    const char *name = slash ? slash + 1 : identifier;
    size_t length = strlen(name);
    if (length >= 7 && !strcasecmp(name + length - 7, ".bundle")) length -= 7;
    if (!length) return none;

    // Dotted exceptions must match the full identifier. Other bundles may
    // legitimately use short components like "audio", "general" or "size".
    const char *shortName = name + length;
    while (shortName > name && shortName[-1] != '.') shortName--;
    const size_t shortLength = length - (size_t)(shortName - name);
    if (!shortLength) return none;

    struct Entry { const char *name; CCModuleMatch match; };
#define WIDE_AS(n, k) {n, {CCModuleWide, "ccb2x1_" k}}
#define WIDE(n) WIDE_AS(n, n)
#define VOLUME(n) {n, {CCModuleVolume, "ccbSliderLandscapeEnabled"}}
#define BRIGHTNESS(n) {n, {CCModuleBrightness, "ccbSliderLandscapeEnabled"}}
    static const struct Entry targets[] = {
        VOLUME("com.apple.mediaremote.controlcenter.audio"),
        VOLUME("com.apple.control-center.Audio"), VOLUME("com.apple.control-center.Volume"),
        VOLUME("com.apple.mediaremote.controlcenter.volume"), VOLUME("MediaControlsVolumeModule"),
        BRIGHTNESS("com.apple.control-center.Display"),
        {"com.apple.control-center.Connectivity", {CCModuleConnectivity, "ccbConnectivityLayoutEnabled"}},
        WIDE_AS("com.apple.control-center.Shazam","ShazamModule"),
        WIDE_AS("com.apple.control-center.Flashlight","FlashlightModule"),
        WIDE_AS("com.apple.control-center.OrientationLock","OrientationLockModule"),
        WIDE_AS("com.apple.control-center.Mute","MuteModule"),
        WIDE_AS("com.apple.control-center.Appearance","AppearanceModule"),
        WIDE_AS("MusicRecognitionModule","ShazamModule"),
        WIDE_AS("ScreenRecordingModule","ReplayKitModule"),
        WIDE_AS("ScreenMirroringModule","airplaymirroring"),
        VOLUME("MediaControlsAudioModule"), VOLUME("AudioModule"), VOLUME("VolumeModule"),
        BRIGHTNESS("DisplayModule"), BRIGHTNESS("BrightnessModule"),
        {"ConnectivityModule", {CCModuleConnectivity, "ccbConnectivityLayoutEnabled"}},

        WIDE("OrientationLockModule"), WIDE("SpokenNotificationsModule"), WIDE("MuteModule"),
        WIDE("airplaymirroring"), WIDE_AS("AirPlayMirroringModule", "airplaymirroring"),
        WIDE("LowPowerModule"), WIDE_AS("LowPowerModeModule", "LowPowerModule"),
        WIDE_AS("com.apple.control-center.LowPowerMode", "LowPowerModule"),
        WIDE_AS("DarkModeModule","AppearanceModule"), WIDE_AS("SilentModeModule","MuteModule"),
        WIDE("ReplayKitModule"),
        WIDE_AS("com.apple.replaykit.controlcenter.screencapture", "ReplayKitModule"),
        WIDE("ShazamModule"), WIDE("FlashlightModule"), WIDE("CameraModule"),
        WIDE("TimerModule"), WIDE_AS("com.apple.mobiletimer.controlcenter.timer", "TimerModule"),
        WIDE("AlarmModule"), WIDE("StopwatchModule"),
        WIDE_AS("com.apple.control-center.stopwatch", "StopwatchModule"),
        WIDE("CalculatorModule"), WIDE("NotesModule"), WIDE_AS("QuickNoteModule", "NotesModule"),
        WIDE_AS("SystemPaperControlCenterModule", "NotesModule"),
        WIDE("VoiceMemosModule"), WIDE("WalletModule"),
        WIDE("HomeModule"), WIDE_AS("HomeControlCenterModule", "HomeModule"),
        WIDE_AS("HomeControlCenterCompactModule", "HomeModule"),
        WIDE_AS("com.apple.Home.ControlCenter", "HomeModule"),
        WIDE_AS("com.apple.Home.CompactControlCenter", "HomeModule"),
        WIDE("MagnifierModule"), WIDE("AccessibilityShorcutsModule"),
        WIDE_AS("AccessibilityShortcutsModule", "AccessibilityShorcutsModule"),
        WIDE_AS("com.apple.accessibility.controlcenter.general", "AccessibilityShorcutsModule"),
        WIDE("TextSizeModule"), WIDE_AS("AccessibilityTextSizeModule", "TextSizeModule"),
        WIDE_AS("com.apple.accessibility.controlcenter.text.size", "TextSizeModule"),
        WIDE("GuidedAccessModule"), WIDE("TVRemoteModule"),
        WIDE_AS("AppleTVRemoteModule", "TVRemoteModule"),
        WIDE("NightShiftModule"), WIDE("AppearanceModule"),
        WIDE_AS("HearingAidsModule", "AudioModule"),
        WIDE_AS("com.apple.accessibility.controlcenter.hearingdevices", "AudioModule"),
        WIDE("AccessibilityGuidedAccessControlCenterModule"),
        WIDE_AS("com.apple.accessibility.controlcenter.guidedaccess", "AccessibilityGuidedAccessControlCenterModule"),
        WIDE("TranslateModule"), WIDE("SafariModule"),
    };
#undef BRIGHTNESS
#undef VOLUME
#undef WIDE
#undef WIDE_AS
    for (size_t i = 0; i < sizeof(targets) / sizeof(*targets); i++) {
        const char *candidate = targets[i].name;
        size_t n = strlen(candidate);
        if ((n == shortLength && !strncasecmp(shortName, candidate, n)) ||
            (n == length && !strncasecmp(name, candidate, n))) return targets[i].match;
    }
    return none;
}

// Never turn a sentinel or a temporarily hidden module into a visible tile.
static inline CCSize CCSizeForTarget(CCModuleKind kind, CCSize stock, int enabled, int mode) {
    if (!enabled || !stock.width || !stock.height ||
        stock.width == SIZE_MAX || stock.height == SIZE_MAX) return stock;
    return CCModuleSize(stock, kind == CCModuleWide,
                        kind == CCModuleVolume || kind == CCModuleBrightness,
                        kind == CCModuleConnectivity, mode);
}

// Both compact variants occupy two cells. A previous 2x1 in the cache
// must also resolve back to 1x2 after changing the selector to vertical.
static inline int CCIsLevelModule(CCModuleKind kind) {
    return kind==CCModuleVolume || kind==CCModuleBrightness;
}
static inline CCSize CCLevelModuleSize(CCSize stock,int horizontal) {
    if (!stock.width || !stock.height || stock.width==SIZE_MAX || stock.height==SIZE_MAX) return stock;
    return horizontal?(CCSize){2,1}:(CCSize){1,2};
}

// NSValue carries a grid size in module units, not a CGSize in points.
static inline int CCIsGridEncoding(const char *type) {
    if (!type || *type != '{') return 0;
    const char *fields = strchr(type, '=');
    return fields && (!strcmp(fields, "=QQ}") || !strcmp(fields, "=qq}") ||
                      !strcmp(fields, "=\"width\"Q\"height\"Q}") ||
                      !strcmp(fields, "=\"width\"q\"height\"q}"));
}
