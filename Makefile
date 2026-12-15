ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:14.0
include $(THEOS)/makefiles/common.mk

TWEAK_NAME = GrockFFMenu
GrockFFMenu_FILES = Tweak.xm Menu.mm
GrockFFMenu_CFLAGS = -fobjc-arc -std=c++17 -I.
GrockFFMenu_FRAMEWORKS = Foundation UIKit CoreGraphics QuartzCore IOKit
GrockFFMenu_LIBRARIES = substrate

include $(THEOS_MAKE_PATH)/tweak.mk
