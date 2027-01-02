<p align="center">
  <img src="assets/images/logo/logo.png" width="180" height="180" alt="PiliNaraFuture 应用图标">
</p>

<h1 align="center">PiliNaraFuture</h1>

<p align="center">一款支持手机、桌面和浏览器的第三方 B 站客户端</p>

<p align="center">
  <a href="https://github.com/wenxig/PiliNaraFuture/releases/latest"><strong>下载稳定版</strong></a>
  · <a href="https://github.com/wenxig/PiliNaraFuture/releases">所有版本</a>
  · <a href="CHANGELOG.md">更新记录</a>
  · <a href="https://github.com/wenxig/PiliNaraFuture/issues/new/choose">反馈问题</a>
</p>

<p align="center">
  <img src=".docs/readme/merge.png" width="32%" alt="弹幕合并的时间窗口、例外和显示设置">
  <img src=".docs/readme/align.png" width="32%" alt="全屏播放器自由摆放时的中线和吸附参考线">
  <img src=".docs/readme/speed.png" width="32%" alt="倍速列表、长按倍速和作者专属倍速设置">
</p>

## 主要功能

- **弹幕回放**　拖动进度条时，已加载的弹幕会沿原来的轨迹前进或后退，暂停时也能看。下载历史弹幕并开启「全弹幕播放」，就能把不同时期的讨论放在一起看。即使文字相同，ID 不同的弹幕也会分别保留。在「我的 → 弹幕管理」中可以续传、更新或导出 XML。
- **自定义播放器**　在全屏菜单里选「编辑播放器布局」，按分区排列按钮，或切换到「自由摆放」。拖动时可对齐中线、边缘和其他按钮。横竖屏分别保存，吸附可以关闭。
- **播放与收听**　按 UP 主设置倍速，分别调整双语字幕字号，用音量均衡缓和不同视频间的音量差。支持小窗、后台只听、离线缓存和专栏朗读。
- **动态与直播**　浏览关注动态、追番、刷 Shorts、发布投稿。直播间支持切换视角、调整聊天栏宽度，翻看旧消息时会保留阅读位置。
- **评论与过滤**　把楼中楼展开成对话树，点漏斗查看被过滤的评论和原因。关键词、黑名单和带货规则独立生效。手机和桌面端还可以在「设置 → 评论与消息 → AI 评论过滤」里选择七档本地正文模型（默认 neural-lite），也可关闭检测。默认只在正文评分处于临界区间时用可选的头像模型复核。AI 不检测昵称。升级到 2.0 后需要重新下载模型。遇到误判可以点「平反」。
- **外观与操作**　采用 Material 3，支持中英文、深色模式、字体缩放、键盘与读屏操作。页面和控件动效跟随系统的减少动态效果设置。

<details>
<summary><strong>哪些内容会发给其他服务？</strong></summary>

- 选择云端朗读会把文章正文发给相应的语音服务。Android、iOS 和 macOS 也支持系统朗读。
- 使用 Codex 总结视频时，视频上下文和提问会发送给 OpenAI。评论过滤在本机运行。
- 网页端的转发服务可能收到登录凭据，请只用你信任的服务。反馈问题时请删去 Cookie、令牌和账号信息。

</details>

## 下载安装

在[稳定版发布页](https://github.com/wenxig/PiliNaraFuture/releases/latest)展开 **Assets**，按设备选择文件。当前分支的部分功能可能尚未进入稳定版。

- **Android**　大多数手机选 `arm64-v8a.apk`，另有 `armeabi-v7a.apk` 和 `x86_64.apk`。
- **iPhone 和 iPad**　通过 [AltStore 或 SideStore 订阅安装](.docs/ios-altstore.md)，手动安装 `unsigned.ipa` 需要自行签名。
- **Windows x64**　安装版选 `setup.exe`，便携版选 `portable.zip`。
- **macOS**　Apple 芯片选 `arm64.dmg`，Intel 芯片选 `x86_64.dmg`。
- **Linux**　按处理器选择 `amd64` 或 `arm64`，提供 AppImage、deb、rpm 和 tar.gz。
- **浏览器**　用脚本管理器安装 `.user.js`，打开 B 站主站原网址即可使用。脚本已内置完整网页应用。也可下载 Chrome 或 Firefox 扩展，或用 Web 压缩包自行部署。

> **Android 旧版升级**　如果提示签名不一致，先在旧版「关于 → 导入/导出所有数据」中备份。确认文件已保存，再卸载旧版。安装后从同一入口恢复。

## 性能录制

在设置中搜索「性能录制」，开始后照常刷推荐、看视频或拖动进度条。回到设置停止录制，可以查看慢帧和操作耗时，按需导出脱敏文字或 JSON。记录只留在本机。[查看录制步骤](.docs/performance-recording.md)

### 真机性能提升

以下指标按相对降幅从大到小排列。每组以自己的对照值为基准，条形越短越好。

![回拖画齐 5,000 条弹幕从 365.23 降至 32.96 毫秒，滚动超预算帧占比从 4.95% 降至 1.67%，连续换片超预算帧占比从 2.12% 降至 1.64%，启动从 937 降至 809 毫秒，滚动后常驻内存从 470.4 降至 433.3 MiB。](.docs/readme/performance.svg)

启动对照共 15 组，回拖每版测了 3 次，弹幕数据已加载。耗时和内存取中位数，超预算帧占比按 120 Hz 的帧预算复算。图中降幅按展示值计算。

<details>
<summary>展开查看滚动和连续换片的 22 项分项改善</summary>

下图的绿条表示相对降幅，越长说明降幅越大。P95 和 P99 分别表示 95% 和 99% 的样本耗时不超过该值。动态骨架的超预算帧只有 3 帧和 2 帧，比例容易受单帧波动影响。

![滚动和换片分项降幅。一级评论滚动超预算帧占比从 4.51% 降至 0.46%，换片准备阶段最长帧从 188.06 降至 63.16 毫秒。](.docs/readme/performance-details.svg)

</details>

各项对照版本不同，详见[完整报告与原始记录](.docs/performance.md)、[滚动测试](.docs/performance/paired/scroll-final-phone.md)和[连续换片测试](.docs/performance/paired/video-soak-phone-final.md)。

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
