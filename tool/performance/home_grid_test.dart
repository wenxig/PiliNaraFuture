import 'fixtures.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/video_card/video_card_v.dart';
import 'package:pilinarafuture/models/model_rec_video_item.dart';
import 'package:pilinarafuture/observability/report.dart';

/// Measures host work in Flutter's debug test binding. Timing includes layout,
/// widget creation and synchronous framework work, not GPU frame delivery.
void main() {
  setUpAll(openFixtureStorage);
  tearDownAll(closeFixtureStorage);
  testWidgets('profile recommendation card structure and scrolling', (
    tester,
  ) async {
    final variants = <String, Widget Function(RcmdVideoItemModel)>{
      'current': (video) => VideoCardV(videoItem: video),
    };
    for (var pass = 0; pass < 8; pass++) {
      final order = pass.isEven
          ? variants.keys
          : variants.keys.toList().reversed;
      for (final variant in order) {
        final fixture = ScrollFixture(Scene.home, homeCard: variants[variant]);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(width: 390, height: 600, child: fixture.body),
              ),
            ),
          ),
        );
        await tester.pump();
        final root = find.byType(VideoCardV).first;
        final node = tester.element(root);
        var widgets = 0, render = 0;
        void count(Element element) {
          widgets++;
          if (element is RenderObjectElement) render++;
          element.visitChildren(count);
        }

        count(node);
        final scroll = fixture.controller;
        final timer = Stopwatch()..start();
        for (final direction in [1, -1]) {
          for (var step = 1; step <= 50; step++) {
            scroll.jumpTo((direction > 0 ? step : 50 - step) * 120.0);
            await tester.pump(const Duration(milliseconds: 16));
          }
        }
        timer.stop();
        expect(scroll.offset, 0);
        expect(tester.takeException(), isNull);
        // ignore: avoid_print
        print(
          'HOME_GRID $variant $pass $widgets $render ${timer.elapsedMicroseconds}',
        );
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
        fixture.dispose();
      }
    }
  }, timeout: const Timeout(Duration(minutes: 4)));
}
