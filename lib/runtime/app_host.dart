import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/runtime/lifetime.dart';

/// Mounted above the router so a modal, a player or a restored deep link
/// cannot disable background persistence.
final class AppHost extends StatefulWidget {
  const AppHost({
    required this.lifetime,
    required this.onAttach,
    required this.child,
    this.onLifecycle,
    super.key,
  });

  final AppLifetime lifetime;
  final VoidCallback onAttach;
  final Widget child;
  final ValueChanged<AppLifecycleState>? onLifecycle;

  @override
  State<AppHost> createState() => _AppHostState();
}

final class _AppHostState extends State<AppHost> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final lifetime = widget.lifetime;
    _lifecycle = AppLifecycleListener(
      onResume: lifetime.resume,
      onStateChange: (state) => widget.onLifecycle?.call(state),
      onHide: lifetime.background,
      onPause: lifetime.background,
      onDetach: lifetime.background,
      onExitRequested: () async {
        // Another observer may still veto an OS exit request.
        await lifetime.background();
        return AppExitResponse.exit;
      },
    );
    widget.onAttach();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(widget.lifetime.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
