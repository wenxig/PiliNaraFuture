import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/observability/recording.dart';

void main() {
  testWidgets(
    'record at the two boundaries and periodically, never after clear',
    (tester) async {
      final monitor = PerformanceMonitor()..start();
      addTearDown(monitor.dispose);
      await tester.pump(const Duration(seconds: 10));
      monitor.scene = Scene.settings;
      final stop = monitor.stop();
      await tester.pump(const Duration(seconds: 5));
      await stop;
      final resources = monitor.report!.resources;
      expect(resources.length, 4);
      expect(resources.first.scene, Scene.startup);
      expect(resources.last.scene, Scene.settings);
      expect(resources.last.imageBytes, greaterThanOrEqualTo(0));
      monitor
        ..start()
        ..clear();
      await tester.pump(const Duration(seconds: 7));
      expect(monitor.report, isNull);
    },
  );

  test('slow frame ranking uses budget ratio and stays bounded', () {
    final capture = Recording();
    for (var i = 1; i <= 8; i++) {
      capture
        ..submitted(i, Scene.home, 60)
        ..rendered(i, i * 5000, 300, 45000);
    }
    capture
      ..submitted(9, Scene.video, 120)
      ..rendered(9, 300, 21000, 23000);
    final report = capture.report();
    expect(report.slowFrames.length, 5);
    expect(report.slowFrames.first.scene, Scene.video);
    expect(report.slowFrames.last.buildUs, 25000);
    expect(Distribution([]).mean, isNull);
    expect(Distribution([100, 501]).mean, 300.5);
    expect(
      jsonDecode(jsonEncode(report))['summary']['buildUs']['mean'],
      closeTo(20033.333, 0.01),
    );
  });
}
