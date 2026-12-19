TARGET := iphone:clang:16.5:16.0
THEOS_PACKAGE_SCHEME = rootless
ARCHS = arm64 arm64e

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = NewNotifyPrefs

NewNotifyPrefs_FILES = NNRootListController.m
NewNotifyPrefs_FRAMEWORKS = UIKit QuartzCore
NewNotifyPrefs_PRIVATE_FRAMEWORKS = Preferences
NewNotifyPrefs_INSTALL_PATH = /Library/PreferenceBundles
NewNotifyPrefs_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/bundle.mk
