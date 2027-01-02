import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/design/viewport.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/visuals.dart';

/// Keep logical layout metrics and input coordinates on the same scale,
/// including settings restored while a page or a modal is still open.
class ViewportPreferences extends StatefulWidget {
  const ViewportPreferences({
    super.key,
    required this.child,
    required this.android,
    required this.applyScale,
  });
  final Widget child;
  final bool android;
  final ValueChanged<double> applyScale;

  @override
  State<ViewportPreferences> createState() => _ViewportPreferencesState();
}

class _ViewportPreferencesState extends State<ViewportPreferences> {
  late final VoidCallback _stop;
  late double _scale;
  late double _text;

  @override
  void initState() {
    super.initState();
    _scale = prefs.uiScale;
    _text = prefs.defaultTextScale;
    _stop = prefs.observe({K.uiScale: _sync, K.defaultTextScale: _sync});
  }

  void _sync() {
    if (!mounted) return;
    final scale = prefs.uiScale;
    final text = prefs.defaultTextScale;
    if (scale == _scale && text == _text) return;
    if (scale != _scale) widget.applyScale(scale);
    setState(() {
      _scale = scale;
      _text = text;
    });
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppViewport(
    scale: _scale,
    textScale: _text,
    android: widget.android,
    child: widget.child,
  );
}
