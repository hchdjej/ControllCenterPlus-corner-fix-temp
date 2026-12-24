ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:15.0
THEOS_PACKAGE_SCHEME ?= rootless
include $(THEOS)/makefiles/common.mk
BUNDLE_NAME = MusicPlus
MusicPlus_FILES = $(wildcard *.m) ../Common/CCPMFramePump.m ../Common/CCPrefs.m ../Common/MusicArt.m ../Common/CCPMTrack.m
MusicPlus_INSTALL_PATH = /Library/ControlCenter/Bundles
MusicPlus_CFLAGS = -fobjc-arc -I$(THEOS_PROJECT_DIR)/../Common -Wno-deprecated-declarations
ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
MusicPlus_CFLAGS += -DCCP_ROOTHIDE=1
MusicPlus_LDFLAGS += -lroothide
endif
MusicPlus_FRAMEWORKS = Foundation CoreFoundation UIKit CoreGraphics QuartzCore MediaPlayer AVKit AVFoundation CoreMedia CoreVideo ImageIO
include $(THEOS_MAKE_PATH)/bundle.mk
