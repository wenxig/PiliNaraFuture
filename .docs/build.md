# 多平台构建

在仓库根目录执行 `dart tool/build.dart all`，或使用 `vp run build`。该命令通过已登录的 GitHub CLI 向 origin 提交一次只构建的 Actions 运行。工作流使用 Linux、macOS 和 Windows 主机，生成 Android 三种 ABI、未签名 iOS IPA、两种架构的 Linux 和 macOS 包、两套 Windows 安装版及便携版、Web、用户脚本和浏览器扩展。在 Actions 本次运行的 Artifacts 下载。不会创建标签或发布 Release。

运行前确认当前分支是 main 或 next，工作区干净，HEAD 已推送到 origin，远端已包含新版工作流。构建沿用仓库的 Android 签名 secrets。普通推送和未勾选 build_only 的手动运行继续使用语义发布流程。

## 本地构建

使用支持稀疏检出的 Git 和 .fvmrc 指定的 Flutter，安装对应平台工具链。优先使用仓库的 FVM 链接。没有全局 Dart 时，用 `.fvm/flutter_sdk/bin/dart` 运行入口。无需预先修改 SDK、清理 Pub 缓存或生成 protobuf。

| 命令 | 产物 |
| --- | --- |
| `dart tool/build.dart android` | 三种 ABI 的 APK，沿用 android/key.properties 和相对 android/app 的密钥路径 |
| `dart tool/build.dart ios` | 未签名的 iPhone 应用，安装到真机前需重签 |
| `dart tool/build.dart macos` | macOS 应用 |
| `dart tool/build.dart linux` | 当前架构的 Linux bundle |
| `dart tool/build.dart windows` | 默认播放器版本 |
| `dart tool/build.dart windows-NewLibmpv` | 与新版 media-kit 绑定匹配的 Windows 版本 |
| `dart tool/build.dart web` | build/web，供扩展打包共用 |

原生输出位于 `.dart_tool/pili/<目标>/build/`。每次执行会重建该目标目录，先移走需要保留的产物。构建使用工作区当前源码，包含未提交、未被忽略的文件。设置 RELEASE_VERSION 可模拟发布版本。CI 另行处理签名、安装器与归档。

追加 `--prepare` 只生成独立工程，之后可进入该目录运行 Flutter 命令。追加 `--test test/fullscreen_layout_test.dart` 可执行指定测试，Web 使用 Chrome。首次构建需联网下载 Fork。后续可用 `--offline` 复用源码并让 Pub 离线解析，原生工具仍可能需要网络。

## 依赖来源

`tool/forks/lock.json` 记录四个 GitHub Fork 的完整提交、上游基线和包路径。构建按提交稀疏检出到 `.dart_tool/pili-forks/`，校验工作区和许可证，再通过独立工程的 dependency_overrides 引用。首次构建后可用 `dart tool/check_build.dart --sources --offline` 检查已缓存的全部变体，缺失时去掉 `--offline`。缓存被改动时构建会停止。

- [Flutter](https://github.com/wenxig/pilinara-flutter) 提供 framework-common、framework-android 和 framework-ios。官方 SDK 提供引擎和工具，框架包来自相同基线的 Fork。Flutter 版本和提交任一不匹配都会停止构建。
- [Flutter Packages](https://github.com/wenxig/pilinara-packages) 提供三个 Material 分支和 cupertino-ios。其他平台使用锁定的官方 Cupertino 包。
- [Plus Plugins](https://github.com/wenxig/pilinara-plus-plugins) 的 device-ios 按 SDK 版本保护 iOS 26.1 API。
- [图片缓存](https://github.com/wenxig/pilinara-image-cache) 的 cache-web 用 BigInt 实现 64 位散列，平台接口及其许可证随同一提交检出。

应用自己的 iOS 手势、极验及 Windows NewLibmpv 适配器位于 `tool/variants/`。NewLibmpv 的七个 media-kit 依赖必须使用同一提交。
