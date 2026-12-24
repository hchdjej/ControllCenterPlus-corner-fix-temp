ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:15.0
THEOS_PACKAGE_SCHEME ?= rootless
INSTALL_TARGET_PROCESSES = SpringBoard Preferences
include $(THEOS)/makefiles/common.mk

TWEAK_NAME = ControllCenterPlus CCPMMixer CCPMRemote
CCPMMixer_FILES = Audio/CCPMMixer.m
CCPMRemote_FILES = Audio/CCPMRemote.m
CCPMMixer_FRAMEWORKS = Foundation AudioToolbox CoreFoundation
CCPMRemote_FRAMEWORKS = Foundation UIKit AudioToolbox CoreFoundation
CCPMMixer_CFLAGS = -fobjc-arc -fblocks
CCPMRemote_CFLAGS = -fobjc-arc -fblocks
ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
CCPMMixer_LDFLAGS += -lroothide
CCPMRemote_LDFLAGS += -lroothide
endif
ControllCenterPlus_FILES = $(wildcard Runtime/*.m) Common/CCPrefs.m Common/ConnectionTile.m Common/SliderReadout.m Common/ModuleGIF.m
ControllCenterPlus_CFLAGS = -fobjc-arc -I$(THEOS_PROJECT_DIR)/Common -Wno-deprecated-declarations
ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
ControllCenterPlus_CFLAGS += -DCCP_ROOTHIDE=1
ControllCenterPlus_LDFLAGS += -lroothide
endif
ControllCenterPlus_FRAMEWORKS = Foundation CoreFoundation UIKit QuartzCore CoreGraphics AVFoundation CoreMedia CoreVideo ImageIO
include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += Prefs MusicPlus
include $(THEOS_MAKE_PATH)/aggregate.mk

after-stage::
	mkdir -p "$(THEOS_STAGING_DIR)$(THEOS_PACKAGE_INSTALL_PREFIX)/Library/Application Support/ControllCenter Plus"
