import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/bars.dart';

void main() {
  testWidgets('bar reverses at midpoint and jumps with reduced motion', (
    t,
  ) async {
    late double fraction;
    Future<void> show(bool shown, [bool reduced = false]) => t.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: BarHideTransition(
          shown: shown,
          builder: (_, v, _) {
            fraction = v;
            return const SizedBox();
          },
        ),
      ),
    );
    await show(true);
    expect(fraction, 0);
    await show(false);
    await t.pump(const Duration(milliseconds: 120));
    final mid = fraction;
    expect(mid, inExclusiveRange(0, 1));
    await show(true);
    expect(fraction, mid);
    await t.pump(const Duration(milliseconds: 240));
    expect(fraction, 0);
    await show(false, true);
    await t.pump();
    expect(fraction, 1);
  });

  for (final top in [true, false]) {
    testWidgets('a clipped bar returns space, input and semantics, top=$top', (
      t,
    ) async {
      var presses = 0;
      final focus = FocusNode();
      addTearDown(focus.dispose);
      const slot = ValueKey('slot');
      const button = ValueKey('button');
      Future<void> show(double hidden, {bool interactive = true}) =>
          t.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Column(
                  children: [
                    SlidingBar(
                      key: slot,
                      hiddenFraction: hidden,
                      slideUp: top,
                      interactive: interactive,
                      child: SizedBox(
                        width: 240,
                        height: 80,
                        child: TextButton(
                          key: button,
                          focusNode: focus,
                          onPressed: () => presses++,
                          child: const Text('bar action'),
                        ),
                      ),
                    ),
                    const Expanded(child: SizedBox()),
                  ],
                ),
              ),
            ),
          );
      await show(.25);
      final element = t.element(find.byKey(button));
      expect(t.getSize(find.byKey(slot)).height, 60);
      expect(t.getTopLeft(find.byKey(button)).dy, top ? -20 : 0);
      await t.tap(find.byKey(slot));
      expect(presses, 1);
      expect(find.semantics.byLabel('bar action'), findsOne);
      await show(.5, interactive: false);
      await t.tapAt(t.getCenter(find.byKey(slot)));
      expect(presses, 1);
      expect(find.semantics.byLabel('bar action'), findsNothing);
      await show(1);
      expect(t.getSize(find.byKey(slot)).height, 0);
      expect(TickerMode.valuesOf(element).enabled, isFalse);
      expect(focus.canRequestFocus, isFalse);
      await show(0);
      expect(t.element(find.byKey(button)), same(element));
      expect(TickerMode.valuesOf(element).enabled, isTrue);
      expect(focus.canRequestFocus, isTrue);
      await t.tap(find.byKey(button));
      expect(presses, 2);
    });
  }
}
