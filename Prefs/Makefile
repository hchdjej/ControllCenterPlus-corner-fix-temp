ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:15.0
THEOS_PACKAGE_SCHEME ?= rootless
include $(THEOS)/makefiles/common.mk
BUNDLE_NAME = ControllCenterPlusPrefs
ControllCenterPlusPrefs_FILES = $(wildcard *.m) ../Common/CCPMFramePump.m ../Common/CCPrefs.m ../Common/MusicArt.m ../Common/ConnectionTile.m ../Common/ModuleGIF.m
ControllCenterPlusPrefs_INSTALL_PATH = /Library/PreferenceBundles
ControllCenterPlusPrefs_CFLAGS = -fobjc-arc -I$(THEOS_PROJECT_DIR)/../Common -Wno-deprecated-declarations
ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
ControllCenterPlusPrefs_CFLAGS += -DCCP_ROOTHIDE=1
ControllCenterPlusPrefs_LDFLAGS += -lroothide
endif
ControllCenterPlusPrefs_FRAMEWORKS = Foundation CoreFoundation UIKit QuartzCore CoreGraphics AVFoundation CoreMedia CoreVideo ImageIO PhotosUI AVKit UniformTypeIdentifiers
ControllCenterPlusPrefs_PRIVATE_FRAMEWORKS = Preferences
include $(THEOS_MAKE_PATH)/bundle.mk
