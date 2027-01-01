# 播放器小窗的交接与回收

## 谁有权控制播放

视频和直播分别提供 [MiniPlayerSource 与 LiveMiniPlayerSource](../lib/playback/mini_player.dart)。视频通过类型、稿件、分 P、剧集和季来辨识，直播通过房间号辨识。导航层负责判断目标是恢复已有会话，还是由新内容接管。实际所有权按对象身份检查，即使两次打开的是同一视频，旧回调也不能关闭新会话。

[MiniPlayerOverlay](../lib/features/player/presentation/overlay.dart) 只为当前来源创建一个附着对象。它先向来源申请保留句柄，再向播放器登记小窗。进入失败、根浮层不存在或首帧前被关闭时，也会走同一套释放流程。页面和浮层分别持有自己的句柄，页面销毁后播放可以继续。

退出分为恢复页面、取消进入、被抢占和主动关闭。停止时先清除当前所有者并解绑窗口，再通知来源。浮层还在绘制时，等真实卸载后才归还保留句柄。播放器用独立标记识别新旧窗口，避免同帧发生关闭和重新打开时误解绑。最终释放发生在最后一个持有者退出时。

## 动画与布局

[转场协调器](../lib/features/player/presentation/window_transition.dart) 管理隐藏、进入、活动和恢复四个阶段。点击恢复时立即以收起前的矩形为目标，页面量得新位置后再修正。若在进入途中点击，沿用当前绘制位置。归位动画结束和页面就绪两个条件同时满足，才移除浮层并显示页面播放器。恢复超时会回到可操作的小窗。

[窗口几何](../lib/features/player/presentation/window_geometry.dart) 负责拖动、缩放、收起和贴边，按可用边界修正位置。[窗口组件](../lib/features/player/presentation/window.dart) 持有动效和手势资源，播放器内容留在独立子树中。调试拖动掉帧时可对照[小窗构建与布局计数](performance-recording.md)。

## 系统画中画

[平台交接](../lib/plugin/pl_player/controller.dart) 使用当前解码器状态。Android 31 及以上按自动进入设置、当前路由和应用内小窗到系统画中画的偏好更新策略。较低版本通过离开应用的系统回调判断当前视频和小窗。iOS 在能力可用且纹理就绪时传入纹理、画面尺寸与播放状态。应用内浮层用例无法验证系统是否实际接管视频。

## 复测

执行下方命令，检查重入、恢复超时、抢占与卸载顺序，以及横竖屏、边界、缩放和减弱动态效果。

    ./tool/test.sh --no-pub test/pip_lifecycle_cleanup_test.dart test/pip_window_scale_test.dart test/common/widgets/pip_window_test.dart test/features/player/window_geometry_test.dart

设备验证时分别从播放页和应用内小窗退到后台。检查原生窗口能否进入、恢复后是否仍保持进度，以及关闭后是否还残留音频或媒体通知。
