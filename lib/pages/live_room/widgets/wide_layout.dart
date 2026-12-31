import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/i18n/strings.dart';

class LiveWideLayout extends StatelessWidget {
  const LiveWideLayout({
    super.key,
    required this.aspectRatio,
    required this.widthOverride,
    required this.collapsed,
    required this.fullscreen,
    required this.player,
    required this.chat,
    this.panel,
  });

  static const minPlayer = 400.0;
  static const minChat = 260.0;
  static bool fits(Size size) =>
      size.width >= minPlayer + minChat && size.width > size.height;

  final double aspectRatio;
  final ValueNotifier<double?> widthOverride;
  final bool collapsed;
  final bool fullscreen;
  final Widget Function(Size size) player;
  final Widget chat;
  final Widget? panel;

  static double maxChat(double width) => math.max(
    0.0,
    math.min(
      width - minPlayer,
      math.min(720.0, width * .45),
    ),
  );

  static double chatWidth(Size size, double aspectRatio, double? manual) {
    final limit = maxChat(size.width);
    final lower = math.min(minChat, limit);
    if (manual != null) return manual.clamp(lower, limit);
    // Keep chat readable at 16:9, and give it unused space on wider displays.
    final preferred = (size.width * .225).clamp(minChat, 340.0);
    final spare = size.width - size.height * aspectRatio;
    final target = math.max(
      preferred,
      math.min(spare, math.min(640.0, size.width * .36)),
    );
    return target.clamp(lower, limit);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => ValueListenableBuilder<double?>(
      valueListenable: widthOverride,
      builder: (context, manual, _) {
        final size = constraints.biggest;
        final width = chatWidth(size, aspectRatio, manual);
        final hide = fullscreen || (collapsed && panel == null);
        final right = panel == null
            ? width
            : math.max(width, math.min(340.0, maxChat(size.width)));
        final video = Size(hide ? size.width : size.width - right, size.height);
        return Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              left: 0,
              top: 0,
              width: video.width,
              height: video.height,
              child: player(video),
            ),
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: width,
              child: Offstage(offstage: hide || panel != null, child: chat),
            ),
            if (panel != null)
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: right,
                child: Material(
                  color: ColorScheme.of(context).surface,
                  child: panel,
                ),
              ),
            if (!hide && panel == null && maxChat(size.width) > minChat)
              Positioned(
                left: video.width - 9,
                top: 0,
                bottom: 0,
                width: 18,
                child: _DividerHandle(
                  width: width,
                  maximum: maxChat(size.width),
                  widthOverride: widthOverride,
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _DividerHandle extends StatefulWidget {
  const _DividerHandle({
    required this.width,
    required this.maximum,
    required this.widthOverride,
  });
  final double width;
  final double maximum;
  final ValueNotifier<double?> widthOverride;

  @override
  State<_DividerHandle> createState() => _DividerHandleState();
}

class _DividerHandleState extends State<_DividerHandle> {
  double origin = 0;
  bool active = false;

  void resize(double width) => widget.widthOverride.value = width.clamp(
    LiveWideLayout.minChat,
    widget.maximum,
  );
  void reset() => widget.widthOverride.value = null;

  @override
  Widget build(BuildContext context) {
    final label = tr('live.resizeChat');
    return Semantics(
      label: label,
      onIncrease: () => resize(widget.width + 24),
      onDecrease: () => resize(widget.width - 24),
      onTap: reset,
      child: MouseRegion(
        cursor: SystemMouseCursors.resizeLeftRight,
        onEnter: (_) => setState(() => active = true),
        onExit: (_) => setState(() => active = false),
        child: GestureDetector(
          key: const ValueKey('live-divider'),
          behavior: HitTestBehavior.opaque,
          onDoubleTap: reset,
          onHorizontalDragStart: (d) =>
              origin = widget.width + d.globalPosition.dx,
          onHorizontalDragUpdate: (d) => resize(origin - d.globalPosition.dx),
          child: Center(
            child: Tooltip(
              message: label,
              child: Container(
                width: active ? 5 : 3,
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: active
                      ? ColorScheme.of(context).primary
                      : Colors.white38,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
