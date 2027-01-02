import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/loading_widget/m3e_loading_indicator.dart';
import 'package:pilinarafuture/features/player/presentation/speed_lock_arrows.dart';

void main() {
  testWidgets('loader and both arrow directions pause and resume', (t) async {
    Future<void> show(bool reduced) => t.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: const Row(
            children: [
              M3ELoadingIndicator(),
              SpeedLockArrows(),
              SpeedLockArrows(down: true),
            ],
          ),
        ),
      ),
    );
    await show(false);
    await t.pump(const Duration(milliseconds: 150));
    expect(t.binding.transientCallbackCount, 3);
    await show(true);
    await t.pump(const Duration(seconds: 2));
    expect(t.binding.transientCallbackCount, 0);
    final raw = t.widget<RawM3ELoadingIndicator>(
      find.byType(RawM3ELoadingIndicator),
    );
    expect(raw.angle, 0);
    expect(raw.progress, 0);
    expect(
      t
          .widgetList<Opacity>(
            find.descendant(
              of: find.byType(SpeedLockArrows),
              matching: find.byType(Opacity),
            ),
          )
          .map((w) => w.opacity),
      [1, 1, 1, 1],
    );
    await show(false);
    await t.pump(const Duration(milliseconds: 175));
    expect(t.binding.transientCallbackCount, 3);
    expect(
      t
          .widget<RawM3ELoadingIndicator>(find.byType(RawM3ELoadingIndicator))
          .angle,
      isNot(0),
    );
  });
}
