import 'dart:async';
import 'dart:math' show max, min;

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/handle_drag.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart'
    show PlatformPlayer, Subtitle;
import 'package:pilinarafuture/settings/settings.dart' show K;

class CaptionStyle {
  const CaptionStyle({
    this.visible = true,
    this.style = const TextStyle(
      color: Colors.white,
      fontSize: 32,
      backgroundColor: Color(0xaa000000),
    ),
    this.strokeStyle,
    this.secondaryStyle,
    this.secondaryStrokeStyle,
    this.spacing = 4,
    this.textAlign = TextAlign.center,
    this.textScaleFactor = 1,
    this.padding = const EdgeInsets.fromLTRB(16, 0, 16, 24),
  });

  final bool visible;
  final TextStyle style;
  final TextStyle? strokeStyle;
  final TextStyle? secondaryStyle;
  final TextStyle? secondaryStrokeStyle;
  final double spacing;
  final TextAlign textAlign;
  final double? textScaleFactor;
  final EdgeInsets padding;
}

/// The decoder supplies text and timing. All platforms use the same layout,
/// drag handling, screen reader tree and system motion preference.
class SubtitleSurface extends StatefulWidget {
  const SubtitleSurface({
    super.key,
    required this.player,
    required this.configuration,
    this.enableDragSubtitle = false,
    this.onUpdatePadding,
  });

  final PlatformPlayer player;
  final CaptionStyle configuration;
  final bool enableDragSubtitle;
  final ValueChanged<EdgeInsets>? onUpdatePadding;

  @override
  State<SubtitleSurface> createState() => _SubtitleSurfaceState();
}

class _SubtitleSurfaceState extends State<SubtitleSurface> {
  late Subtitle _subtitle;
  StreamSubscription<Subtitle>? _subscription;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  void _listen() {
    _subscription?.cancel();
    _subscription = null;
    final player = widget.player;
    _subtitle = player.state.subtitle;
    if (!widget.configuration.visible) return;
    _subscription = player.stream.subtitle.listen((value) {
      if (mounted && identical(player, widget.player) && value != _subtitle) {
        setState(() => _subtitle = value);
      }
    });
  }

  @override
  void didUpdateWidget(SubtitleSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.player, widget.player) ||
        oldWidget.configuration.visible != widget.configuration.visible) {
      _listen();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Widget _line(String text, TextStyle style, TextStyle? stroke) {
    Widget line(TextStyle textStyle) => Text(
      text,
      textAlign: widget.configuration.textAlign,
      textScaler: TextScaler.linear(widget.configuration.textScaleFactor ?? 1),
      style: textStyle,
    );
    if (stroke == null) return line(style);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ExcludeSemantics(child: line(stroke)),
        line(style),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.configuration;
    if (!config.visible || _subtitle.isEmpty) return const SizedBox.shrink();
    final secondStroke = config.secondaryStyle == null
        ? config.secondaryStrokeStyle ?? config.strokeStyle
        : config.secondaryStrokeStyle;
    final lines = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: config.spacing,
      children: [
        if (_subtitle.first.isNotEmpty)
          _line(_subtitle.first, config.style, config.strokeStyle),
        if (_subtitle.second.isNotEmpty)
          _line(
            _subtitle.second,
            config.secondaryStyle ?? config.style,
            secondStroke,
          ),
      ],
    );
    return _PositionedCaptions(
      key: ObjectKey(widget.player),
      padding: config.padding,
      draggable: widget.enableDragSubtitle,
      onUpdatePadding: widget.onUpdatePadding,
      child: lines,
    );
  }
}

class _PositionedCaptions extends StatefulWidget {
  const _PositionedCaptions({
    super.key,
    required this.padding,
    required this.draggable,
    required this.onUpdatePadding,
    required this.child,
  });
  final EdgeInsets padding;
  final bool draggable;
  final ValueChanged<EdgeInsets>? onUpdatePadding;
  final Widget child;
  @override
  State<_PositionedCaptions> createState() => _PositionedCaptionsState();
}

class _PositionedCaptionsState extends State<_PositionedCaptions>
    with SingleTickerProviderStateMixin {
  late final _bottom = AnimationController.unbounded(
    vsync: this,
    value: widget.padding.bottom,
  );
  double? _origin;
  bool _animate = false;
  bool get _dragging => _origin != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animate =
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (!_animate && !_dragging) _bottom.value = widget.padding.bottom;
  }

  void _follow() {
    final target = widget.padding.bottom;
    if (_animate) {
      _bottom.animateTo(
        target,
        duration: AppMotion.instant,
        curve: AppMotion.out,
      );
    } else {
      _bottom.value = target;
    }
  }

  @override
  void didUpdateWidget(_PositionedCaptions oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.draggable && _dragging) {
      _origin = null;
      _follow();
    } else if (!_dragging &&
        widget.padding.bottom != oldWidget.padding.bottom) {
      _follow();
    }
  }

  Widget _layout(BuildContext context, BoxConstraints box) {
    // Limit only the onscreen inset. When the window grows, the preferred
    // margins return without overwriting the user's saved values.
    final side = max(box.maxWidth * .1, (box.maxWidth - 160) / 2);
    final padding = widget.padding.copyWith(
      left: min(widget.padding.left, side),
      right: min(widget.padding.right, side),
      bottom: 0,
    );
    final line = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: box.maxWidth - padding.horizontal,
        ),
        child: widget.child,
      ),
    );
    return Padding(
      padding: padding,
      child: CustomSingleChildLayout(
        delegate: _BottomOffset(_bottom),
        child: widget.draggable
            ? Builder(
                builder: (child) =>
                    _dragHandle(child, line, box.maxHeight - padding.top),
              )
            : line,
      ),
    );
  }

  Widget _dragHandle(BuildContext context, Widget line, double height) {
    // Measure the laid-out paragraph at gesture time. Dragging a clamped
    // caption must respond immediately, even in a very short split view.
    double position(double requested) {
      const key = K.subtitlePaddingB;
      final available = max(0.0, height - context.size!.height);
      return requested.clamp(
        key.min!.toDouble(),
        min(key.max!.toDouble(), available),
      );
    }

    return HandleDrag(
      axis: Axis.vertical,
      accept: (_) => true,
      trackpad: true,
      onStart: () {
        _origin = position(_bottom.value);
        _bottom.value = _origin!;
      },
      onUpdate: (delta) {
        if (_dragging) _bottom.value = position(_bottom.value - delta);
      },
      onCancel: () {
        if (!_dragging) return;
        _origin = null;
        _follow();
      },
      onEnd: (_) {
        final origin = _origin;
        if (origin == null) return;
        _origin = null;
        if (origin.round() == _bottom.value.round()) {
          _follow();
        } else {
          widget.onUpdatePadding?.call(
            widget.padding.copyWith(bottom: _bottom.value),
          );
        }
      },
      child: line,
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: _layout);

  @override
  void dispose() {
    _bottom.dispose();
    super.dispose();
  }
}

/// Animating clearance shifts an already-laid-out paragraph. Keep the text
/// visible even if the user's preferred offset would put it above the frame.
class _BottomOffset extends SingleChildLayoutDelegate {
  _BottomOffset(this.bottom) : super(relayout: bottom);
  final Animation<double> bottom;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    (size.width - childSize.width) / 2,
    max(0.0, size.height - childSize.height - bottom.value),
  );

  @override
  bool shouldRelayout(_BottomOffset oldDelegate) =>
      oldDelegate.bottom != bottom;
}
