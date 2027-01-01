import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart'
    show PointerEnterEvent, PointerExitEvent, PointerScrollEvent;
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/features/player/presentation/window_control.dart';
import 'package:pilinarafuture/features/player/presentation/window_geometry.dart';
import 'package:pilinarafuture/features/player/presentation/window_transition.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/playback/status.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/state/signals.dart';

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

class _PipWindowState extends State<PipWindow> with TickerProviderStateMixin {
  late final _geometry = PipWindowGeometry(
    vsync: this,
    onResize: () => setState(() {}),
  );
  PipTransitionCoordinator get _transition => widget.transition;
  late final _phaseCtr = AnimationController(
    vsync: this,
    duration: PipTransitionCoordinator.animDuration,
  )..addStatusListener(_onPhaseAnimStatus);
  late final _closeCtr = AnimationController(
    vsync: this,
    duration: PipTransitionCoordinator.closeFadeDuration,
  );
  late final _motion = Listenable.merge([_geometry, _phaseCtr]);
  PipPhase? _lastPhase;
  Rect? _painted, _origin, _destination;
  double _paintedRadius = 8;
  double _originRadius = 8;
  bool _reduced = false;
  bool _isClosing = false;
  bool _hovering = false;
  bool _showControls = !PlatformUtils.isDesktop;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _transition.addListener(_onPhaseChanged);
    if (_showControls) _startHideTimer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    final stop = !_reduced && reduce;
    _reduced = reduce;
    if (stop && _isClosing) {
      _closeCtr.stop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isClosing) widget.onClose();
      });
    }
    _syncPhase(force: stop);
  }

  void _onPhaseChanged() {
    if (!mounted) return;
    _syncPhase();
    setState(() {});
  }

  void _syncPhase({bool force = false}) {
    final phase = _transition.phase;
    final retarget =
        phase == PipPhase.restoring &&
        phase == _lastPhase &&
        _destination != _transition.restoreTargetRect;
    if (!force && !retarget && phase == _lastPhase) return;
    _lastPhase = phase;
    _destination = _transition.restoreTargetRect;
    if (phase == PipPhase.entering || phase == PipPhase.restoring) {
      // A late destination or a reversal continues from the last rendered frame.
      _origin = phase == PipPhase.restoring ? _painted : null;
      _originRadius = phase == PipPhase.restoring ? _paintedRadius : 0;
      if (_reduced) {
        _phaseCtr.stop();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && phase == _transition.phase) _completePhase();
        });
        return;
      }
      final remaining = retarget ? (1 - _phaseCtr.value).clamp(.24, 1.0) : 1.0;
      _phaseCtr
        ..duration = PipTransitionCoordinator.animDuration * remaining
        ..forward(from: 0);
    } else {
      _phaseCtr.stop();
    }
  }

  void _onPhaseAnimStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _completePhase();
  }

  void _completePhase() {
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

  void _beginClose() {
    if (_isClosing) return;
    _hideTimer?.cancel();
    setState(() => _isClosing = true);
    if (_reduced) {
      widget.onClose();
      return;
    }
    _closeCtr.forward(from: 0).then((_) {
      if (mounted) widget.onClose();
    });
  }

  @override
  void dispose() {
    _transition.removeListener(_onPhaseChanged);
    _phaseCtr
      ..removeStatusListener(_onPhaseAnimStatus)
      ..dispose();
    _closeCtr.dispose();
    _geometry.dispose();
    _hideTimer?.cancel();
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

  Widget _controls(Size size) {
    final shortSide = size.shortestSide;
    final top = (shortSide * .38).clamp(28.0, 37.0);
    final bottom = (shortSide - top - 6).clamp(40.0, 48.0);
    return PipControlsOverlay(
      visible: _interactive && _showControls,
      child: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(child: ColoredBox(color: Color(0x66000000))),
          ),
          Positioned(
            top: 2,
            left: 4,
            child: PipControlButton(
              targetSize: top,
              onTap: _beginClose,
              icon: const Icon(Icons.close, color: Colors.white, size: 21),
            ),
          ),
          Positioned(
            top: 2,
            right: 4,
            child: PipControlButton(
              targetSize: top,
              onTap: () {
                _hideTimer?.cancel();
                widget.onTapToReturn();
              },
              icon: Icon(
                Icons.open_in_full,
                color: Colors.white,
                size: widget.onRefresh == null ? 19 : 18,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 4,
            child: _buildPlaybackControls(bottom),
          ),
        ],
      ),
    );
  }

  bool get _interactive => _transition.phase == PipPhase.active && !_isClosing;
  Widget? _cachedVideo;
  Size? _lastTexture;

  @override
  void didUpdateWidget(PipWindow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.videoPlayerBuilder != oldWidget.videoPlayerBuilder) {
      _cachedVideo = null;
    }
    if (widget.transition != oldWidget.transition) {
      oldWidget.transition.removeListener(_onPhaseChanged);
      _transition.addListener(_onPhaseChanged);
      _syncPhase(force: true);
    }
  }

  Widget _content() {
    final size = _geometry.texture;
    if (_lastTexture != size) {
      _lastTexture = size;
      _cachedVideo = null;
    }
    final video = _cachedVideo ??= RepaintBoundary(
      child: widget.videoPlayerBuilder(false, size.width, size.height),
    );
    return SizedBox.fromSize(
      size: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _onTap,
            onDoubleTap: () {
              _geometry.toggle();
              _resetHideTimer();
            },
            onScaleStart: (details) {
              _hideTimer?.cancel();
              final point = details.localFocalPoint;
              _geometry.grab(
                Offset(
                  point.dx * _geometry.rect.width / size.width,
                  point.dy * _geometry.rect.height / size.height,
                ),
              );
            },
            onScaleUpdate: (details) =>
                _geometry.move(details.focalPointDelta, details.scale),
            onScaleEnd: (details) {
              _geometry.release(details.velocity.pixelsPerSecond);
              _resetHideTimer();
            },
            child: AbsorbPointer(child: video),
          ),
          _controls(size),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (_) {
      final screen = MediaQuery.sizeOf(context);
      if (widget.nativePip.value) {
        return Positioned.fill(
          child: ColoredBox(
            color: Colors.black,
            child: AbsorbPointer(
              child: widget.videoPlayerBuilder(
                true,
                screen.width,
                screen.height,
              ),
            ),
          ),
        );
      }
      _geometry.configure(
        screen,
        vertical: widget.isVertical,
        reduced: _reduced,
      );
      return Positioned.fill(
        child: Align(
          alignment: Alignment.topLeft,
          child: AnimatedBuilder(
            animation: _motion,
            child: _content(),
            builder: (context, child) {
              final progress = _reduced
                  ? 1.0
                  : PipTransitionCoordinator.animCurve.transform(
                      _phaseCtr.value,
                    );
              final rect = _painted = _transition.resolveRect(
                miniRect: _geometry.rect,
                restoreOrigin: _origin,
                progress: progress,
              );
              final radius = _paintedRadius = _transition.resolveRadius(
                base: 8,
                restoreRadius: _originRadius,
                progress: progress,
              );
              final corners = BorderRadius.circular(radius);
              return Transform.translate(
                offset: rect.topLeft,
                child: IgnorePointer(
                  ignoring: !_interactive,
                  child: Listener(
                    onPointerSignal: (event) {
                      if (event is PointerScrollEvent) {
                        _geometry.wheel(event.scrollDelta.dy);
                        _resetHideTimer();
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
                              end: _reduced ? 1.0 : .85,
                            ).chain(CurveTween(curve: AppMotion.out)),
                          ),
                          child: SizedBox.fromSize(
                            size: rect.size,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.black,
                                borderRadius: corners,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                      alpha: widget.onRefresh == null ? .5 : .6,
                                    ),
                                    blurRadius: widget.onRefresh == null
                                        ? 10
                                        : 12,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: corners,
                                child: FittedBox(child: child),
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
          ),
        ),
      );
    },
  );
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
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 120),
        curve: AppMotion.out,
        child: child,
      ),
    ),
  );
}
