import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/pages/setting/widgets/multi_select_dialog.dart';

void main() {
  const values = {1: '甲', 2: '乙', 3: '丙'};
  Future<void> open<T>(
    WidgetTester tester,
    Widget dialog,
    ValueChanged<T?> done,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => done(
                await showDialog<T>(context: context, builder: (_) => dialog),
              ),
              child: const Text('打开'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
  }

  testWidgets('普通多选取消不改来源，确认只返回一次副本', (tester) async {
    final initial = {2};
    final results = <Set<int>?>[];
    await open(
      tester,
      MultiSelectDialog<int>(title: '选择', initValues: initial, values: values),
      results.add,
    );
    await tester.tap(find.text('甲'));
    await tester.pump();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(initial, {2});
    expect(results, [null]);
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('丙'));
    await tester.pump();
    final confirm = tester
        .widget<TextButton>(find.widgetWithText(TextButton, '确定'))
        .onPressed!;
    confirm();
    confirm();
    await tester.pumpAndSettle();
    expect(results, [
      null,
      {2, 3},
    ]);
    expect(initial, {2});
    expect(find.text('打开'), findsOneWidget);
  });

  testWidgets('排序选择自动去重，移除后连续编号，重新选择排在末尾', (tester) async {
    List<int>? result;
    await open<List<int>>(
      tester,
      const OrderedMultiSelectDialog<int>(
        title: Text('排序'),
        initValues: [1, 1, 3],
        values: values,
        minSelections: 2,
      ),
      (value) => result = value,
    );
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.text('甲'));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsNothing);
    expect(
      tester.widget<TextButton>(find.byType(TextButton).last).onPressed,
      isNull,
    );
    await tester.tap(find.text('乙'));
    await tester.pump();
    await tester.tap(find.text('甲'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(result, [3, 2, 1]);
  });
}
