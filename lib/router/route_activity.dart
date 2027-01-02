import 'package:flutter/scheduler.dart';

import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/router/route_id.dart';

/// Only accepts compile-time route IDs. Never retain route parameters, page
/// instances, search terms or addresses, even temporarily in a recording.
final class RouteActivity {
  RouteActivity(this._monitor);
  final PerformanceMonitor _monitor;

  Scene _root = Scene.home;
  RouteId? _top;
  TraceSpan? _pending;

  void selectRoot(Scene scene) {
    if (scene == _root) return;
    _root = scene;
    if (_top == RouteId.root) _show(scene);
  }

  void show(RouteId id) {
    _top = id;
    _show(switch (id) {
      RouteId.root => _root,
      RouteId.home || RouteId.hot || RouteId.rank => Scene.home,
      RouteId.shorts => Scene.shorts,
      RouteId.videoV || RouteId.videoWeb || RouteId.audio => Scene.video,
      RouteId.articlePage || RouteId.articleList => Scene.article,
      RouteId.dynamics ||
      RouteId.dynamicDetail ||
      RouteId.dynTopic ||
      RouteId.dynTopicRcmd ||
      RouteId.memberDynamics => Scene.dynamics,
      RouteId.replyThread ||
      RouteId.mainReply ||
      RouteId.myReply ||
      RouteId.subDetail ||
      RouteId.replyMe => Scene.comments,
      _ when id.pattern.startsWith('/settings') => Scene.settings,
      _ when id.pattern.startsWith('/live') => Scene.live,
      _ when id.pattern.startsWith('/download') => Scene.downloads,
      _ when id.pattern.startsWith('/search') => Scene.search,
      _ when id.pattern.startsWith('/space') => Scene.member,
      _ => Scene.other,
    });
  }

  void _show(Scene scene) {
    _monitor.scene = scene;
    _pending?.end(Outcome.cancelled);
    final span = _pending = _monitor.begin(Operation.navigation);
    if (span == null) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (_pending != span) return;
      span.end();
      _pending = null;
    });
  }
}
