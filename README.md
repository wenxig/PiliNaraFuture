<h1 align="center">
  <img src=".docs/readme/panorama.svg" width="100%" alt="PiliNaraFuture">
</h1>

<p align="center">
  <strong>能把弹幕一起倒回去的第三方 B 站客户端</strong>
</p>

<p align="center">
  <a href="https://github.com/wenxig/PiliNaraFuture/releases/latest"><strong>下载稳定版</strong></a>
  · <a href="https://github.com/wenxig/PiliNaraFuture/releases">所有版本</a>
  · <a href="CHANGELOG.md">更新记录</a>
  · <a href="https://github.com/wenxig/PiliNaraFuture/issues/new/choose">反馈问题</a>
</p>

PiliNaraFuture 支持 Android、iOS、Windows、macOS、Linux 和浏览器。你可以重温老视频里的满屏弹幕，把全屏按钮挪到拇指够得着的地方，也可以关掉画面听视频，或让手机把专栏读给你听。

## 拖回去，再看一遍

列车驶过海边，「这班车我坐过」快要飘出画面。把进度条从第 8 秒往回拖到第 5 秒，那句话也回到了屏幕右边。

![回拖示意。列车退回左边，向左滚动的黄色弹幕退回右边，白色顶端弹幕保持原位。](.docs/readme/scrub.svg)

普通播放和全弹幕模式下，已加载的弹幕都会沿原来的轨迹前进或后退。松手确认跳转，取消则回到实际播放位置。暂停时也能慢慢找。

想看视频刚发布时的讨论？在播放器的弹幕设置里选择「下载历史弹幕」，打开「全弹幕播放」。同一句话有一百人发过，只要 ID 不同，就会保留一百条。到「我的 → 弹幕管理」可以续传、更新或批量导出 XML。

## 选一个适合你的版本

打开[稳定版下载页](https://github.com/wenxig/PiliNaraFuture/releases/latest)，展开 **Assets**，按文件名选择安装包。本文介绍当前分支的功能，部分功能可能尚未进入稳定版。

- **Android**　大多数新手机选 `arm64-v8a.apk`。32 位 ARM 设备选 `armeabi-v7a.apk`，64 位 x86 设备选 `x86_64.apk`。
- **iPhone 和 iPad**　按[订阅说明](.docs/ios-altstore.md)添加 AltStore 或 SideStore 软件源。手动下载的 `unsigned.ipa` 需要自行签名。
- **Windows**　选 `setup.exe` 安装，或解压 `portable.zip` 直接运行。
- **macOS**　Apple 芯片选 `arm64.dmg`，Intel 芯片选 `x86_64.dmg`。
- **Linux**　按处理器选择 `amd64` 或 `arm64`，再选 AppImage、deb、rpm 或 tar.gz。
- **浏览器**　用脚本管理器安装 `.user.js`，打开 B 站主站原网址即可使用，应用已包含在脚本中。也可选 Chrome 或 Firefox 扩展包，或用 Web 压缩包自行部署。

> **Android 旧版升级**　如果提示签名不一致，先在旧版「关于 → 导入/导出所有数据」中备份。确认备份文件已保存，再卸载旧版。安装后从同一入口恢复。

## 按你的习惯看

**把播放器调顺手。** 在视频全屏时打开「⋯ → 编辑播放器布局」。可以按分区排列，也可以选「自由摆放」，长按按钮拖到中线、边缘或其他按钮旁。「对齐吸附」能单独关闭，横屏和竖屏的布局分别保存。系统开启减少动态效果后，页面切换和控件反馈也会跟着简化。

**换个方式接着看。** 给不同 UP 主设定常用倍速，给双语字幕分别调字号。出门前缓存整组视频，离线也能看弹幕密度。通勤时切到只听模式，或者打开专栏点「听书」，边听边跟着高亮段落读。

**找到想看的讨论。** 刷 Shorts 时可以直接回复评论。长对话可以展开成评论树。点评论区的漏斗，能查看被过滤的原文和原因。关键词、黑名单和带货规则可独立使用。手机和桌面端还可以在「设置 → 评论与消息 → AI 评论过滤」里下载本地模型或关闭检测。误判时点「平反」。

**边看直播边翻聊天记录。** 宽屏下可以调整聊天栏宽度，或先把它收起来。往上翻消息时，列表会停在你读到的位置。回到底部就能接着看新消息。

<details>
<summary><strong>哪些内容会发给其他服务？</strong></summary>

- 选择云端朗读会把文章正文发给相应的语音服务。Android、iOS 和 macOS 也支持系统朗读。
- 使用 Codex 总结视频时，视频上下文和提问会发送给 OpenAI。评论过滤在本机运行。
- 网页端的转发服务可能收到登录凭据，请只用你信任的服务。反馈问题时请删去 Cookie、令牌和账号信息。

</details>

## 在自己的设备上测一次

在设置里搜索「性能录制」，开始后照常刷几页推荐、播放视频或拖动进度条。回到设置停止录制，就能看到帧耗时和各步操作花了多久。记录只留在本机，可以主动导出脱敏文字或 JSON。[查看录制步骤](.docs/performance-recording.md)

下图来自同一部 OnePlus PYN110。每列记录一对启动用时，从进程重启计时到系统显示应用窗口。15 组交替测试中，窗口显示时间的中位数从 **937 毫秒降至 809 毫秒**。

![启动实测。15 组中复测用时均较短。空心圆代表原版，方块代表复测，虚线标出各自中位数。](.docs/readme/startup.svg)

这组数据来自开发期间的真机测试。窗口出现后，内容加载还需要时间。滚动复测中，按 120 Hz 的帧预算计算，仍有 1.67% 的帧超时，尚未达到低于 1% 的目标。[完整报告、测试版本与原始记录](.docs/performance.md)

## 参与开发

项目使用 Flutter，版本锁定在 [.fvmrc](.fvmrc)。按[构建说明](.docs/build.md)准备目标平台的工具链和依赖后，在仓库根目录运行以下命令。

```sh
# 构建 Android 应用
.fvm/flutter_sdk/bin/dart tool/build.dart android

# 运行测试
./tool/test.sh --no-pub
```

[客户端架构](.docs/architecture.md) · [弹幕时间线](.docs/danmaku-playback.md) · [动效与无障碍](.docs/motion-audit.md) · [测试指南](.docs/testing.md) · [接口约定](.docs/api-sources.md)

感谢 [PiliNara](https://github.com/Starfallan/PiliNara)、[PiliPlus](https://github.com/bggRGjQaUbCoE/PiliPlus) 和所有贡献者。PiliNaraFuture 采用 [GNU GPL v3](LICENSE) 开源。
