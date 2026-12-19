TARGET := iphone:clang:16.5:16.0
THEOS_PACKAGE_SCHEME = rootless
ARCHS = arm64 arm64e

INSTALL_TARGET_PROCESSES = SpringBoard Preferences

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = NewNotify

NewNotify_FILES = Tweak.x
NewNotify_CFLAGS = -fobjc-arc
NewNotify_FRAMEWORKS = UIKit QuartzCore CoreGraphics

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += newnotifyprefs
include $(THEOS_MAKE_PATH)/aggregate.mk
