import 'package:pilinarafuture/settings/display.dart';
import 'package:pilinarafuture/settings/settings.dart';

// Copyright 2014 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:piliplus_share/refresh_scroll_physics_mixin.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/scroll_behavior.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show BouncingScrollPhysicsExt;
import 'package:pilinarafuture/design/motion/pull_mark.dart';
import 'package:pilinarafuture/design/motion/reveal.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/state/signals.dart';

class RefreshGestureRegion extends StatefulWidget {
  const RefreshGestureRegion({super.key, required this.child});

  final Widget child;

  static bool allowsRefresh(BuildContext context) =>
      context
          .findAncestorStateOfType<_RefreshGestureRegionState>()
          ?._pointers
          .isNotEmpty ??
      true;

  @override
  State<RefreshGestureRegion> createState() => _RefreshGestureRegionState();
}

class _RefreshGestureRegionState extends State<RefreshGestureRegion> {
  final _pointers = <int>{};

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (event) => _pointers.add(event.pointer),
    onPointerUp: (event) => _pointers.remove(event.pointer),
    onPointerCancel: (event) => _pointers.remove(event.pointer),
    child: widget.child,
  );
}

enum _Phase { idle, pulling, pending, shrinking, returning }

/// Read the distance at gesture start. An active pull keeps its geometry
/// even if another window changes the setting in the meantime.
double get refreshDragExtent =>
    PullMark.triggerDistance(prefs.refreshDisplacement);

class AppRefresh extends StatefulWidget {
  const AppRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.isClampingScrollPhysics = false,
    this.gap,
  });

  final RefreshCallback onRefresh;
  final Widget child;
  final bool isClampingScrollPhysics;
  final double? gap;

  @override
  AppRefreshState createState() => AppRefreshState();
}

class AppRefreshState extends State<AppRefresh> with TickerProviderStateMixin {
  late final _travel = AnimationController(
    vsync: this,
    upperBound: PullMark.limit,
  );
  late final _scale = AnimationController(vsync: this, value: 1);
  _Phase _phase = .idle;
  bool _animated = false;
  double _gap = 0;
  double _drag = 0;
  Completer<void>? _pending;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animated =
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (_animated) return;
    if (_phase == .pending) {
      _travel.value = 1;
    } else if (_phase == .returning || _phase == .shrinking) {
      _phase = .idle;
      _travel.stop();
      _scale.stop();
    }
  }

  @override
  void dispose() {
    _pending?.complete();
    _pending = null;
    _travel.dispose();
    _scale.dispose();
    super.dispose();
  }

  void _start({bool programmatic = false}) {
    if (_phase == .returning) {
      _travel.stop();
      _drag = _travel.value * PullMark.triggerDistance(_gap);
      return;
    }
    if (programmatic && _phase == .shrinking && _animated) {
      _scale.animateTo(1, duration: AppMotion.press, curve: AppMotion.out);
      return;
    }
    _gap = widget.gap ?? prefs.refreshDisplacement;
    _drag = 0;
    _travel.value = 0;
    _scale.value = 1;
  }

  bool _pull(double pixels) {
    if (_phase != .pulling) return false;
    final range = PullMark.triggerDistance(_gap);
    _drag = (_drag + pixels).clamp(0.0, range * PullMark.limit);
    _travel.value = _drag / range;
    return true;
  }

  bool _consumeReturn(double pixels) => _travel.value > 0 && _pull(pixels);

  bool _scroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final details = switch (n) {
      OverscrollNotification() => n.dragDetails,
      ScrollUpdateNotification() => n.dragDetails,
      _ => null,
    };
    if ((_phase == .idle || _phase == .returning || _phase == .shrinking) &&
        n.metrics.extentBefore == 0 &&
        details != null &&
        details.delta.dy > 0 &&
        RefreshGestureRegion.allowsRefresh(context)) {
      _start();
      setState(() => _phase = .pulling);
      // The portion consumed reaching the top does not count toward the pull.
      if (n is OverscrollNotification) {
        _pull(-n.overscroll);
      } else if (n.metrics.outOfRange) {
        _pull(n.metrics.minScrollExtent - n.metrics.pixels);
      }
      return false;
    }
    if (_phase != .pulling) return false;
    if (n is ScrollUpdateNotification) {
      if (n.dragDetails == null && _travel.value >= 1) {
        _release();
      } else {
        _pull(-(n.scrollDelta ?? 0));
      }
    } else if (n is OverscrollNotification) {
      _pull(-n.overscroll);
    } else if (n is ScrollEndNotification) {
      _release();
    }
    return false;
  }

  void _release() {
    if (_travel.value < 1) {
      _dismiss(done: false);
    } else {
      show().catchError((Object error, StackTrace stack) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'AppRefresh',
          ),
        );
      });
    }
  }

  void _dismiss({required bool done}) {
    if (!_animated) {
      setState(() => _phase = .idle);
      return;
    }
    final phase = done ? _Phase.shrinking : _Phase.returning;
    setState(() => _phase = phase);
    final controller = done ? _scale : _travel;
    controller
        .animateTo(0, duration: AppMotion.standard, curve: AppMotion.out)
        .whenCompleteOrCancel(() {
          if (mounted && _phase == phase && controller.value == 0) {
            setState(() => _phase = .idle);
          }
        });
  }

  /// Concurrent callers join the same load. Gesture settling never delays
  /// work or owns its completion. Disposal releases awaiters even when a
  /// callback belongs to a longer-lived repository.
  Future<void> show() {
    if (!mounted) return Future.value();
    final pending = _pending;
    if (pending != null) return pending.future;
    final request = _pending = Completer<void>();
    if (_phase != .pulling) _start(programmatic: true);
    setState(() => _phase = .pending);
    if (_animated) {
      _travel.animateTo(1, duration: AppMotion.title, curve: AppMotion.out);
    } else {
      _travel.value = 1;
    }
    _run(request);
    return request.future;
  }

  Future<void> _run(Completer<void> request) async {
    try {
      await appPerformance.measure(Operation.pullRefresh, widget.onRefresh);
      if (!request.isCompleted) request.complete();
    } catch (error, stack) {
      if (!request.isCompleted) request.completeError(error, stack);
    } finally {
      if (_pending == request) {
        _pending = null;
        _dismiss(done: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = NotificationListener<ScrollNotification>(
      onNotification: _scroll,
      child: NotificationListener<OverscrollIndicatorNotification>(
        onNotification: (n) {
          if (n.depth != 0 || !n.leading || _phase != .pulling) return false;
          n.disallowIndicator();
          return true;
        },
        child: widget.child,
      ),
    );
    final stack = Stack(
      fit: StackFit.expand,
      children: [
        body,
        if (_phase != .idle)
          PullMark(
            gap: _gap,
            travel: _travel,
            scale: _scale,
            busy: _phase == .pending || _phase == .shrinking,
          ),
      ],
    );
    if (PlatformUtils.isDarwin && !widget.isClampingScrollPhysics) return stack;
    const physics = RangeMaintainingScrollPhysics();
    return ScrollConfiguration(
      behavior: RefreshScrollBehavior(
        scrollPhysics: PlatformUtils.isDarwin
            ? RefreshScrollPhysicsIOS(parent: physics, onDrag: _consumeReturn)
            : RefreshScrollPhysics(parent: physics, onDrag: _consumeReturn),
      ),
      child: stack,
    );
  }
}

class RefreshOverlay extends StatelessWidget {
  const RefreshOverlay({super.key, required this.refreshing, this.offset = 0});
  final ReadonlySignal<bool> refreshing;
  final double offset;

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (context) => Positioned(
      left: 0,
      right: 0,
      top: prefs.refreshDisplacement + offset,
      child: IgnorePointer(
        child: Reveal(
          visible: refreshing.value,
          beginScale: .75,
          child: Center(
            child: SizedBox.square(
              dimension: 40,
              child: RefreshProgressIndicator(
                strokeWidth: 2.5,
                value: MediaQuery.disableAnimationsOf(context) ? .75 : null,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class RefreshScrollBehavior extends CustomScrollBehavior {
  const RefreshScrollBehavior({
    required this.scrollPhysics,
  });

  final RefreshScrollPhysicsMixin scrollPhysics;

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return scrollPhysics;
  }
}

class RefreshScrollPhysics extends ClampingScrollPhysics
    with RefreshScrollPhysicsMixin {
  const RefreshScrollPhysics({
    super.parent,
    required this.onDrag,
  });

  @override
  final OnDrag onDrag;

  @override
  RefreshScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return RefreshScrollPhysics(parent: buildParent(ancestor), onDrag: onDrag);
  }
}

class RefreshScrollPhysicsIOS extends BouncingScrollPhysicsExt
    with RefreshScrollPhysicsMixin {
  const RefreshScrollPhysicsIOS({super.parent, required this.onDrag});

  @override
  final OnDrag onDrag;

  @override
  RefreshScrollPhysicsIOS applyTo(ScrollPhysics? ancestor) {
    return RefreshScrollPhysicsIOS(
      parent: buildParent(ancestor),
      onDrag: onDrag,
    );
  }
}
