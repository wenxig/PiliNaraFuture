import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/pages/video/reply/widgets/reply_sort_button.dart';

void main() {
  testWidgets('窄屏大字号下排序按钮可换行，切换主题后仍可点击', (tester) async {
    var taps = 0;
    for (final theme in [ThemeData.light(), ThemeData.dark()]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Center(
              child: SizedBox(
                width: 108,
                child: ReplySortButton(
                  label: '按时间排序',
                  onPressed: () => taps++,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(ReplySortButton));
      await tester.pumpAndSettle();
    }
    expect(taps, 2);
  });
}
