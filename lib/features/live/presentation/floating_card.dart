import 'dart:math';

import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/settings/super_chat.dart';

/// Preview and live playback share the same logical width and visual scaling.
/// Scale the content before placing the resize or dismiss target. Even a very
/// small overlay keeps a usable handle without compressing the avatar row.
class FloatingChatCard extends StatelessWidget {
  const FloatingChatCard({
    super.key,
    required this.style,
    required this.limit,
    required this.child,
  });
  final SuperChatStyle style;
  final double limit;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final logical = min(style.width, limit);
    final safeWidth = max(
      logical,
      max(232.0, MediaQuery.textScalerOf(context).scale(14) * 15),
    );
    return SizedBox(
      width: logical * style.scale,
      child: Opacity(
        opacity: style.opacity,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.bottomLeft,
          child: SizedBox(width: safeWidth, child: child),
        ),
      ),
    );
  }
}

/// Reserve real space on both sides. A child painting beyond its parent can
/// still lose hit testing at a surrounding fade or transform.
class FloatingChatFrame extends StatelessWidget {
  const FloatingChatFrame({
    super.key,
    required this.card,
    this.resize,
    this.close,
  }) : assert(resize == null || close == null);
  final Widget card;
  final Widget? resize, close;
  static const inset = 24.0;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Padding(
        padding: EdgeInsets.only(
          left: inset,
          right: resize != null ? inset : 6,
          top: close != null ? 6 : 0,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: resize != null ? 48 : 24),
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            alignment: Alignment.bottomLeft,
            child: card,
          ),
        ),
      ),
      if (resize case final handle?)
        Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: inset * 2,
          child: handle,
        ),
      if (close case final button?) Positioned(top: 0, right: 0, child: button),
    ],
  );
}
