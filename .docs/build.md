# 多平台构建

在仓库根目录执行 `dart tool/build.dart all`，或使用 `vp run build`。该命令通过已登录的 GitHub CLI 向 origin 提交一次只构建的 Actions 运行。工作流使用 Linux、macOS 和 Windows 主机，生成 Android 三种 ABI、未签名 iOS IPA、两种架构的 Linux 和 macOS 包、两套 Windows 安装版及便携版、Web、用户脚本和浏览器扩展。在 Actions 本次运行的 Artifacts 下载。不会创建标签或发布 Release。

运行前确认当前分支是 main 或 next，工作区干净，HEAD 已推送到 origin，远端已包含新版工作流。构建沿用仓库的 Android 签名 secrets。普通推送和未勾选 build_only 的手动运行继续使用语义发布流程。

## 本地构建

使用 Git 和项目指定的 Flutter 3.50.2，安装对应平台工具链。优先使用仓库的 FVM 链接。没有全局 Dart 时，用 `.fvm/flutter_sdk/bin/dart` 运行入口。无需预先修改 SDK、清理 Pub 缓存或生成 protobuf。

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

追加 `--prepare` 只生成独立工程，之后可进入该目录运行 Flutter 命令。追加 `--test test/fullscreen_layout_test.dart` 可执行指定测试，Web 使用 Chrome。`--offline` 传给 Pub，首次解析 Git 引用和下载原生工具仍可能需要网络。

## 维护依赖

构建入口先按 pubspec.lock 解析依赖，从生成的 package_config.json 获取包目录。仅复制需要的源码到目标工程，再用该工程的 dependency_overrides 让 Pub 解析本地包。SDK、已下载的包和根工程配置保持原样。

vendor 按 common、mobile、目标名的顺序提供完整源码文件。同一路径由最后一层决定。app 子目录仅替换小型应用适配器。common 也保留曾被特定平台改写的原版文件，避免旧 SDK 中残留的手势行为影响桌面或 Web。

- Flutter 基线为 3.50.2，Material 为 1.12.0，Cupertino 为 1.1.7。升级时对照新旧上游源码逐文件合并，检查同名平台文件，同步更新入口的版本与提交校验。
- iOS 通过独立工程添加极验插件，启用底部面板返回手势。device_info_plus 按编译 SDK 版本保护 iOS 26.1 API。SceneDelegate 保留 Swift 编译器版本判断。CI 使用 Xcode 26.3。
- Windows NewLibmpv 的七个 media-kit 依赖必须使用同一提交，配套的播放器适配器位于 vendor/windows-NewLibmpv/app。
- Web 的缓存散列使用 BigInt 模拟有符号 64 位运算。更换缓存仓库提交时应与原生结果比对。
- 执行 `dart tool/check_build.dart` 检查目标配置。完整编译仍需对应主机。
