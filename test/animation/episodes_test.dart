import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/episode_scroll.dart';

void main() {
  test('distance buckets are symmetric', () {
    for (final sign in [-1, 1]) {
      expect(
        [0, 50, 51, 100, 200].map(
          (x) => episodeScrollDuration(x * sign.toDouble(), 100).inMilliseconds,
        ),
        [160, 160, 200, 200, 240],
      );
    }
  });
  testWidgets('scroll, reverse, jump and zero distance', (t) async {
    final c = ScrollController();
    addTearDown(c.dispose);
    Future<void> show(bool reduced) => t.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: ListView(
            controller: c,
            children: const [SizedBox(height: 3000)],
          ),
        ),
      ),
    );
    await show(false);
    void go(double x) => scrollToEpisode(
      t.element(find.byType(ListView)),
      c.position,
      x,
      animate: true,
    );
    go(0);
    expect(c.position.isScrollingNotifier.value, isFalse);
    go(1200);
    await t.pump();
    await t.pump(const Duration(milliseconds: 120));
    expect(c.offset, inExclusiveRange(0, 1200));
    go(0);
    await t.pump();
    await t.pump(const Duration(milliseconds: 240));
    expect(c.offset, 0);
    await show(true);
    go(1200);
    expect(c.offset, 1200);
  });
}
