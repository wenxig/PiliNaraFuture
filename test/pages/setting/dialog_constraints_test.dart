import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/pages/setting/widgets/dual_slider_dialog.dart';
import 'package:pilinarafuture/pages/setting/widgets/list_editor_dialog.dart';

void main() {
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
