import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/press_feedback.dart';

void main() {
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
        .widget<ScaleTransition>(
          find.descendant(
            of: find.byType(PressFeedback),
            matching: find.byType(ScaleTransition),
          ),
        )
        .scale
        .value;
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
}
