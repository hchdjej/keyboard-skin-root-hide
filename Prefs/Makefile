TARGET := iphone:clang:16.5:15.0
ARCHS = arm64e
THEOS_PACKAGE_SCHEME = roothide
include $(THEOS)/makefiles/common.mk
BUNDLE_NAME = KeyboardSkinPrefs
KeyboardSkinPrefs_FILES = RootListController.m
KeyboardSkinPrefs_FRAMEWORKS = UIKit
KeyboardSkinPrefs_PRIVATE_FRAMEWORKS = Preferences
KeyboardSkinPrefs_INSTALL_PATH = /Library/PreferenceBundles
KeyboardSkinPrefs_RESOURCE_DIRS = Resources
KeyboardSkinPrefs_CFLAGS = -fobjc-arc
KeyboardSkinPrefs_EXTRA_FRAMEWORKS = CepheiPrefs
include $(THEOS_MAKE_PATH)/bundle.mk
