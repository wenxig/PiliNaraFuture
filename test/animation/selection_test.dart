import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/select_mask.dart';

void main() {
  testWidgets('selection reverses without resizing', (t) async {
    Future<void> show(bool checked, [bool reduced = false]) => t.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: selectMask(const ColorScheme.light(), checked),
        ),
      ),
    );
    await show(false);
    final size = t.getSize(find.byType(AnimatedScale));
    await show(true);
    await t.pump(const Duration(milliseconds: 70));
    double scale() => t
        .widget<ScaleTransition>(
          find.descendant(
            of: find.byType(AnimatedScale),
            matching: find.byType(ScaleTransition),
          ),
        )
        .scale
        .value;
    final mid = scale();
    expect(mid, inExclusiveRange(.94, 1));
    await show(false);
    expect(scale(), mid);
    await t.pump(const Duration(milliseconds: 140));
    expect(scale(), .94);
    expect(t.getSize(find.byType(AnimatedScale)), size);
    await show(false, true);
    await t.pump(const Duration(milliseconds: 140));
    expect(scale(), 1);
  });
}
