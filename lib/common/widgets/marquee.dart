import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

class MarqueeText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final StrutStyle? strutStyle;
  final double spacing;
  final double velocity;

  const MarqueeText(
    this.text, {
    super.key,
    this.style,
    this.strutStyle,
    this.spacing = 0,
    this.velocity = 25,
  });

  @override
  Widget build(BuildContext context) {
    return NormalMarquee(
      velocity: velocity,
      spacing: spacing,
      child: Text(
        text,
        style: style,
        strutStyle: strutStyle,
        maxLines: 1,
        textDirection: TextDirection.ltr,
      ),
    );
  }
}

class NormalMarquee extends StatelessWidget {
  const NormalMarquee({
    super.key,
    required this.velocity,
    required this.child,
    this.direction = Axis.horizontal,
    this.clipBehavior = Clip.hardEdge,
    this.spacing = 0,
    this.bounce = false,
  });

  final bool bounce;
  final Widget child;
  final Axis direction;
  final Clip clipBehavior;
  final double velocity;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    // All of the content remains reachable without automatic motion.
    if (MediaQuery.disableAnimationsOf(context)) {
      return SingleChildScrollView(
        primary: false,
        scrollDirection: direction,
        clipBehavior: clipBehavior,
        child: child,
      );
    }
    return _MarqueeViewport(
      options: (
        axis: direction,
        clip: clipBehavior,
        velocity: velocity,
        spacing: spacing,
        bounce: bounce,
      ),
      child: child,
    );
  }
}

class BounceMarquee extends NormalMarquee {
  const BounceMarquee({
    super.key,
    required super.velocity,
    required super.child,
    super.direction,
    super.clipBehavior,
    super.spacing,
  }) : super(bounce: true);
}

typedef _MarqueeOptions = ({
  Axis axis,
  Clip clip,
  double velocity,
  double spacing,
  bool bounce,
});

class _MarqueeViewport extends SingleChildRenderObjectWidget {
  const _MarqueeViewport({required this.options, required super.child});

  final _MarqueeOptions options;

  @override
  _RenderMarquee createRenderObject(BuildContext context) =>
      _RenderMarquee(options, TickerMode.valuesOf(context));

  @override
  void updateRenderObject(BuildContext context, _RenderMarquee renderObject) {
    renderObject
      ..options = options
      ..mode = TickerMode.valuesOf(context);
  }
}

/// One ticker per overflowing title. Track time spent visible, not the wall
/// clock, so a hidden route can resume at the same character.
class _RenderMarquee extends RenderShiftedBox {
  _RenderMarquee(this._options, this._mode) : super(null);

  _MarqueeOptions _options;
  TickerModeData _mode;
  Ticker? _ticker;
  Duration? _elapsed;
  double _phase = 0;
  double _period = 0;
  double _gap = 0;
  double _overflow = 0;

  bool get _horizontal => _options.axis == Axis.horizontal;
  @override
  bool get isRepaintBoundary => _overflow > 0;

  set options(_MarqueeOptions value) {
    if (value == _options) return;
    if (value.axis != _options.axis || value.bounce != _options.bounce) {
      _phase = 0;
    }
    _options = value;
    markNeedsLayout();
  }

  set mode(TickerModeData mode) {
    if (_mode == mode) return;
    _mode = mode;
    _syncTicker();
  }

  void _syncTicker() {
    if (!attached ||
        !_mode.enabled ||
        _overflow <= 0 ||
        _options.velocity == 0) {
      _ticker?.stop();
      _elapsed = null;
      return;
    }
    final ticker = (_ticker ??= Ticker(_tick))..forceFrames = _mode.forceFrames;
    if (!ticker.isActive) ticker.start();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _syncTicker();
  }

  @override
  void detach() {
    super.detach();
    _syncTicker();
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  BoxConstraints _constraints(BoxConstraints viewport) => _horizontal
      ? BoxConstraints(maxHeight: viewport.maxHeight)
      : BoxConstraints(maxWidth: viewport.maxWidth);

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.constrain(
    child?.getDryLayout(_constraints(constraints)) ?? Size.zero,
  );

  @override
  void performLayout() {
    final hadOverflow = isRepaintBoundary;
    child?.layout(_constraints(constraints), parentUsesSize: true);
    final content = child?.size ?? Size.zero;
    size = constraints.constrain(content);
    final extent = _horizontal ? content.width : content.height;
    final viewport = _horizontal ? size.width : size.height;
    _overflow = extent - viewport;
    _gap = _options.spacing < 0
        ? -_options.spacing * viewport
        : _options.spacing;
    _period = _options.bounce ? 2 * (_overflow + _gap) : extent + _gap;
    _phase = _overflow > 0 ? _phase % _period : 0;
    _positionChild();
    _syncTicker();
    if (hadOverflow != isRepaintBoundary) markNeedsCompositingBitsUpdate();
  }

  void _tick(Duration elapsed) {
    final last = _elapsed;
    _elapsed = elapsed;
    if (last == null || child == null) return;
    final step =
        (elapsed - last).inMicroseconds / Duration.microsecondsPerSecond;
    _phase = (_phase + step * _options.velocity) % _period;
    _positionChild();
    markNeedsPaint();
  }

  Offset _along(double d) => _horizontal ? Offset(d, 0) : Offset(0, d);

  void _positionChild() {
    final data = child?.parentData as BoxParentData?;
    if (data == null) return;
    var start = -_phase;
    if (_options.bounce && _overflow > 0) {
      start = _gap / 2 - (_phase < _period / 2 ? _phase : _period - _phase);
    }
    data.offset = _along(start);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_overflow <= 0) {
      super.paint(context, offset);
      return;
    }
    void draw() {
      super.paint(context, offset);
      if (!_options.bounce && _phase > _overflow + _gap) {
        context.paintChild(child!, offset + _along(_period - _phase));
      }
    }

    if (_options.clip == Clip.none) {
      draw();
    } else {
      final bounds = offset & size;
      context.clipRectAndPaint(bounds, _options.clip, bounds, draw);
    }
  }
}
