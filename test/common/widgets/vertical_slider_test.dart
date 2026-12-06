import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/flutter/vertical_slider.dart';

void main() {
  testWidgets('volume follows vertical taps, drags and keyboard steps', (
    tester,
  ) async {
    double volume = 1;
    final saved = <double>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Center(
            child: SizedBox(
              width: 28,
              height: 140,
              child: StatefulBuilder(
                builder: (context, setState) {
                  return VerticalSlider(
                    value: volume,
                    max: 2,
                    onChanged: (value) => setState(() => volume = value),
                    onChangeEnd: saved.add,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    final center = tester.getCenter(find.byType(VerticalSlider));
    for (final (dy, expected) in [(60.0, 0.0), (-60.0, 2.0), (30.0, 0.5)]) {
      await tester.tapAt(center.translate(0, dy));
      await tester.pump();
      expect(volume, closeTo(expected, 0.001));
      expect(saved.last, closeTo(expected, 0.001));
    }
    final drag = await tester.startGesture(center.translate(0, 30));
    await drag.moveBy(const Offset(0, -30));
    await drag.moveBy(const Offset(0, -30));
    await drag.up();
    await tester.pump();
    expect(volume, closeTo(1.5, 0.001));
    expect(saved.last, closeTo(1.5, 0.001));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(volume, greaterThan(1.5));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(volume, closeTo(1.5, 0.001));
  });
}
