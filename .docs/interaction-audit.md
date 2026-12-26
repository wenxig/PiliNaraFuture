# 全项目交互审查

基线为 `24d849c4f`。按 apple-design 的即时反馈、可取消、运动连续性和无障碍原则审查，保留 Material 3 控件、状态层、现有手势设置和布局。

## 覆盖范围

枚举了 2,144 个已跟踪文件，对 1,825 个源码候选文件做关键词筛查，覆盖 Flutter 主程序、包、原生宿主、Web 和工具。重点人工追踪下列交互的输入、状态更新和最终回调。以下是静态审查结果，未启动应用、联网投币或实际提交点赞。

主程序 1,624 个 Dart 文件中，按构造调用文本匹配到 672 处常用 Material 按钮、179 处 GestureDetector、144 处 InkWell、46 处 showModalBottomSheet。计数可能包含注释和嵌套控件，不代表独立操作数或缺陷数。上一轮主题中的缩放反馈只覆盖继承对应按钮样式的控件。应按具体行为检查自定义手势，避免给滚动区、双击区或已有反馈的控件重复加动效。

## 优先修复

1. **投币提交值可能在确认后改变** · [投币页](../lib/pages/video/pay_coins/view.dart#L538)
   确认后先播放约 400 ms 动画，结束时才读取数量和同时点赞选项。期间箭头隐藏，但 [PageView](../lib/pages/video/pay_coins/view.dart#L317)、[横滑切换](../lib/pages/video/pay_coins/view.dart#L402) 和 [点赞勾选](../lib/pages/video/pay_coins/view.dart#L449) 仍能改值。上滑还会在移动超过 20 像素时直接确认，回拉无法撤回。建议松手确认，确认瞬间校验并冻结参数，动画只展示结果。用模拟回调验证切换一枚到两枚、回拉、取消和重复点击，确保只提交一次且参数与确认时一致。

2. **进度条无障碍调节会跳回开头附近** · [共用进度条](../lib/common/widgets/progress_bar/audio_video_progress_bar.dart#L926)
   拖动结束传毫秒，增减操作传秒。[视频](../lib/plugin/pl_player/widgets/bottom_control.dart#L46)、[音频](../lib/pages/audio/view.dart#L793)、[听书](../lib/pages/article/listen/view.dart#L582) 均按毫秒消费。600 秒媒体从 50% 增加到 55% 时会把 330 秒解释成 330 毫秒。禁用跳转时仍注册增减操作。建议统一走毫秒换算，在只读状态移除操作。验证增减、首尾边界、加载状态和普通触摸拖动。

3. **直播点赞取消后仍可能上报，连续点赞也可能丢失** · [手势绑定](../lib/pages/live_room/view.dart#L1472) · [计数及请求](../lib/pages/live_room/controller_mixin/like.dart#L12)
   按下即累计，取消和抬起都启动 800 ms 上报计时。上一次请求返回时无条件清零，也会抹掉等待期间的新点击。建议仅在点击成功后计数，按下只显示状态层，发送前分离本批数量与新计数。模拟取消、快速连点及延迟响应，检查每批上报数量。

## 手势和输入

4. **Shorts 进度条可能误跳转** · [手势](../lib/pages/shorts/item.dart#L883) · [播放器调用](../lib/pages/shorts/item.dart#L391)
   14 像素高的区域在 onTapDown 时直接 seek，按住再上下翻页可能先改变当前进度。横拖每次更新都会调用播放器。建议扩大透明命中区，轻点在手势确认时提交，拖动实时预览并合并播放器请求。验证慢速竖滑、横拖取消、短视频切换和末端定位。

5. **评分取消后仍会改变草稿** · [评分页](../lib/pages/pgc_review/post/view.dart#L49)
   onTapDown 改分并启用发布，横拖没有取消恢复。建议区分预览和已确认分数，取消时恢复原评分及发布状态。验证已有评分上按住后取消、横拖选择和五星对应十分。

6. **设置滑块的多指操作会互相干扰** · [滑块](../lib/pages/setting/widgets/settings_slider.dart#L87)
   Listener 只维护一个触摸布尔值，任意指针抬起都能提交草稿，任意取消都能回滚。建议记录发起拖动的指针，保持现有键盘提交与预览精度。验证第一指拖动期间第二指抬起或被系统取消。

7. **直播醒目留言宽度可超过预览区** · [宽度调整](../lib/pages/setting/pages/fullscreen_sc.dart#L260) · [直播显示](../lib/pages/live_room/view.dart#L564)
   拖动只限制最小宽度，右边界外继续拖动会累积不可见的宽度，取消时预览值和保存值也可能不同。建议按实际可用宽度限制拖动，取消时恢复起始值。验证窄屏、旋转、连续向右拖动后反向，以及既有超宽配置。

## 动效连续性和减少动态效果

8. **全屏相关视频展开时丢失拖动进度** · [展开逻辑](../lib/plugin/pl_player/widgets/related_picker.dart#L53) · [手势结束](../lib/plugin/pl_player/widgets/related_picker.dart#L102)
   松手判断阈值后清空封面拖动进度，列表由另一控制器从屏幕外滑入。速度只参与是否打开的判断。建议让封面与列表共享连续的展开进度，接续松手速度，允许收起中反向拖动。验证临界距离、快速甩动和中途反向。

9. **小窗缩放和部分翻页仍指定空间动效** · [小窗](../lib/common/widgets/pip_window.dart#L447) · [图库](../lib/common/widgets/image_viewer/gallery_viewer.dart#L447) · [直播聊天](../lib/pages/live_room/widgets/chat_panel.dart#L201)
   这些路径没有显式跟随系统减少动态效果设置。小窗双击的位置与尺寸各用 250 ms，图库及直播翻页各用 200 ms。建议减少动态效果时位置与尺寸同步直达，翻页直接定位，保留选中态。检查系统切换前后、右边缘缩放和窄屏布局，实际时长需在设备上核实。

## 后续抽查

[个人空间](../lib/pages/member/widget/user_info_card.dart#L121) 与 [私信消息](../lib/pages/whisper_detail/widget/chat_item.dart#L205) 集中了自定义点击入口。逐项用 Tab、Enter、读屏和触摸检查可达性、焦点提示与按压状态。保留长按菜单、文字选择、链接跳转及图片缩放。单凭使用 GestureDetector 无法判断是否缺少反馈。
