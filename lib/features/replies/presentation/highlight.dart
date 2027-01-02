import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';

/// The row owns its ticker. During the static highlight no frames are
/// scheduled. A caller waiting for the fade is released even on unmount.
class ReplyHighlight extends StatefulWidget {
  const ReplyHighlight({
    required this.child,
    this.autoStart = true,
    this.onEnd,
    super.key,
  });
  final bool autoStart;
  final VoidCallback? onEnd;
  final Widget child;
  @override
  State<ReplyHighlight> createState() => ReplyHighlightState();
}

class ReplyHighlightState extends State<ReplyHighlight>
    with SingleTickerProviderStateMixin {
  late final _fade = AnimationController(
    vsync: this,
    duration: AppMotion.standard,
    value: 1,
  );
  Timer? _hold;
  Completer<void>? _pending;

  @override
  void initState() {
    super.initState();
    if (widget.autoStart) flash();
  }

  Future<void> flash() {
    if (_pending case final active?) return active.future;
    final result = _pending = Completer<void>();
    _fade.value = 0;
    _hold = Timer(const Duration(milliseconds: 800), () {
      if (MediaQuery.disableAnimationsOf(context)) {
        _fade.value = 1;
        _complete();
      } else {
        _fade.forward().whenCompleteOrCancel(_complete);
      }
    });
    return result.future;
  }

  void _complete() {
    final pending = _pending;
    if (pending == null) return;
    _pending = null;
    pending.complete();
    widget.onEnd?.call();
  }

  @override
  void dispose() {
    _hold?.cancel();
    _pending?.complete();
    _pending = null;
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final accent = colors.onInverseSurface == colors.surface
        ? Color.alphaBlend(
            colors.primary.withValues(alpha: .13),
            colors.surface,
          )
        : colors.onInverseSurface;
    return AnimatedBuilder(
      animation: _fade,
      child: widget.child,
      builder: (_, child) => ColoredBox(
        color: Color.lerp(
          accent,
          colors.surface,
          reduced
              ? (_fade.isCompleted ? 1 : 0)
              : AppMotion.out.transform(_fade.value),
        )!,
        child: child!,
      ),
    );
  }
}
