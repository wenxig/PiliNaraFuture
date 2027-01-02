import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/list_editor_dialog.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/slider_dialog.dart';

void main() {
  testWidgets('a sanitized pair saves the values displayed after editing', (
    tester,
  ) async {
    (double, double)? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => FilledButton(
              onPressed: () async {
                result = await showAppDialog<(double, double)>(
                  context: context,
                  builder: (_) => const DualSliderDialog(
                    title: Text('width'),
                    description1: Text('home'),
                    description2: Text('other'),
                    min: 150,
                    max: 500,
                    divisions: 35,
                    suffix: 'dp',
                    precise: 0,
                    value1: double.infinity,
                    value2: 701,
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final sliders = find.byType(Slider);
    expect(find.text('150dp'), findsOneWidget);
    expect(find.text('500dp'), findsOneWidget);
    tester.widget<Slider>(sliders.first).onChanged!(179.99999);
    await tester.pump();
    expect(find.text('180dp'), findsOneWidget);
    expect(
      tester.widget<Slider>(sliders.first).semanticFormatterCallback!(180),
      '180dp',
    );
    await tester.tap(find.byType(TextButton).last);
    await tester.pumpAndSettle();
    expect(result, (180, 500));
  });

  testWidgets('千条列表滚动和删除前一项后仍保留编辑草稿', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListEditorDialog(
            title: '关键词',
            initialItems: List.generate(1000, (i) => '词条$i'),
          ),
        ),
      ),
    );
    final fields = find.byType(TextField);
    expect(fields.evaluate().length, lessThan(30));
    await tester.enterText(fields.at(2), '修改后的词条');
    tester.testTextInput.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    final list = find.byType(ListView);
    final scroll = tester.state<ScrollableState>(
      find.descendant(of: list, matching: find.byType(Scrollable)).first,
    );
    scroll.position.jumpTo(5000);
    await tester.pumpAndSettle();
    expect(find.text('修改后的词条'), findsNothing);
    scroll.position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.text('修改后的词条'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(fields.at(1)).controller!.text, '修改后的词条');
  });

  testWidgets('横屏大字号可以滚动到第二个滑块，操作按钮保持可点击', (tester) async {
    await tester.binding.setSurfaceSize(const Size(780, 320));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(780, 320),
            textScaler: TextScaler.linear(1.6),
          ),
          child: Scaffold(
            body: DualSliderDialog(
              title: Text('列表最大列宽（默认240dp）'),
              description1: Text('主页推荐流'),
              description2: Text('其他'),
              value1: 500,
              value2: 150,
              min: 150,
              max: 500,
              divisions: 35,
            ),
          ),
        ),
      ),
    );
    final second = find.byType(Slider).last;
    await tester.ensureVisible(second);
    await tester.pumpAndSettle();
    expect(second.hitTestable(), findsOneWidget);
    expect(find.byType(TextButton).hitTestable(), findsNWidgets(2));
    await tester.tap(second);
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(second).value, greaterThan(150));
  });
}
