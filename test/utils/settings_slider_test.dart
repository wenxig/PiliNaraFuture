import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/pages/setting/widgets/settings_slider.dart';

void main() {
  testWidgets(
    'drag previews are throttled, release commits once and cancel discards',
    (tester) async {
      final previews = <double>[], commits = <double>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SettingsSlider(
              value: 0.5,
              min: 0,
              max: 1,
              onPreview: previews.add,
              onCommit: commits.add,
            ),
          ),
        ),
      );
      final center = tester.getCenter(find.byType(Slider));
      final drag = await tester.startGesture(center);
      for (var i = 0; i < 20; i++) {
        await drag.moveBy(const Offset(6, 0));
        await tester.pump(const Duration(milliseconds: 4));
      }
      expect(previews.length, inInclusiveRange(1, 3));
      expect(commits, isEmpty);
      await drag.up();
      await tester.pump();
      expect(commits.length, 1);
      expect(commits.single, previews.last);
      final cancelled = await tester.startGesture(center);
      await cancelled.moveBy(const Offset(-100, 0));
      await tester.pump(const Duration(milliseconds: 50));
      await cancelled.cancel();
      await tester.pump(const Duration(milliseconds: 250));
      expect(commits.length, 1);
      expect(previews.last, 0.5);
    },
  );
  testWidgets('rapid discrete changes only commit the final value', (
    tester,
  ) async {
    final commits = <double>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SettingsSlider(
            value: 0.5,
            min: 0,
            max: 1,
            onCommit: commits.add,
          ),
        ),
      ),
    );
    for (final v in [.6, .7, .8]) {
      final slider = tester.widget<Slider>(find.byType(Slider));
      slider.onChangeStart!(v);
      slider.onChanged!(v);
      slider.onChangeEnd!(v);
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(commits, isEmpty);
    await tester.pump(const Duration(milliseconds: 180));
    expect(commits, [.8]);
  });
}
