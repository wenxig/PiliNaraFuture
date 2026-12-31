import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/router/route_activity.dart';
import 'package:pilinarafuture/router/route_id.dart';

void main() {
  testWidgets('covered tabs cannot misattribute or complete a replaced page', (
    tester,
  ) async {
    final monitor = PerformanceMonitor(flushTimeout: Duration.zero);
    addTearDown(monitor.dispose);
    final activity = RouteActivity(monitor)
      ..selectRoot(Scene.shorts)
      ..show(RouteId.root);
    expect(monitor.scene, Scene.shorts);
    monitor.start();
    activity
      ..show(RouteId.search)
      ..show(RouteId.videoV)
      ..selectRoot(Scene.dynamics);
    expect(monitor.scene, Scene.video);
    tester.binding.scheduleFrame();
    await tester.pump();
    activity.show(RouteId.root);
    expect(monitor.scene, Scene.dynamics);
    tester.binding.scheduleFrame();
    await tester.pump();
    final pending = monitor.stop();
    await tester.pump(Duration.zero);
    await pending;
    final spans = monitor.report!.spans;
    expect(spans.map((s) => (s.scene, s.outcome)), [
      (Scene.search, Outcome.cancelled),
      (Scene.video, Outcome.success),
      (Scene.dynamics, Outcome.success),
    ]);
  });
}
