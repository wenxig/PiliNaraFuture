import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/models/model_hot_video_item.dart';
import 'package:pilinarafuture/plugin/pl_player/widgets/related_picker.dart';

void main() {
  final items = List.generate(
    12,
    (i) => HotVideoItemModel.fromJson({
      'title': '视频 $i',
      'duration': 60,
      'owner': <String, dynamic>{},
      'stat': {'view': 100, 'danmaku': 20},
    }),
  );
  final arrow = find.byIcon(Icons.chevron_left);
  final close = find.byIcon(Icons.keyboard_double_arrow_right);
  late bool visible;
  HotVideoItemModel? selected;
  late StateSetter update;

  Future<void> mount(WidgetTester tester) async {
    visible = true;
    selected = null;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return RelatedPicker(
                items: items,
                controlsVisible: visible,
                onOpen: () => update(() => visible = false),
                onSelect: (item) => selected = item,
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a cancelled pull restores the preview without opening', (
    tester,
  ) async {
    await mount(tester);
    final start = tester.getCenter(arrow);
    final drag = await tester.startGesture(start);
    await drag.moveBy(const Offset(-100, 0));
    await drag.moveBy(const Offset(-40, 0));
    await tester.pump();
    expect(tester.getCenter(arrow).dx, lessThan(start.dx));
    await drag.cancel();
    await tester.pumpAndSettle();
    expect(visible, isTrue);
    expect(tester.getCenter(arrow), start);
    expect(close, findsNothing);
  });

  testWidgets('reduced motion opens and closes without a slide', (
    tester,
  ) async {
    final dispatcher = tester.binding.platformDispatcher;
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    await mount(tester);
    await tester.tap(arrow);
    await tester.pump();
    expect(tester.getTopLeft(find.text('视频 0')).dx, lessThan(50));
    await tester.tap(close);
    await tester.pump();
    expect(close, findsNothing);
  });

  testWidgets(
    'brief overscroll rebounds, continuing right past the start closes',
    (tester) async {
      await mount(tester);
      await tester.tap(arrow);
      await tester.pumpAndSettle();
      final list = find.byType(ListView);
      await tester.drag(list, const Offset(45, 0));
      await tester.pumpAndSettle();
      expect(close, findsOneWidget);
      await tester.drag(list, const Offset(-240, 0));
      await tester.pumpAndSettle();
      await tester.drag(list, const Offset(140, 0));
      await tester.pumpAndSettle();
      expect(close, findsOneWidget);
      await tester.drag(list, const Offset(350, 0));
      await tester.pumpAndSettle();
      expect(list, findsNothing);
      expect(selected, isNull);
    },
  );

  testWidgets(
    'preview follows control visibility and strip slides from the right',
    (tester) async {
      await mount(tester);
      update(() => visible = false);
      await tester.pump();
      expect(arrow, findsNothing);
      update(() => visible = true);
      await tester.pump();
      await tester.tap(arrow);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final first = find.text('视频 0');
      final entering = tester.getTopLeft(first).dx;
      await tester.pumpAndSettle();
      expect(entering, greaterThan(tester.getTopLeft(first).dx));
      // The spring covers more than half the width within 80 ms.
      expect(
        entering,
        lessThan(tester.getSize(find.byType(RelatedPicker)).width / 2),
      );
      await tester.tap(close);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.getTopLeft(first).dx, greaterThan(16));
      await tester.pumpAndSettle();
      expect(first, findsNothing);
    },
  );

  testWidgets(
    'short drag springs back, full pull opens and scroll selects the tapped video',
    (tester) async {
      await mount(tester);
      final start = tester.getCenter(arrow);
      final drag = await tester.startGesture(start);
      await drag.moveBy(const Offset(-22, 0));
      await drag.moveBy(const Offset(-6, 0));
      await tester.pump();
      expect(tester.getCenter(arrow).dx, lessThan(start.dx));
      await drag.up();
      await tester.pumpAndSettle();
      expect(tester.getCenter(arrow), start);
      await tester.drag(arrow, const Offset(-160, 0));
      await tester.pumpAndSettle();
      expect(visible, isFalse);
      expect(close, findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(find.text('视频 0').hitTestable(), findsNothing);
      await tester.tap(find.text('视频 3'));
      await tester.pumpAndSettle();
      expect(selected, same(items[3]));
      expect(close, findsNothing);
      expect(arrow, findsNothing);
    },
  );

  testWidgets('reopening a closing strip keeps its position', (tester) async {
    await mount(tester);
    await tester.tap(arrow);
    await tester.pumpAndSettle();
    await tester.tap(close);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final first = find.text('视频 0');
    final before = tester.getTopLeft(first);
    await tester.tap(arrow);
    await tester.pump();
    expect((tester.getTopLeft(first) - before).distance, lessThan(.01));
    await tester.pumpAndSettle();
    expect(close, findsOneWidget);
    expect(selected, isNull);
  });

  testWidgets('tap opens, arrow and outside tap dismiss without selecting', (
    tester,
  ) async {
    await mount(tester);
    for (final outside in [false, true]) {
      update(() => visible = true);
      await tester.pump();
      await tester.tap(arrow);
      await tester.pumpAndSettle();
      expect(find.text('视频 0'), findsOneWidget);
      if (outside) {
        await tester.tapAt(const Offset(120, 110));
      } else {
        await tester.tap(close);
      }
      await tester.pumpAndSettle();
      expect(find.byType(ListView), findsNothing);
      expect(arrow, findsNothing);
      expect(selected, isNull);
    }
  });
}
