# KeyboardSkin RootHide 原型评估报告

更新时间：2026-12-23（iSH 本地静态检查）

## 结论

当前项目仍是**不可安装、不可声称已验证**的实验源代码。iSH 中没有可运行的 Theos/Xcode iOS 构建链，因此没有生成 dylib/deb，也没有安装或真机验证。下一步必须在用户自有、已授权的 macOS/Xcode 环境准备 RootHide Theos 构建输入，然后仅做设备前的静态验收；设备测试前先取得 TextInputUI 类树证据并保留禁用路径。

## 证据

- 项目：`/var/minis/workspace/keyboard-skin-root-hide/`
- 源文件：`Tweak.xm`、`Makefile`、`KeyboardSkin.plist`、`control`、`README.md`
- `command -v` 结果：`clang`、`clang++`、`make`、`dpkg-deb` 存在；`xcrun`、`ldid` 不存在。
- `/Applications`、`/var/theos`、`/opt/theos` 均不存在。
- 在项目目录执行 `make -n` 的原始阻塞证据：
  `Makefile:14: /makefiles/common.mk: No such file or directory`，原因是 `THEOS` 未设置且本机无 Theos。
- 共享目录确有历史输入，但不是本项目可运行工具链：
  - `/var/minis/shared/dp19-album-followup-20261204/local-runtime/rootfs/tmp/ccmedia-sdk/iPhoneOS16.5.sdk`
  - `/var/minis/shared/switchart-sharingan-base-20261205/local-support/roothide-headers/UIKit/UIKBKeyView.h`
  - `/var/minis/shared/switchart-sharingan-base-20261205/local-support/roothide-headers/UIKit/UIKBKeyplaneView.h`
  - `SDK-REFERENCE.json` 明确标记 SDK `copied: false`；历史 toolchain receipt 的 runner 是 macOS/Xcode，不是 iSH。共享项目均未修改。
- 头文件研究确实提供 `UIKBKeyView : UIView` 和 `UIKBKeyplaneView : UIView`，但不证明这些类在目标 iOS 16.5 真机当前键盘树中实际使用。

## 已做的本地改进（仅 workspace 项目）

1. `Tweak.xm` 将按键匹配从宽泛的所有 `UIKB*`/`KeyView` 收紧为 `UIKBKeyView`、`UIKBKeyView_` 前缀或 `KeyboardKeyView` 后缀，降低误改非按键 UI 的风险。
2. 布局扫描只对 `UIKBKeyplaneView*` 或 `*KeyboardView` 容器递归，不再对所有名字含 `Keyboard` 的视图递归。
3. ctor 只接受精确 bundle ID `com.apple.TextInputUI`，移除 `Keyboard` 模糊匹配和 `com.apple.Preferences` 注入目标。
4. `UIControl setHighlighted:NO` 现在会重新应用普通样式，修复高亮层可能永久残留的问题。
5. `KeyboardSkin.plist` 已移除错误的 `com.apple.UIKit` bundle，仅保留 `com.apple.TextInputUI`。

## 静态检查结果

- `KeyboardSkin.plist` 可由 Python `plistlib` 解析；Filter 现在只有 `com.apple.TextInputUI`。
- `Tweak.xm` 花括号 22/22、括号 61/61 配对。
- 未进行 Objective-C 编译：iSH 没有 UIKit headers、Apple clang/linker、Theos 或 iOS SDK sysroot；不能把主机 clang 误称为 iOS 构建成功。
- 直接用 `dpkg-deb --build .` 不是有效插件打包测试，因项目不是 Debian staging tree（缺 `./DEBIAN/control`）；实际 staging 应由 Theos 生成。

## 剩余风险/阻塞

- `KSIsEnabled()` 默认关闭，当前没有设置面板或首选项写入器；这是安全默认，但必须在后续受控测试前明确如何设置 `com.minis.keyboardskin` 的 `enabled`、颜色键。
- `KSDefaults` 常量当前未使用；不影响逻辑，但后续应统一使用 suite/domain，避免误以为已使用 `com.minis.keyboardskin`。NSUserDefaults 当前读取的是 standard domain 的裸键。
- `UIKBKeyView` 类名、TextInputUI 是否为实际宿主、覆盖层是否遮挡字形/候选栏、触摸与旋转性能，均未在真机确认。
- `%hook UIView`/`layoutSubviews` 仍是高频路径；即使过滤到宿主进程，也应在真机类树确认后改为更窄的类 hook 或增加去重/节流。
- Makefile 的 RootHide scheme、arm64e/PAC 链接和签名必须在实际 roothide/theos 版本上检查；本机无法证明。

## 明确可运行的下一步（不在本机执行）

1. 在授权 macOS 上准备与历史锁定记录匹配的 roothide/theos、Xcode iPhoneOS 16.5 SDK、ldid 和 dpkg；设置 `THEOS`，执行 `make clean package`。构建日志必须记录工具版本、SDK 路径、ARCHS=arm64e、`THEOS_PACKAGE_SCHEME=roothide`。
2. 在不安装插件的情况下，先从目标 iOS 16.5/Dopamine 环境取得 TextInputUI 的类树/进程证据，确认 `UIKBKeyView` 和 `UIKBKeyplaneView` 真实存在且 bundle filter 命中；若不命中，停止并修正 filter，不扩大模糊注入。
3. 构建后只做本地检查：`file`/`otool` 或等价工具确认 arm64e Mach-O、LC_LOAD_DYLIB、plist Filter、deb control 与包内路径；不要把这些检查称为设备验证。
4. 设备测试应使用备用设备/可恢复方案，先验证禁用开关，再验证输入、长按变体、候选栏、横竖屏、深色/浅色、第三方键盘和卸载恢复；本报告不执行安装。

本报告及改动仅位于 `/var/minis/workspace/keyboard-skin-root-hide/`；没有修改 `/var/minis/shared` 的任何项目，也没有联网、云构建或设备安装。
