# 多平台构建

在仓库根目录执行 `dart tool/build.dart all`，或使用 `vp run build`。该命令通过已登录的 GitHub CLI 向 origin 提交一次只构建的 Actions 运行。工作流使用 Linux、macOS 和 Windows 主机，生成 Android 三种 ABI、未签名 iOS IPA、两种架构的 Linux 和 macOS 包、Windows x64 安装版及便携版、Web、用户脚本和浏览器扩展。在 Actions 本次运行的 Artifacts 下载。不会创建标签或发布 Release。

运行前确认当前分支是 main 或 next，工作区干净，HEAD 已推送到 origin，远端已包含新版工作流。构建沿用仓库的 Android 签名 secrets。普通推送和未勾选 build_only 的手动运行继续使用语义发布流程。

## 本地构建

使用支持稀疏检出的 Git 和 .fvmrc 指定的 Flutter，安装对应平台工具链。优先使用仓库的 FVM 链接。没有全局 Dart 时，用 `.fvm/flutter_sdk/bin/dart` 运行入口。无需预先修改 SDK、清理 Pub 缓存或生成 protobuf。

| 命令 | 产物 |
| --- | --- |
| `dart tool/build.dart android` | 三种 ABI 的 APK，沿用 android/key.properties 和相对 android/app 的密钥路径 |
| `dart tool/build.dart ios` | 未签名的 iPhone 应用，安装到真机前需重签 |
| `dart tool/build.dart macos` | macOS 应用 |
| `dart tool/build.dart linux` | 当前架构的 Linux bundle |
| `dart tool/build.dart windows` | Windows x64，使用新版 libmpv 和 Direct3D 11 |
| `dart tool/build.dart web` | build/web，供扩展打包共用 |

原生输出位于 `.dart_tool/pili/<目标>/build/`。每次执行会重建该目标目录，先移走需要保留的产物。构建使用工作区当前源码，包含未提交、未被忽略的文件。设置 RELEASE_VERSION 可模拟发布版本。CI 另行处理签名、安装器与归档。

追加 `--prepare` 只生成独立工程，之后可进入该目录运行 Flutter 命令。追加 `--test test/fullscreen_layout_test.dart` 可执行指定测试，Web 使用 Chrome。首次构建需联网下载 Fork。后续可用 `--offline` 复用源码并让 Pub 离线解析，原生工具仍可能需要网络。

## 本地评论推理

除 Web 外，构建机需要安装 Rustup、curl 和目标平台的编译工具链。无需预装模型。在项目根目录执行原有构建命令，Flutter 原生资源钩子自动使用 [Rust 工具链声明](../packages/anti_deepseek/rust/rust-toolchain.toml) 的版本和目标，Cargo 按锁文件构建应用自带的推理代码。首次使用会下载编译工具、依赖和通用运行时。Web 沿用普通屏蔽规则，不加载原生库或弹出模型下载询问。

[构建钩子](../packages/anti_deepseek/hook/runtime.dart) 按平台下载官方 CPU 版 ONNX Runtime，校验 SHA-256 后提取当前架构，缓存也要通过校验。Android 使用 Maven 的 AAR，iOS 链接 NuGet 中的静态框架，桌面端使用官方发布归档。为保留原来的最低系统版本，macOS 使用 1.19.2，iOS 使用 1.20.1，其他平台使用 1.23.2。所有平台统一使用 API 19。发版前还需核对运行时更新、支持的系统版本和上游许可。

本地构建入口会在打包后[检查实际产物](../tool/check_review_artifact.dart)，拒绝模型文件、旧推理框架，以及原生清单与文件不对应的包。Android 按 APK 中的实际 ABI 分别检查。直接用 Flutter 做增量构建时也可以运行 `dart tool/check_review_artifact.dart macos <应用目录.app>` 或 `dart tool/check_review_artifact.dart android <文件.apk>`。如果从自带权重的旧版升级开发环境，Xcode 可能在应用目录里保留已从清单移除的框架。可使用标准构建入口的独立输出目录重建。

应用包中没有评论模型权重。版本、文件名、大小和摘要见[下载清单](../lib/features/replies/domain/model_catalog.dart)。应用只在用户选择下载或检查更新时请求上游资源，不复用登录客户端。测试文件准备和检查入口见[测试说明](testing.md)。

## 依赖来源

`tool/forks/lock.json` 记录四个 GitHub Fork 的完整提交、上游基线和包路径。构建按提交稀疏检出到 `.dart_tool/pili-forks/`，校验工作区和许可证，再通过独立工程的 dependency_overrides 引用。首次构建后可用 `dart tool/check_build.dart --sources --offline` 检查已缓存的全部变体，缺失时去掉 `--offline`。缓存被改动时构建会停止。

- [Flutter](https://github.com/wenxig/pilinara-flutter) 提供 framework-common、framework-android 和 framework-ios。官方 SDK 提供引擎和工具，框架包来自相同基线的 Fork。Flutter 版本和提交任一不匹配都会停止构建。
- [Flutter Packages](https://github.com/wenxig/pilinara-packages) 提供三个 Material 分支和 cupertino-ios。其他平台使用锁定的官方 Cupertino 包。
- [Plus Plugins](https://github.com/wenxig/pilinara-plus-plugins) 的 device-ios 按 SDK 版本保护 iOS 26.1 API。
- [图片缓存](https://github.com/wenxig/pilinara-image-cache) 的 cache-web 用 BigInt 实现 64 位散列，平台接口及其许可证随同一提交检出。

应用自己的 iOS 手势、极验及 Windows 适配器位于 `tool/variants/`。Windows 的七个 media-kit 依赖必须使用同一提交。

## 自动同步上游

四个 Fork 各自使用独立的默认分支 `pilinara-sync`，存放同步程序、该仓库的配置和 Actions 工作流。源码在各自的定制分支，初始提交由主仓库锁定。定时任务使用每个 Fork 自己的 GITHUB_TOKEN，不需要跨仓库写入凭据。

每天北京时间 11:17，Fork 的 Sync upstream packages 工作流检查 Flutter stable、Material / Cupertino / device_info_plus 最新正式版标签和原图片缓存 Fork 的 develop。可从任一 Fork 的 Actions 手动运行。程序仅合并对应包目录，以提交说明中的 `Upstream: <完整提交>` 作为三方合并基线。图片缓存同时合并接口包。它不会执行上游代码或导入上游工作流。

- 第一次有变化时从定制分支生成 `sync/<分支名>`，之后沿该候选分支继续同步。无变化不创建提交。需要追加定制时，基于当前候选分支修改并保留 Upstream 行。
- 冲突会在 Actions 日志列出，受影响的分支保持原样。处理冲突时用上次基线、当前定制代码和新上游进行三方合并，保留定制行为和许可证。提交说明末尾写入新的 Upstream 行，推到对应候选分支，再运行同步检查。
- 主仓库 `tool/forks/sync.py` 和 `tool/forks/upstream.yaml` 是 Fork 端程序和工作流的源文件。修改后需要分别部署到各 Fork 默认分支的 `sync.py` 和 `.github/workflows/upstream.yaml`。增减分支时也要更新对应 Fork 根目录的 `lock.json`，仅保留该仓库的条目。

主仓库的 Verify fork updates 工作流进入默认分支且 next 包含构建工具后，每天北京时间 12:47 检查 next 的锁文件。在独立任务中检查各变体的基线一致性、定制源码、移动端工程准备和 Web Release 编译。通过后重新核对候选摘要，推送 `deps/forks-<摘要>` 分支并尝试创建面向 next 的 PR。若仓库禁止 Actions 创建 PR，可从任务摘要中打开比较链接。合入前正式构建保持使用原有提交。原生安装包仍需在对应平台验证。

本地可在干净的开发分支运行 `python3 tool/forks/propose.py` 生成升级差异，需要 Git 和已登录的 GitHub CLI。确认 .fvmrc 对应的 SDK 已安装，再运行 `dart tool/check_build.dart --sources` 和目标构建。脚本本身不提交或推送。
