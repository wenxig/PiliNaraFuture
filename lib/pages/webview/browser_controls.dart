import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/physics.dart' show SpringSimulation;
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/i18n/strings.dart';

class BrowserControls extends StatefulWidget {
  const BrowserControls({
    super.key,
    required this.expanded,
    this.desktop = false,
    this.nativeOverlay = false,
    required this.onBackHint,
    required this.title,
    required this.actions,
    required this.progress,
    required this.child,
  });

  final bool expanded, desktop, nativeOverlay;
  final VoidCallback onBackHint;
  final Widget title, progress, child;
  final List<Widget> actions;

  @override
  State<BrowserControls> createState() => _BrowserControlsState();
}

class _BrowserControlsState extends State<BrowserControls>
    with TickerProviderStateMixin {
  AnimationController _axis([double value = 0]) =>
      AnimationController.unbounded(vsync: this, value: value);
  late final _compact = _axis(),
      _floating = _axis(),
      _fold = _axis(),
      _x = _axis(1),
      _y = _axis();
  late final _motion = Listenable.merge([_compact, _floating, _fold, _x, _y]);
  bool _right = true, _folded = false, _reduce = false;
  bool? _landscape;
  double _restY = 0;
  bool get _float => widget.expanded && (widget.desktop || _landscape == true);
  bool get _confirmBack => !widget.desktop && _float;

  void _move(AnimationController axis, double end, [double? velocity]) {
    if (_reduce) {
      axis.value = end;
    } else if (axis.value != end || axis.isAnimating || velocity != null) {
      axis.animateWith(
        SpringSimulation(
          const SpringDescription(mass: 1, stiffness: 484, damping: 44),
          axis.value,
          end,
          velocity ?? axis.velocity,
          snapToEnd: true,
        ),
      );
    }
  }

  Timer? _backWindow;

  void _sync() {
    if (!_float) _backWindow?.cancel();
    _move(_compact, widget.expanded ? 1 : 0);
    _move(_floating, _float ? 1 : 0);
    if (!_float) _folded = false;
    _move(_fold, _folded ? 1 : 0);
    _move(_x, _right ? 1 : 0);
    _move(_y, _restY);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (_landscape == landscape && _reduce == reduce) return;
    _landscape = landscape;
    _reduce = reduce;
    _sync();
  }

  @override
  void didUpdateWidget(BrowserControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expanded != widget.expanded) _sync();
  }

  @override
  void dispose() {
    _backWindow?.cancel();
    for (final axis in [_compact, _floating, _fold, _x, _y]) {
      axis.dispose();
    }
    super.dispose();
  }

  static double _unit(double v) => v.clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    final theme = Theme.of(context);
    final contrast = MediaQuery.highContrastOf(context);
    return PopScope(
      canPop: !_confirmBack,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || !_confirmBack) return;
        if (_backWindow?.isActive ?? false) {
          Navigator.of(context).pop();
          return;
        }
        _backWindow = Timer(
          const Duration(seconds: 2),
          () => _backWindow = null,
        );
        widget.onBackHint();
      },
      child: _scaffold(safe, theme, contrast),
    );
  }

  Widget _scaffold(EdgeInsets safe, ThemeData theme, bool contrast) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, bounds) {
          return AnimatedBuilder(
            animation: _motion,
            child: widget.child,
            builder: (context, page) {
              final t = _unit(_floating.value);
              final compact = _unit(_compact.value);
              final fold = _unit(_fold.value);
              final bar = kToolbarHeight + (36 - kToolbarHeight) * compact;
              final available = math.max(
                0.0,
                bounds.maxWidth - safe.horizontal,
              );
              // Back, page actions and the edge handle each occupy one slot.
              final controls = 48.0 * (widget.actions.length + 1);
              final width = math.min(available, 48 + controls * (1 - fold));
              final inset = 10 - 22 * fold;
              final dx = math.max(1.0, available - width - 2 * inset);
              final dy = math.max(1.0, bounds.maxHeight - safe.vertical - 68);
              final x = _unit(_x.value);
              // GTK composites WebKit above Flutter. Keep its controls in a free strip.
              final y = widget.nativeOverlay ? 0.0 : _unit(_y.value);
              final height = bar + (48 - bar) * t;

              void settle(Offset speed) {
                _right = _x.value + speed.dx * .20 / dx >= .5;
                _restY = _unit(_y.value + speed.dy * .20 / dy);
                _move(_x, _right ? 1 : 0, speed.dx / dx);
                _move(_y, _restY, speed.dy / dy);
              }

              return Stack(
                fit: StackFit.expand,
                children: [
                  Padding(
                    padding:
                        EdgeInsets.fromLTRB(
                              safe.left,
                              safe.top + bar,
                              safe.right,
                              safe.bottom,
                            ) *
                            (1 - t) +
                        EdgeInsets.only(
                          top: widget.nativeOverlay ? (safe.top + 60) * t : 0,
                        ),
                    child: page,
                  ),
                  Positioned(
                    left: safe.left + (inset + dx * x) * t,
                    top: safe.top + (10 + dy * y) * t,
                    width: available + (width - available) * t,
                    height: height,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanStart: !_float
                          ? null
                          : (_) {
                              _x.stop();
                              _y.stop();
                            },
                      onPanUpdate: !_float
                          ? null
                          : (d) {
                              _x.value = _unit(_x.value + d.delta.dx / dx);
                              _y.value = _unit(_y.value + d.delta.dy / dy);
                            },
                      onPanEnd: !_float
                          ? null
                          : (d) => settle(d.velocity.pixelsPerSecond),
                      onPanCancel: !_float ? null : () => settle(Offset.zero),
                      child: _toolbar(theme, contrast, t, compact, fold, x),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _toolbar(
    ThemeData theme,
    bool contrast,
    double t,
    double compact,
    double fold,
    double x,
  ) {
    return Material(
      animationDuration: Duration.zero,
      elevation: 5 * t,
      color: theme.colorScheme.surface.withValues(
        alpha: contrast ? 1 : 1 - .13 * t,
      ),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24 * t),
      ),
      clipBehavior: Clip.antiAlias,
      child: BackdropFilter(
        enabled: t > 0 && !contrast,
        filter: ImageFilter.blur(
          sigmaX: 14 * t,
          sigmaY: 14 * t,
        ),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(
              right: 48 * t,
              child: IgnorePointer(
                ignoring: _folded,
                child: Opacity(
                  opacity: 1 - fold,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        width: 48,
                        child: BackButton(
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ),
                      if (compact < 1)
                        Positioned(
                          left: 56,
                          right: 48.0 * widget.actions.length + 4,
                          top: 0,
                          bottom: 0,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Opacity(
                              opacity: 1 - compact,
                              child: DefaultTextStyle(
                                style: theme.textTheme.titleLarge!,
                                child: widget.title,
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        right: 0,
                        top: 0,
                        bottom: 0,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: widget.actions,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (t > 0)
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: 48,
                child: Opacity(
                  opacity: t,
                  child: IconButton(
                    tooltip: tr(
                      _folded
                          ? 'pages.webview.view.undock'
                          : 'pages.webview.view.dock',
                    ),
                    onPressed: () {
                      setState(() => _folded = !_folded);
                      _move(_fold, _folded ? 1 : 0);
                    },
                    icon: Transform.rotate(
                      angle: math.pi * (1 - x + fold),
                      child: const Icon(
                        Icons.chevron_right_rounded,
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: widget.progress,
            ),
          ],
        ),
      ),
    );
  }
}
