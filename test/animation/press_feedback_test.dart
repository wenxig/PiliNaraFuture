import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/press.dart';
import 'package:pilinarafuture/design/press_target.dart';

void main() {
  testWidgets('a removed press target ignores the rest of the gesture', (
    t,
  ) async {
    for (final reduced in [false, true]) {
      for (final move in [false, true]) {
        await t.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: const PressFeedback(
                enabled: true,
                dimWhenReduced: true,
                child: SizedBox.expand(),
              ),
            ),
          ),
        );
        final gesture = await t.startGesture(const Offset(80, 80));
        await t.pump();
        await t.pumpWidget(const SizedBox.shrink());
        if (move) await gesture.moveBy(const Offset(30, 0));
        await gesture.up();
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }
    }
  });

  testWidgets('press responds before tap, reverses and cancels on scroll', (
    t,
  ) async {
    var taps = 0;
    Future<void> show({bool reduced = false, bool enabled = true}) =>
        t.pumpWidget(
          MaterialApp(
            theme: ThemeData(
              filledButtonTheme: const FilledButtonThemeData(
                style: ButtonStyle(
                  backgroundBuilder: PressFeedback.buttonLayer,
                ),
              ),
            ),
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: Scaffold(
                body: ListView(
                  children: [
                    Center(
                      child: FilledButton(
                        onPressed: enabled ? () => taps++ : null,
                        child: const Text('A'),
                      ),
                    ),
                    const SizedBox(height: 2000),
                  ],
                ),
              ),
            ),
          ),
        );
    double scale() => t
        .widget<Transform>(
          find
              .descendant(
                of: find.byType(PressFeedback),
                matching: find.byType(Transform),
              )
              .first,
        )
        .transform
        .storage[0];
    await show();
    final center = t.getCenter(find.text('A'));
    final g = await t.startGesture(center);
    await t.pump();
    await t.pump(const Duration(milliseconds: 45));
    expect(scale(), inExclusiveRange(.96, 1));
    expect(taps, 0);
    final mid = scale();
    await g.up();
    await t.pump();
    expect(scale(), closeTo(mid, .00001));
    await t.pumpAndSettle();
    expect(taps, 1);
    expect(scale(), 1);
    final drag = await t.startGesture(center);
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    await drag.moveBy(const Offset(0, -35));
    await t.pumpAndSettle();
    expect(scale(), 1);
    await drag.up();
    expect(taps, 1);
    await show(reduced: true);
    final hold = await t.startGesture(center);
    await t.pumpAndSettle();
    expect(scale(), 1);
    await hold.up();
    expect(taps, 2);
    await show(enabled: false);
    await t.tapAt(center);
    await t.pumpAndSettle();
    expect(taps, 2);
    expect(scale(), 1);
  });
  testWidgets(
    'only the deepest control responds, a second pointer restores scale, and long/secondary taps stay separate',
    (t) async {
      final taps = <String>[];
      Widget tree({bool reduced = false}) => MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Scaffold(
            body: Center(
              child: PressTarget(
                onTap: () => taps.add('card'),
                behavior: .opaque,
                child: SizedBox(
                  width: 360,
                  height: 120,
                  child: Center(
                    child: PressTarget(
                      onTap: () => taps.add('inner'),
                      onLongPress: () => taps.add('long'),
                      onSecondaryTap: () => taps.add('secondary'),
                      child: const ColoredBox(
                        color: Colors.blue,
                        child: SizedBox(width: 60, height: 60),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpWidget(tree());
      List<double> scales() => t
          .widgetList<Transform>(
            find.descendant(
              of: find.byType(PressTarget).first,
              matching: find.byType(Transform),
            ),
          )
          .map((widget) => widget.transform.storage[0])
          .toList();
      const center = Offset(400, 300);
      final first = await t.startGesture(center);
      await t.pump();
      await t.pump(const Duration(milliseconds: 150));
      expect(scales().first, 1);
      expect(scales().last, closeTo(.96, .001));
      final second = await t.startGesture(center + const Offset(5, 5));
      await t.pump();
      await t.pump(const Duration(milliseconds: 250));
      expect(scales().first, 1);
      expect(scales().last, closeTo(1, .001));
      await first.cancel();
      await second.cancel();
      expect(taps, isEmpty);
      await t.longPressAt(center);
      await t.tapAt(center, buttons: kSecondaryMouseButton);
      await t.tapAt(center);
      await t.pumpAndSettle();
      expect(taps, ['long', 'secondary', 'inner']);
      final padded = await t.startGesture(center + const Offset(170, 0));
      await t.pumpAndSettle();
      expect(scales().first, closeTo(1 - 4 / 360, .0001));
      expect(scales().last, 1);
      await t.pumpWidget(tree(reduced: true));
      expect(scales(), [1, 1]);
      await padded.cancel();
      final reduced = await t.startGesture(center);
      await t.pump();
      expect(scales(), [1, 1]);
      expect(
        t
            .widgetList<Opacity>(
              find.descendant(
                of: find.byType(PressTarget).first,
                matching: find.byType(Opacity),
              ),
            )
            .map((w) => w.opacity),
        [1, .74],
      );
      await reduced.cancel();
      await t.pump();
    },
  );

  testWidgets(
    'transparent padding passes through and the keyboard activates only enabled controls',
    (t) async {
      final tapped = <int>[];
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              alignment: Alignment.center,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => tapped.add(0),
                  child: const SizedBox.expand(),
                ),
                PressTarget(
                  onTap: () => tapped.add(1),
                  child: const SizedBox(
                    width: 160,
                    height: 80,
                    child: Center(child: Text('play')),
                  ),
                ),
                const Positioned(
                  top: 0,
                  child: PressTarget(onTap: null, child: Text('off')),
                ),
              ],
            ),
          ),
        ),
      );
      await t.tapAt(const Offset(470, 300));
      await t.tap(find.text('play'));
      await t.pumpAndSettle();
      expect(tapped, [0, 1]);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.sendKeyEvent(LogicalKeyboardKey.space);
      await t.pump();
      expect(tapped, [0, 1, 1, 1]);
      await t.tap(find.text('off'));
      await t.pumpAndSettle();
      expect(tapped, [0, 1, 1, 1]);
    },
  );
}
