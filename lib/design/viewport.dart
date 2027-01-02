import 'dart:ui' show DisplayFeature;

import 'package:flutter/widgets.dart';

/// Aligns inherited logical geometry with the render view's UI scale. A
/// custom text scale replaces the system scaler only when explicitly set.
class AppViewport extends StatefulWidget {
  const AppViewport({
    super.key,
    required this.child,
    required this.android,
    required this.scale,
    required this.textScale,
  }) : assert(scale > 0),
       assert(textScale > 0);

  final Widget child;
  final bool android;
  final double scale;
  final double textScale;

  /// Stabilize only this window while system bars are being hidden. Older
  /// completions must not release a newer transition's insets.
  static Future<void> holdInsets(
    BuildContext context,
    EdgeInsets padding,
    Future<void>? Function() change,
  ) async {
    final viewport = context.findAncestorStateOfType<_ViewportState>();
    if (viewport == null) {
      await change();
      return;
    }
    await viewport.hold(padding, change);
  }

  @override
  State<AppViewport> createState() => _ViewportState();
}

class _ViewportState extends State<AppViewport> {
  int _generation = 0;
  EdgeInsets? _held;

  Future<void> hold(EdgeInsets padding, Future<void>? Function() change) async {
    final generation = ++_generation;
    _held = padding;
    try {
      await change();
    } finally {
      await WidgetsBinding.instance.endOfFrame;
      if (mounted && generation == _generation) setState(() => _held = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = MediaQuery.of(context);
    final scale = widget.scale;
    final safe = data.viewPadding;
    // HyperOS floating windows can report an inset almost as tall as the
    // window. Keep legitimate insets on the other edges.
    final limit = data.size.height * .4;
    final top = widget.android && safe.top > limit;
    final bottom = widget.android && safe.bottom > limit;
    EdgeInsets adjust(EdgeInsets padding) =>
        _held ??
        padding.copyWith(
              top: top ? 0 : padding.top,
              bottom: bottom ? 0 : padding.bottom,
            ) /
            scale;
    return MediaQuery(
      data: data.copyWith(
        textScaler: widget.textScale == 1
            ? data.textScaler
            : TextScaler.linear(widget.textScale),
        padding: adjust(data.padding),
        viewPadding: adjust(safe),
        size: data.size / scale,
        devicePixelRatio: data.devicePixelRatio * scale,
        viewInsets: data.viewInsets / scale,
        systemGestureInsets: data.systemGestureInsets / scale,
        displayFeatures: scale == 1 || data.displayFeatures.isEmpty
            ? data.displayFeatures
            : [
                for (final feature in data.displayFeatures)
                  DisplayFeature(
                    bounds: Rect.fromPoints(
                      feature.bounds.topLeft / scale,
                      feature.bounds.bottomRight / scale,
                    ),
                    type: feature.type,
                    state: feature.state,
                  ),
              ],
      ),
      child: widget.child,
    );
  }
}
