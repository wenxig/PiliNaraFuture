import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/main_layout.dart';

void main() {
  testWidgets('bar reverses at midpoint and jumps with reduced motion', (
    t,
  ) async {
    late double fraction;
    Future<void> show(bool shown, [bool reduced = false]) => t.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: BottomNavHideTransition(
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
}
