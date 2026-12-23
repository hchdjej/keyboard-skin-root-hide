# KeyboardSkin RootHide prototype

Target device: iPhone 14 Pro Max / A16, iOS 16.5, Dopamine RootHide. The goal is a jailbreak visual skin for Apple's built-in keyboard, inspired by the supplied video but using original implementation/assets.

## Current status
This is an **experimental source prototype**, not an installable or tested package. It contains a narrowly filtered tweak skeleton and a visual overlay experiment. iOS private keyboard view classes have not yet been verified on-device; class matching, text contrast, hit testing, performance, and compatibility are not established. Do not install on the primary device yet.

## Build
Requires a reviewed RootHide Theos toolchain, arm64e-capable Apple clang/linker, iPhoneOS SDK 16.5, ldid and package tools. A historical SDK tree and UIKB headers exist under `/var/minis/shared`, but they are evidence/artifacts from other projects, not a complete runnable toolchain in this iSH process; no Theos, Apple clang, ldid, or Xcode `xcrun` is available here. Do not copy or modify those shared artifacts. Local `make -n` currently stops at `/makefiles/common.mk` because `THEOS` is unset. This environment cannot link a dylib or produce a valid arm64e/PAC package.

## Compatibility plan
Initial validation must be iOS 16.5 on the user's device. iOS 15 and 17.0–17.3.1 are separate compatibility targets, not claimed by the deployment target. Confirm actual keyboard-host process and class tree before expanding filters. Keep a safe disable/uninstall path.
