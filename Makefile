# KeyboardSkin RootHide prototype

TARGET = iphone:clang:16.5:15.0
ARCHS = arm64e
THEOS_PACKAGE_SCHEME = roothide
TARGET_CODESIGN_FLAGS = -Hsha256 -S -Cadhoc

TWEAK_NAME = KeyboardSkin
KeyboardSkin_FILES = Tweak.xm
KeyboardSkin_CFLAGS = -fobjc-arc -Wall -Wextra
KeyboardSkin_FRAMEWORKS = UIKit Foundation QuartzCore
KeyboardSkin_LIBRARIES = substrate roothide

SUBPROJECTS += Prefs

include $(THEOS)/makefiles/common.mk
include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/aggregate.mk

after-package::
	@echo "KeyboardSkin RootHide package: $(__THEOS_LAST_PACKAGE_FILENAME)"
