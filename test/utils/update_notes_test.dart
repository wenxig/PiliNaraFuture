import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/utils/update.dart';

void main() {
  testWidgets('更新说明随弹窗主题切换文字和链接颜色', (tester) async {
    for (final theme in [
      ThemeData.light(),
      ThemeData.dark(),
      ThemeData.light(),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const AlertDialog(
            content: UpdateNotes(
              '# 标题\n\n正文\n\n- 条目\n\n[链接](https://example.com)',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final label in ['标题', '正文', '条目', '链接']) {
        final rich = tester.widget<RichText>(
          find.byWidgetPredicate(
            (w) => w is RichText && w.text.toPlainText() == label,
          ),
        );
        Color? color;
        rich.text.visitChildren((span) {
          if (span.toPlainText() == label) color = span.style?.color ?? color;
          return true;
        });
        expect(
          color ?? rich.text.style?.color,
          label == '链接'
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurface,
          reason: label,
        );
      }
    }
  });
}
