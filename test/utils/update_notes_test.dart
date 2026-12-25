import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/utils/update.dart';

void main() {
  testWidgets('长说明适配小屏、横屏和桌面，大字号滚动时操作区保持可用', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final size in const [
      Size(320, 568),
      Size(640, 320),
      Size(1280, 960),
    ]) {
      await tester.binding.setSurfaceSize(size);
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              textScaler: const TextScaler.linear(1.5),
            ),
            child: UpdateDialog(
              version: 'v3.0.0-next.123+20261225',
              body: List.filled(30, '## 更新内容\n\n- 改善更新说明的阅读体验').join('\n\n'),
              actions: [
                TextButton(onPressed: () {}, child: const Text('不再提醒')),
                TextButton(onPressed: () {}, child: const Text('取消')),
                FilledButton(
                  onPressed: () => tapped = true,
                  child: const Text('下载 APK'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final notes = find.byType(UpdateNotes);
      final download = find.text('下载 APK');
      final before = tester.getTopLeft(notes);
      final button = tester.getCenter(download);
      expect(tester.getSize(notes).width, lessThanOrEqualTo(680));
      expect(
        tester.getSize(notes).width,
        greaterThan(size.width < 500 ? 240 : 480),
      );
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(notes).dy, lessThan(before.dy));
      expect(tester.getCenter(download), button);
      await tester.tap(download);
      expect(tapped, isTrue);
      expect(tester.takeException(), isNull);
    }
  });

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
