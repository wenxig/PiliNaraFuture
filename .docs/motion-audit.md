# 交互动效审查

从 `80404bc5a` 的交互组件出发。Dart 语法树扫描不含协议和生成文件。检测到 177 个 `GestureDetector`，其中 159 个声明了 `onTap`，还检测到 161 个 `InkWell`、177 处标准对话框调用、42 处标准底部面板调用。这里只计实例声明和调用位置。同一个组件可以呈现几千行，有的手势区也有手势子节点。这些数字不能相加当作用户体验覆盖率。

现有 Material 3 主题已有按钮反馈、转场曲线、列表展开、加载图形和减弱动态效果支持。下表中的频率按使用情境估计，没有采集个人操作轨迹。风险来自源码审查，实际流畅度另看同条件录制。

## 优先检查的交互

| 优先级 | 位置及现状 | 目的与频率 | 建议与开销控制 |
| --- | --- | --- | --- |
| 1 | `common/widgets/pip_window.dart` 421、463、512、559 行，缩放、拖动与归位同时改变布局位置和大小，整个小窗参与构建 | 保持视频和触点连续，每次进入或拖动小窗 | 拖动直接跟手，释放只在靠近边缘时顺速度吸附。位移用绘制变换，真实尺寸在缩放停下后提交。归位沿原矩形 280 ms，以 `AppMotion.drawer` 收束。分别计数视频子树布局和重建 |
| 2 | `pages/setting/widgets/searchable_picker.dart` 79、96 行，宽屏与窄屏分别进入普通对话框和底部面板，缺少符合触发位置的过渡 | 空间关系，设置和选择器偶尔使用 | 居中对话框从 0.96 倍淡入，提供触发坐标的选择器沿来源展开。200 ms 进入，160 ms 返回。底部面板 240 ms 进入、200 ms 返回，保留原生拖动、焦点和键盘避让 |
| 3 | `pages/video/introduction/ugc/view.dart` 288、295、921 行，复制编号、进入作者页直接接收点击 | 即时确认，常用 | 按下缩至 0.97 倍，沿用按压弹簧，主要位移在 140 ms 内结束。触发滚动或多指时归位。保留文字选取和复制，不给整段正文增加缩放 |
| 4 | `pages/rcmd/view.dart` 101、159 行，骨架、首批内容、空态直接替换，删除按旧下标执行 | 减少跳变，首次加载或主动移除时 | 首批内容整体淡入 160 ms，删除按数据身份执行。按需收合 200 ms。后续滚入、分页、刷新已有内容不重复播放入场，不额外保留第二份长列表 |
| 5 | `common/widgets/count_transition.dart` 11–30 行，增加和减少都从下方出现，旧值仅淡出 | 状态辨识，显式点赞和收藏时 | 根据数值增减决定方向，位移为行高的 12%，进入 160 ms、淡出 100 ms。旧值不参与读屏。仅在可见文案发生变化时切换 |
| 6 | `pages/ai_chat/view.dart` 273、321 行，连续输出会反复重启 200 ms 滚动 | 保持阅读位置，每条长答可能更新数百次 | 主动点击回到末尾用 200 ms 减速。连续输出仅维持已贴底位置，读者一旦接手立即交还控制，不给字词逐个加动画 |

常规减速曲线沿用 `AppMotion.out`（0.23, 1, 0.32, 1），双向变化用 `AppMotion.move`（0.77, 0, 0.175, 1），抽屉用 `AppMotion.drawer`（0.32, 0.72, 0, 1）。系统减弱动态效果下保留触点跟随、颜色和必要状态，取消空间飞行、惯性和循环，切换采用静态终态或不超过 100 ms 的局部淡变。

## 不增加额外运动的位置

- `common/widgets/loading_widget/m3e_loading_indicator.dart` 已有进度图形及系统减弱处理，叠加外层循环无法传达新信息。
- `pages/setting/pages/performance.dart` 98 行已有录制状态切换。测量中让原始指标逐项滚动会干扰阅读和测量。
- `pages/ai_chat/view.dart` 321 行的回答正文需要稳定，内容流入时不在字词上增加入场或闪烁。
- `pages/video/view.dart` 的键盘方向键和播放器每秒进度更新优先准确，按键重复时不排队运动。
- `pages/rcmd/view.dart` 181 行的每个骨架不单独启动计时器。相同占位共享时钟，避免随行数增加负担。

优先把视频小窗的位移和布局分开验证。其余工作通过公共组件落实，保留相同的操作、快捷键和可访问性语义。此文记录实施前观察，最终效果以测试与录制结果为准。

## 设计组件接入后的复查

运行 `.fvm/flutter_sdk/bin/dart tool/check_architecture.dart`，报告中 `motion.calls` 列出常用组件调用数，`motion.manualTaps` 列出应由人检查的自定义点击手势位置。语法树检查会拒绝在设计组件外重新直接创建标准对话框、标准模态底部面板和 AnimatedSize。这里只检查可见的调用语法，不解析函数别名或运行时生成的控件。

在 `b31fb7626` 的应用代码中，148 个自定义点击目标使用 PressTarget。长按、右键、透明留白和键盘激活有单独的回归测试。另有 161 处 InkWell 使用 Material 反馈。177 处标准对话框、3 处需要等待退出或直接操作路由的对话框以及 42 处标准模态底部面板统一了入口。标准对话框沿用框架的正反向同一时长，均为 200 ms。能取得小型触发元素的几何信息时沿来源轻微放大，只有页面上下文时从中心展开。

以下 11 个位置保留直接处理点击的能力。

- 视频小窗、短视频内容、投币滑动区、相关视频拖动区同时处理缩放、双击、长按或拖动。独立缩放手势区会改变对齐关系。
- 相关视频面板的外层遮罩、AI 聊天和视频总结的两个关闭把手只负责退出，反馈来自整块面板。
- 视频详情页的折叠标题区域、整幅封面和收起后的播放浮层由标题展开、共享元素或播放状态反馈，避免整页按压缩放。
- 截图预览使用对话框转场和独立保存快捷键。保留图像原始比例和焦点。

## 交互覆盖复查

本轮把原计划的 18 类交互拆成可复查的动作。每类都已有具体的组件和行为测试。对不同平台、布局和无障碍组合的实际覆盖，还需要结合设备走查。不能由下表推断每个页面都达到了某个帧率，或把控件的调用次数当作用户操作次数。

| 交互类别 | 正常模式、退出或中断、减弱动态效果 | 代表性回归文件，路径从 test 开始 |
| --- | --- | --- |
| 按钮 | 自定义目标在按下时反馈，拖动或被移除时释放。减弱时保留必要状态 | animation/press_feedback_test.dart |
| 视频封面 | 对应入口展开与收回，首帧未就绪时保留封面。减弱时关闭空间飞行 | animation/route_motion_test.dart、animation/first_frame_test.dart |
| 导航 | 保留用户选定的转场，原生路径支持交互返回。减弱时取消额外位移 | design/page_motion_test.dart、router/route_accent_test.dart |
| 主导航 | 指示器、工具栏和正文让出的空间同步。反向时从当前位置继续 | animation/navigation_test.dart、common/widgets/main_layout_test.dart |
| 标签 | 页面滑动与标签切换共用控制器，响应运行中的系统偏好变化 | design/tabs_motion_test.dart |
| 对话框 | 从可用触发点或中心进退，减弱时立即就位 | design/modal_motion_test.dart |
| 底部面板 | 保留 Material 拖动、松手和键盘避让。减弱时跳过额外转场 | design/action_sheet_test.dart、design/modal_motion_test.dart |
| 侧边面板 | 手指接管、撤回与关闭，宽屏时协调底页。减弱时不平移底页 | design/panel_test.dart、design/edge_dismiss_test.dart |
| 列表变化 | 推荐网格按条目身份重排，保留重复项与可见位置。普通分页不逐项重播 | design/grid_motion_test.dart、presentation/order_page_test.dart |
| 点赞、收藏、投币 | 点按、长按三连和滑动取消分别处理，减弱时保留触发阈值 | features/video/triple_input_test.dart、pages/video/coin_choice_test.dart |
| 数字 | 按增减方向切换，缩写相同不动，退出值不参与读屏 | animation/counts_test.dart |
| 搜索 | 搜索框和结果页按路由衔接，已过期建议不可点击，减弱时直接切换 | router/search_motion_test.dart、features/search/suggestions_test.dart |
| 图片 | 缩放过程中允许反向，拖动松手可回弹或关闭。减弱时保留触点跟随 | animation/gallery_test.dart、animation/zoom_test.dart |
| 加载 | 首次内容、空白与失败切换，翻页保留原列表。减弱时停止骨架循环 | design/load_transition_test.dart、animation/skeleton_test.dart |
| 设置 | 选择、折叠与面板可中断，隐藏内容放弃输入。减弱时跳过伸缩 | animation/selection_test.dart、design/motion_size_test.dart |
| 播放器 | 控件、缩略图与手势提示同步，选集按实际布局定位。减弱时停止引导与滚动补间 | features/player/seek_preview_test.dart、features/video/episode_scrolls_test.dart |
| 小窗 | 拖动和缩放只更新展示位置，控件淡出就让出输入，交接后不重复释放 | features/player/window_geometry_test.dart、animation/pip_test.dart、pip_lifecycle_cleanup_test.dart |
| 主题 | 明暗主题共享设置快照，色彩随切换过渡，减弱时使用零时长 | design/theme_test.dart、animation/tokens_test.dart |

交互复查中保留了几个例外。跟手拖动、按键重复以及播放时钟使用直接更新。配置了自定义动画的路由沿用用户选择。时间、倒计时、网络速度和性能报告等高频信息不加数字滚动。系统输入法、原生播放器窗口及操作系统手势仍由对应平台控制。

`4c652328c` 的语法树复查记录了 147 个 PressTarget、6 个 PressFeedback、160 个 InkWell、26 处 AppTabController 和 6 处 AppTabs。177 处标准对话框、3 处直接操作路由的对话框及 42 处标准底部面板仍通过公共入口调用。全屏布局编辑器另有一个需要键盘焦点的全屏弹层，显式跟随系统减弱设置。复核的 11 处自定义点击手势与上节一致。列表加载还检查了 72 处 AppRefresh 和 42 处 resultsSliver。全部计数均按调用点统计。

## 收尾版本的覆盖范围

在 `9ce5bdf33` 上，按 `build/architecture.json` 的 `motion.calls` 统计。覆盖复查表的 18 类交互共引用 33 个测试路径。这里的调用点数只反映共享原语的使用范围，无法证明所有页面、设备与输入组合逐个通过。

| 入口 | 业务代码调用点 |
|---|---:|
| 按压目标 PressTarget / 局部反馈 PressFeedback / Material InkWell | 148 / 8 / 155 |
| 普通对话框 / 有返回时序要求的独立路由 / 底部面板 | 179 / 4 / 41 |
| AppTabController / AppTabs | 25 / 7 |
| AppRefresh / resultsSliver | 69 / 42 |
| MotionSize / EntryFade / Reveal / CountTransition | 26 / 23 / 9 / 8 |
| 共享元素 Hero / 重排 ReflowGrid | 15 / 2 |

门禁仍列出 9 个文件中的 11 处自定义点击。逐个查看后保留了小窗缩放、投币滑动、截图保存预览、视频总结和 AI 对话的两个把手、Shorts 多重手势、简介展开、视频页两个播放区域和相关视频面板的两个滑动区域。自由布局编辑器需要独立焦点，使用显式检查系统减弱设置的全屏弹层。

新增加的字幕避让在用户拖动时把控制权交给手势，保留双语样式并限制可用空间。方向键的快进、后退、音量和键盘三连在失焦、切片或离开页面时取消。触摸和键盘的操作阈值不跟随动画时长缩短。相关验证见[字幕](../test/features/subtitles/surface_test.dart)、[键盘](../test/features/player/keyboard_test.dart)、[三连](../test/features/video/triple_input_test.dart)和[真机拖动](performance/paired/scrub-phone.md)。
