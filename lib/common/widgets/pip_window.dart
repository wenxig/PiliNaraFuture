import 'dart:async';
import 'dart:math' show max, min;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart'
    show PointerEnterEvent, PointerExitEvent, PointerScrollEvent;
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/app_motion.dart';
import 'package:pilinarafuture/common/widgets/pip_control_button.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/models/play_status.dart';
import 'package:pilinarafuture/services/pip_transition_coordinator.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';

class PipWindow extends StatefulWidget {
  final Widget Function(bool isNative, double width, double height)
  videoPlayerBuilder;
  final PipTransitionCoordinator transition;
  final bool isVertical;
  final Signal<bool> nativePip;
  final VoidCallback onDispose;
  final PlPlayerController? Function() player;
  final AsyncCallback? onRefresh;
  final VoidCallback onClose;
  final VoidCallback onTapToReturn;

  const PipWindow({
    super.key,
    required this.videoPlayerBuilder,
    required this.transition,
    required this.isVertical,
    required this.nativePip,
    required this.onDispose,
    required this.player,
    this.onRefresh,
    required this.onClose,
    required this.onTapToReturn,
  });

  @override
  State<PipWindow> createState() => _PipWindowState();
}

class _PipWindowState extends State<PipWindow>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  double? _left;
  double? _top;
  Size? _lastScreenSize;
  double _scale = PipWindowMemory.scale;
  Offset _anchor = const Offset(.5, .5);
  double _scaleStart = 1.0; // onScaleStart 时记录的起始 scale,捏合按此累乘
  // 捏合/滚轮中尺寸须与位置同帧生效:位置钳制是瞬时的,尺寸若走 250ms
  // 过渡,边缘处会"位置先瞬移、尺寸后长大"地抽搐
  bool _instantResize = false;
  Timer? _wheelResizeTimer;

  PipTransitionCoordinator get _transition => widget.transition;
  PipPhase _lastPhase = PipPhase.hidden;

  // 收起/归位的 Rect 插值进度
  late final AnimationController _phaseCtr = AnimationController(
    vsync: this,
    duration: PipTransitionCoordinator.animDuration,
  )..addStatusListener(_onPhaseAnimStatus);

  // X 关闭的缩小淡出
  late final AnimationController _closeCtr = AnimationController(
    vsync: this,
    duration: PipTransitionCoordinator.closeFadeDuration,
  );

  double _baseLong = 200; // 当前设备档的长边基准(未乘 _scale),build 时更新
  double _baseShort = 112;

  double get _width => (widget.isVertical ? _baseShort : _baseLong) * _scale;
  double get _height => (widget.isVertical ? _baseLong : _baseShort) * _scale;

  bool _showControls = true;
  Timer? _hideTimer;
  // 桌面端:鼠标悬停时控制栏保持显示,移出即隐藏
  bool _hovering = false;

  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _transition.addListener(_onPhaseChanged);
    _lastPhase = _transition.phase;
    if (_lastPhase == PipPhase.entering) {
      _phaseCtr.forward(from: 0);
    } else {
      _phaseCtr.value = 1;
    }
    // 桌面端控制栏初始隐藏,由 hover 显示
    if (PlatformUtils.isDesktop) {
      _showControls = false;
    } else {
      _startHideTimer();
    }
  }

  void _onPhaseChanged() {
    final phase = _transition.phase;
    if (phase != _lastPhase) {
      _lastPhase = phase;
      switch (phase) {
        case PipPhase.entering:
        case PipPhase.restoring:
          _phaseCtr.forward(from: 0);
        case PipPhase.active:
          // 入场完成后的常规落位;或超时回退——窗口直接回到小窗矩形
          _phaseCtr
            ..stop()
            ..value = 1;
        case PipPhase.hidden:
          _phaseCtr.stop();
      }
    }
    if (mounted) setState(() {});
  }

  void _onPhaseAnimStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    switch (_transition.phase) {
      case PipPhase.entering:
        _transition.markEnterDone();
      case PipPhase.restoring:
        _transition.markRestoreAnimationDone();
      case PipPhase.active:
      case PipPhase.hidden:
        break;
    }
  }

  // X 关闭:先播缩小淡出,动画完成后才真正走 stopPip;
  // 期间窗口不可交互。外部若提前移除 overlay(如被抢占),widget 已
  // dispose,then 不会触发
  void _beginClose() {
    if (_isClosing) return;
    _hideTimer?.cancel();
    setState(() => _isClosing = true);
    _closeCtr.forward(from: 0).then((_) {
      if (mounted) widget.onClose();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _transition.removeListener(_onPhaseChanged);
    _phaseCtr
      ..removeStatusListener(_onPhaseAnimStatus)
      ..dispose();
    _closeCtr.dispose();
    _hideTimer?.cancel();
    _wheelResizeTimer?.cancel();
    widget.onDispose();
    super.dispose();
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    // 悬停中不自动隐藏
    if (_hovering) return;
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _showControls = false;
        });
      }
    });
  }

  void _resetHideTimer() {
    if (_showControls) {
      _startHideTimer();
    }
  }

  void _onHoverEnter(PointerEnterEvent event) {
    // 收起/归位动画期间 IgnorePointer 已屏蔽事件,此守卫防异常时序
    if (_transition.phase != PipPhase.active || _isClosing) return;
    _hideTimer?.cancel();
    setState(() {
      _hovering = true;
      _showControls = true;
    });
  }

  void _onHoverExit(PointerExitEvent event) {
    _hideTimer?.cancel();
    setState(() {
      _hovering = false;
      _showControls = false;
    });
  }

  void _onTap() {
    // 悬停中由 hover 驱动;触摸/笔等无 hover 场景保留点击切换兜底
    if (_hovering) return;
    setState(() {
      _showControls = !_showControls;
    });
    if (_showControls) {
      _startHideTimer();
    }
  }

  void _onDoubleTap() {
    final screenSize = MediaQuery.of(context).size;
    // 档位目标同样钳入连续区间(上限按方向分流:横屏 0.95×短边;竖屏
    // factor×min(屏高,屏宽×宽高比),竖屏屏 0.8 / 横屏屏 0.95):窄屏/横屏
    // 屏幕上 2.0 档由此封顶不再溢出。钳后与当前值几乎重合(已停在封顶
    // 档)则跳回 1.0 档,保证循环不卡死
    double next = _scale < 1.1 ? 1.5 : (_scale < 1.6 ? 2.0 : 1.0);
    next = PipWindowMemory.clampScaleContinuous(
      next,
      screenSize,
      isVertical: widget.isVertical,
    );
    if ((next - _scale).abs() < 0.05) {
      next = PipWindowMemory.clampScaleContinuous(
        1.0,
        screenSize,
        isVertical: widget.isVertical,
      );
    }
    // 双击档位切换:按缩放前窗口距屏幕四边的距离,选较近的一对边作为锚定,
    // 缩放后保持该边缘到屏幕边缘的距离不变。
    // 否则贴右窗口放大→缩小会"跑到左边":放大时钳制把 _left 顶到
    // screenW-w2(贴右);缩小时 _left=screenW-w2 落在合法区间内不变,
    // 但右边缘变成 screenW-w2+w3 < screenW,视觉上窗口向左缩。
    final oldLeft = _left ?? 0.0;
    final oldTop = _top ?? 0.0;
    final oldWidth = _width;
    final oldHeight = _height;
    final distLeft = oldLeft;
    final distRight = screenSize.width - oldLeft - oldWidth;
    final distTop = oldTop;
    final distBottom = screenSize.height - oldTop - oldHeight;

    setState(() {
      _scale = next;

      // 水平:距左≤距右则左锚定(_left 不变),否则右锚定(右边缘到屏距离不变)
      final double newLeft = distLeft <= distRight
          ? oldLeft
          : screenSize.width - distRight - _width;
      // 垂直:距上≤距下则上锚定(_top 不变),否则下锚定(下边缘到屏距离不变)
      final double newTop = distTop <= distBottom
          ? oldTop
          : screenSize.height - distBottom - _height;
      // 兜底钳制,防极端窗口/旋转后越界
      _left = newLeft
          .clamp(0.0, max(0.0, screenSize.width - _width))
          .toDouble();
      _top = newTop
          .clamp(0.0, max(0.0, screenSize.height - _height))
          .toDouble();
    });
    PipWindowMemory.scale = _scale;
    PipWindowMemory.position = Offset(_left ?? 0, _top ?? 0);
    _startHideTimer();
  }

  // 捏合保持指间内容不动，滚轮默认围绕小窗中心。
  void _applyScale(
    double targetScale,
    Size screenSize, {
    Offset anchor = const Offset(.5, .5),
  }) {
    final centerX = _left! + _width * anchor.dx;
    final centerY = _top! + _height * anchor.dy;
    _scale = PipWindowMemory.clampScaleContinuous(
      targetScale,
      screenSize,
      isVertical: widget.isVertical,
    );
    _left = centerX - _width * anchor.dx; // _width 已反映新 _scale
    _top = centerY - _height * anchor.dy;
    _clampPositionInScreen(screenSize);
  }

  void _clampPositionInScreen(Size screenSize) {
    _left = _left!.clamp(0.0, max(0.0, screenSize.width - _width)).toDouble();
    _top = _top!.clamp(0.0, max(0.0, screenSize.height - _height)).toDouble();
  }

  @override
  void didChangeMetrics() {
    // 屏幕旋转 / 桌面窗口尺寸变化：触发重建，让 build 按新尺寸把小窗位置
    // 钳回界内。仅重建、不改 _left/_top 意图值，窗口恢复时能自动回原位。
    // 系统 PiP 期间尺寸变化来自 PiP 窗口本身，build 会整段跳过几何计算。
    if (mounted) setState(() {});
  }

  bool _refreshing = false;

  Future<void> _refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      await widget.onRefresh!();
    } finally {
      _refreshing = false;
    }
  }

  void _seek(int seconds) {
    final player = widget.player();
    if (player != null) {
      player.seekTo(Duration(seconds: player.position.value + seconds));
    }
  }

  Widget _buildPlaybackControls(double targetSize) {
    Widget button(
      IconData icon,
      VoidCallback action, {
      Color color = Colors.white,
      double size = 22,
    }) {
      return Center(
        child: PipControlButton(
          targetSize: targetSize,
          icon: Icon(icon, color: color, size: size),
          onTap: () {
            _resetHideTimer();
            action();
          },
        ),
      );
    }

    final live = widget.onRefresh != null;
    final player = widget.player();
    return Row(
      spacing: live ? 0 : 8,
      children: [
        Expanded(
          child: live
              ? const SizedBox.shrink()
              : button(Icons.replay_10, () => _seek(-10)),
        ),
        Expanded(
          child: player == null
              ? const SizedBox.shrink()
              : SignalBuilder(
                  builder: (_) {
                    final playing = player.playerStatus == PlayerStatus.playing;
                    return button(playing ? Icons.pause : Icons.play_arrow, () {
                      if (playing) {
                        player.pause();
                      } else {
                        player.play();
                      }
                    }, size: 30);
                  },
                ),
        ),
        Expanded(
          child: live
              ? button(Icons.refresh, _refresh, color: Colors.white70)
              : button(Icons.forward_10, () => _seek(10)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SignalBuilder(
      builder: (_) {
        final isNative = widget.nativePip.value;
        final screenSize = MediaQuery.of(context).size;
        final resized = _lastScreenSize != screenSize;
        _lastScreenSize = screenSize;

        // 系统 PiP 模式下直接铺满窗口，且不执行任何自定义尺寸/位置计算：此时
        // MediaQuery 给出的是系统 PiP 窗口自身的尺寸（非整屏），若照常钳制会把
        // 缩放下限强加给小窗并写回会话记忆，退出 PiP 后小窗就永久停在最小档。
        // 收起/归位动画同时让位（相位仍由协调器推进，回到应用内后自然衔接）。
        if (isNative) {
          return Positioned.fill(
            child: ColoredBox(
              color: Colors.black,
              child: AbsorbPointer(
                child: widget.videoPlayerBuilder(
                  true,
                  screenSize.width,
                  screenSize.height,
                ),
              ),
            ),
          );
        }

        // 按当前窗口短边分档:手机维持现状,平板/桌面放大
        _baseLong = PipWindowMemory.basePipLong(screenSize);
        _baseShort = PipWindowMemory.basePipShort(screenSize);
        // 窗口变化只限制显示尺寸，保留用户最近主动选择的缩放比例。
        _scale = PipWindowMemory.clampScaleContinuous(
          PipWindowMemory.scale,
          screenSize,
          isVertical: widget.isVertical,
        );
        _left ??=
            (PipWindowMemory.position?.dx ?? screenSize.width - _width - 16)
                .clamp(0.0, max(0.0, screenSize.width - _width))
                .toDouble();
        _top ??=
            (PipWindowMemory.position?.dy ?? screenSize.height - _height - 100)
                .clamp(0.0, max(0.0, screenSize.height - _height))
                .toDouble();

        return AnimatedBuilder(
          animation: Listenable.merge([_phaseCtr, _closeCtr, _transition]),
          builder: (context, _) {
            final phase = _transition.phase;
            // 显示位置按当前屏幕钳回界内；不回写 _left/_top，窗口恢复时自动归位
            final dispLeft = _left!
                .clamp(0.0, max(0.0, screenSize.width - _width))
                .toDouble();
            final dispTop = _top!
                .clamp(0.0, max(0.0, screenSize.height - _height))
                .toDouble();
            final miniRect = Rect.fromLTWH(dispLeft, dispTop, _width, _height);
            final progress = PipTransitionCoordinator.animCurve.transform(
              _phaseCtr.value,
            );
            final rect = _transition.resolveRect(
              miniRect: miniRect,
              progress: progress,
            );
            final radius = _transition.resolveRadius(
              base: 8,
              progress: progress,
            );
            final bool inTransition =
                phase == PipPhase.entering || phase == PipPhase.restoring;
            final bool interactive = phase == PipPhase.active && !_isClosing;

            // 控件触控目标随窗口短边自适应
            final double shortSide = min(_width, _height);
            final double topControl = (shortSide * 0.38)
                .clamp(28.0, 37.0)
                .toDouble();
            final double bottomControl = (shortSide - 2 - topControl - 4)
                .clamp(40.0, 48.0)
                .toDouble();

            // AnimatedPositioned 与下方 AnimatedContainer 共用相同的
            // duration/curve 条件:双击档位切换时位置与尺寸同步 250ms 过渡,
            // 否则右边缘双击放大时"位置先瞬移、尺寸后长大"地抽搐
            // (左边缘因 _left 钳制后仍为 0 不受影响,故仅右侧显现)。
            // inTransition(收起/归位)与 _instantResize(捏合/滚轮)期间归零,
            // 与 AnimatedContainer 行为一致。
            return AnimatedPositioned(
              duration:
                  resized ||
                      inTransition ||
                      _instantResize ||
                      MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              left: rect.left,
              top: rect.top,
              child: IgnorePointer(
                // 收起中/归位中/关闭淡出中不可交互
                ignoring: !interactive,
                child: Listener(
                  // 桌面滚轮缩放:绕中心乘性 ±10%/格,同捏合连续区间
                  onPointerSignal: (event) {
                    if (event is PointerScrollEvent) {
                      _instantResize = true;
                      _wheelResizeTimer?.cancel();
                      _wheelResizeTimer = Timer(
                        const Duration(milliseconds: 300),
                        () {
                          if (mounted) {
                            setState(() => _instantResize = false);
                          }
                        },
                      );
                      setState(() {
                        final factor = event.scrollDelta.dy < 0 ? 1.1 : 1 / 1.1;
                        _applyScale(_scale * factor, screenSize);
                      });
                      PipWindowMemory.scale = _scale;
                      PipWindowMemory.position = Offset(_left!, _top!);
                      if (_showControls) _startHideTimer();
                    }
                  },
                  child: MouseRegion(
                    onEnter: _onHoverEnter,
                    onExit: _onHoverExit,
                    child: FadeTransition(
                      opacity: _closeCtr.drive(Tween(begin: 1.0, end: 0.0)),
                      child: ScaleTransition(
                        scale: _closeCtr.drive(
                          Tween(
                            begin: 1.0,
                            end: 0.85,
                          ).chain(CurveTween(curve: Curves.easeOut)),
                        ),
                        child: AnimatedContainer(
                          // 过渡中矩形逐帧由协调器插值给出;捏合/滚轮中尺寸须与
                          // 位置同帧生效(见 _instantResize)。两者时长归零,
                          // 仅双击档位切换保留 250ms 尺寸过渡
                          duration:
                              resized ||
                                  inTransition ||
                                  _instantResize ||
                                  MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 250),
                          curve: Curves.easeOutCubic,
                          width: rect.width,
                          height: rect.height,
                          decoration: BoxDecoration(
                            color: Colors.black,
                            borderRadius: BorderRadius.circular(radius),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: widget.onRefresh == null ? 0.5 : 0.6,
                                ),
                                blurRadius: widget.onRefresh == null ? 10 : 12,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(radius),
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: _onTap,
                                    onDoubleTap: _onDoubleTap,
                                    // 仅视频区域处理小窗移动/缩放，避免与控制按钮竞争手势。
                                    onScaleStart: (details) {
                                      _anchor = Offset(
                                        details.localFocalPoint.dx / _width,
                                        details.localFocalPoint.dy / _height,
                                      );
                                      _wheelResizeTimer?.cancel();
                                      _hideTimer?.cancel();
                                      _scaleStart = _scale;
                                      _instantResize = true;
                                    },
                                    onScaleUpdate: (details) {
                                      setState(() {
                                        // 平移:单指拖动 / 双指整体移动(focalPointDelta)
                                        _left =
                                            _left! + details.focalPointDelta.dx;
                                        _top =
                                            _top! + details.focalPointDelta.dy;
                                        // 缩放:双指时 scale≠1;单指恒为 1,仅钳位置
                                        if (details.pointerCount > 1 ||
                                            details.scale != 1.0) {
                                          _applyScale(
                                            _scaleStart * details.scale,
                                            screenSize,
                                            anchor: _anchor,
                                          );
                                        } else {
                                          _clampPositionInScreen(screenSize);
                                        }
                                      });
                                      PipWindowMemory.position = Offset(
                                        _left!,
                                        _top!,
                                      );
                                      PipWindowMemory.scale = _scale;
                                    },
                                    onScaleEnd: (_) {
                                      setState(() => _instantResize = false);
                                      if (_showControls) {
                                        _startHideTimer();
                                      }
                                    },
                                    child: AbsorbPointer(
                                      child: widget.videoPlayerBuilder(
                                        false,
                                        rect.width,
                                        rect.height,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned.fill(
                                  child: PipControlsOverlay(
                                    visible: interactive && _showControls,
                                    child: Stack(
                                      children: [
                                        Positioned.fill(
                                          child: IgnorePointer(
                                            child: Container(
                                              color: Colors.black.withValues(
                                                alpha: 0.4,
                                              ),
                                            ),
                                          ),
                                        ),
                                        // 左上角关闭：先播缩小淡出再 stopPip。
                                        // 次要按钮触控目标仅比图标大一圈,
                                        // 同系统 PiP 顶部按钮,降低误触
                                        Positioned(
                                          top: 2,
                                          left: 4,
                                          child: PipControlButton(
                                            targetSize: topControl,
                                            onTap: _beginClose,
                                            icon: const Icon(
                                              Icons.close,
                                              color: Colors.white,
                                              size: 21,
                                            ),
                                          ),
                                        ),
                                        // 右上角还原：归位动画启动，窗口保持显示飞向页面。
                                        // 次要按钮,触控目标仅比图标大一圈
                                        Positioned(
                                          top: 2,
                                          right: 4,
                                          child: PipControlButton(
                                            targetSize: topControl,
                                            onTap: () {
                                              _hideTimer?.cancel();
                                              widget.onTapToReturn();
                                            },
                                            icon: Icon(
                                              Icons.open_in_full,
                                              color: Colors.white,
                                              size: widget.onRefresh == null
                                                  ? 19
                                                  : 18,
                                            ),
                                          ),
                                        ),
                                        // 底部控制栏:主操作按钮触控目标自适应(正常档 48,
                                        // 同系统 PiP 的 pip_action_size,图标居中四周留白;
                                        // 窄窗收缩见 bottomControl),间距 8dp
                                        Positioned(
                                          left: 0,
                                          right: 0,
                                          bottom: 4,
                                          child: _buildPlaybackControls(
                                            bottomControl,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class PipControlsOverlay extends StatelessWidget {
  const PipControlsOverlay({
    super.key,
    required this.visible,
    required this.child,
  });
  final bool visible;
  final Widget child;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !visible,
    child: ExcludeSemantics(
      excluding: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 120),
        curve: AppMotion.out,
        child: child,
      ),
    ),
  );
}
