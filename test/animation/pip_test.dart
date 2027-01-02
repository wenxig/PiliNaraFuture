import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/features/player/presentation/window.dart';

void main() {
  testWidgets('hidden controls immediately pass taps through the fade', (
    t,
  ) async {
    var video = 0;
    var controls = 0;
    Future<void> show(bool visible) => t.pumpWidget(
      MaterialApp(
        home: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => video++,
            ),
            PipControlsOverlay(
              visible: visible,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => controls++,
                child: const Text('close'),
              ),
            ),
          ],
        ),
      ),
    );
    await show(true);
    await t.tapAt(const Offset(20, 20));
    expect(controls, 1);
    await show(false);
    await t.tapAt(const Offset(20, 20));
    expect(video, 1);
    expect(controls, 1);
    double opacity() => t
        .widget<FadeTransition>(
          find.descendant(
            of: find.byType(PipControlsOverlay),
            matching: find.byType(FadeTransition),
          ),
        )
        .opacity
        .value;
    await t.pump(const Duration(milliseconds: 60));
    expect(opacity(), inExclusiveRange(0, 1));
    await t.pump(const Duration(milliseconds: 60));
    expect(opacity(), 0);
  });
}
