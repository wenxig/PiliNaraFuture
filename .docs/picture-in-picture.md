# 播放器小窗的交接与回收

## 谁有权控制播放

视频和直播分别提供 [MiniPlayerSource 与 LiveMiniPlayerSource](../lib/playback/mini_player.dart)。视频通过类型、稿件、分 P、剧集和季来辨识，直播通过房间号辨识。导航层负责判断目标是恢复已有会话，还是由新内容接管。实际所有权按对象身份检查，即使两次打开的是同一视频，旧回调也不能关闭新会话。

[MiniPlayerOverlay](../lib/features/player/presentation/overlay.dart) 只为当前来源创建一个附着对象。它先向来源申请保留句柄，再向播放器登记小窗。进入失败、根浮层不存在或首帧前被关闭时，也会走同一套释放流程。页面和浮层分别持有自己的句柄，页面销毁后播放可以继续。

退出分为恢复页面、取消进入、被抢占和主动关闭。停止时先清除当前所有者并解绑窗口，再通知来源。浮层还在绘制时，等真实卸载后才归还保留句柄。播放器用独立标记识别新旧窗口，避免同帧发生关闭和重新打开时误解绑。最终释放发生在最后一个持有者退出时。

## 动画与布局

[转场协调器](../lib/features/player/presentation/window_transition.dart) 管理隐藏、进入、活动和恢复四个阶段。点击恢复时立即以收起前的矩形为目标，页面量得新位置后再修正。若在进入途中点击，沿用当前绘制位置。归位动画结束和页面就绪两个条件同时满足，才移除浮层并显示页面播放器。恢复超时会回到可操作的小窗。

[窗口几何](../lib/features/player/presentation/window_geometry.dart) 负责拖动、缩放、收起和贴边，按可用边界修正位置。[窗口组件](../lib/features/player/presentation/window.dart) 持有动效和手势资源，播放器内容留在独立子树中。调试拖动掉帧时可对照[小窗构建与布局计数](performance-recording.md)。

## 桌面窗口

[PlayerWindow](../lib/platform/desktop/player_window.dart) 在进入桌面小窗前保存主窗口的位置、大小、最小尺寸、比例、置顶状态和需要切换的标题栏样式。小窗内的移动、调整大小和还原过程都不写入普通窗口配置。退出时先解除视频比例，再恢复原值。下一次进入使用上一次小窗的位置，横竖方向切换时优先保留长边。只使用成对的有效解码尺寸或视频元数据。

小窗强制置顶，返回播放页时恢复用户刚才的置顶选择。播放器的最后一个持有者释放时会退出小窗并撤销本次会话的置顶变更。重复释放或不同来源的退出不修改正在播放的窗口。窗口尺寸与异常恢复用[原生窗口替身测试](../test/platform/player_window_test.dart)，系统合成器如何执行尺寸请求仍取决于桌面环境。

## 系统画中画

[平台交接](../lib/plugin/pl_player/controller.dart) 使用当前解码器状态。Android 31 及以上按自动进入设置、当前路由和应用内小窗到系统画中画的偏好更新策略。较低版本通过离开应用的系统回调判断当前视频和小窗。iOS 在能力可用且纹理就绪时传入纹理、画面尺寸与播放状态。应用内浮层用例无法验证系统是否实际接管视频。

## 后台只听与恢复

[应用根组件](../lib/runtime/app_host.dart) 只转发一次生命周期。页面和浮层即便在转场中同时存在，也共享同一份暂停与恢复权限。用户暂停、换片或切换所有者后，之前的恢复权限失效。Android 和 iOS 的系统画中画事件都接入[移动端播放控制](../lib/app/playback.dart)，iOS 仍单独呈现原生视频纹理。

[BackgroundAudio](../lib/playback/background_audio.dart) 在进入后台时只启动一次 10 秒倒计时，到期重新核对播放状态、偏好、内容类型、音轨和系统画中画。播放页和直播间的手动只听也由当前会话处理，切回视频时优先复用已有视频轨。缺少视频轨或直播切换时重新请求当前内容。手动选择只听后，生命周期变化不会替用户切回视频。自动只听时回到前台或进入系统画中画，点播先监听解码器的新画面参数，再请求切回视频轨。已缓存的尺寸不足以确认恢复。4 秒内无有效事件且仍在播放或缓冲时，按待定位的目标或实际播放位置重新打开媒体。最后才会调用当前 [MediaOwner](../lib/playback/ownership.dart) 的重新加载动作。直播和在只听状态下换过源的视频直接交给当前所有者重新加载。

当前会话拥有倒计时、恢复请求和画面订阅。换片、退出及手动切换会使旧请求失效。性能录制中的「从后台只听恢复画面」记录恢复命令流程，重新打开媒体的阶段可在其子事件中查看。此耗时不包含屏幕最终显示延迟。

## 复测

执行下方命令，检查重入、恢复超时、抢占与卸载顺序，以及横竖屏、边界、缩放和减弱动态效果。

    ./tool/test.sh --no-pub test/playback/background_audio_test.dart test/platform/pip_events_test.dart test/runtime/lifetime_test.dart test/pip_lifecycle_cleanup_test.dart test/pip_window_scale_test.dart test/common/widgets/pip_window_test.dart test/features/player/window_geometry_test.dart

设备验证时分别从播放页和应用内小窗退到后台。检查原生窗口能否进入、恢复后是否仍保持进度，以及关闭后是否还残留音频或媒体通知。
