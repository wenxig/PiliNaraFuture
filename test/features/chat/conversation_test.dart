import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/chat/presentation/conversation.dart';

void main() {
  late ConversationScroll scroll;
  late bool auto;
  setUp(() {
    auto = true;
    scroll = ConversationScroll(automatic: () => auto);
    addTearDown(scroll.dispose);
  });

  Widget conversation(double height, {bool reduced = false, double top = 0}) =>
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Scaffold(
            body: Padding(
              padding: EdgeInsets.only(top: top),
              child: ConversationList(
                scroll: scroll,
                tooltip: 'latest',
                child: ListView(
                  controller: scroll,
                  physics: scroll.physics,
                  padding: EdgeInsets.zero,
                  children: [SizedBox(height: height)],
                ),
              ),
            ),
          ),
        ),
      );

  testWidgets('a burst follows only extent changes while idle', (t) async {
    await t.pumpWidget(conversation(1000));
    await t.pumpAndSettle();
    expect(scroll.offset, 400);
    var moves = 0;
    scroll.addListener(() => moves++);
    for (var i = 0; i < 100; i++) {
      await t.pumpWidget(conversation(1000 + 20 * (i ~/ 10).toDouble()));
      expect(scroll.position.isScrollingNotifier.value, isFalse);
      expect(scroll.position.extentAfter, 0);
    }
    expect(moves, 9);
  });

  testWidgets('held touch suspends updates, dragging takes ownership', (
    t,
  ) async {
    await t.pumpWidget(conversation(1100));
    await t.pumpAndSettle();
    final finger = await t.startGesture(const Offset(150, 150));
    await t.pumpWidget(conversation(1240));
    expect(scroll.offset, 500);
    await finger.up();
    await t.pumpAndSettle();
    expect(scroll.offset, 640);

    await t.drag(find.byType(ListView), const Offset(0, 200));
    await t.pumpAndSettle();
    final reading = scroll.offset;
    expect(reading, lessThan(640));
    expect(scroll.following, isFalse);
    await t.pumpWidget(conversation(1320));
    await t.pumpAndSettle();
    expect(scroll.offset, reading);
    expect(find.byTooltip('latest'), findsOneWidget);
    await t.tap(find.byTooltip('latest'));
    await t.pump();
    expect(scroll.position.isScrollingNotifier.value, isTrue);
    await t.pump(const Duration(milliseconds: 24));
    await t.pumpWidget(conversation(1400));
    expect(scroll.offset, lessThan(800));
    await t.pumpAndSettle();
    expect(scroll.offset, 800);
    expect(find.byTooltip('latest'), findsNothing);
  });

  testWidgets('manual follow honors reduced motion and disabled auto-follow', (
    t,
  ) async {
    auto = false;
    await t.pumpWidget(conversation(1000, reduced: true));
    await t.pumpAndSettle();
    expect(scroll.offset, 0);
    await t.tap(find.byTooltip('latest'));
    expect(scroll.offset, 400);
    await t.pumpWidget(conversation(1250, reduced: true));
    await t.pumpAndSettle();
    expect(scroll.offset, 400);
    expect(find.byTooltip('latest'), findsOneWidget);
    scroll.scrollBy(900);
    expect(scroll.following, isTrue);
    scroll.scrollBy(-150);
    expect(scroll.following, isFalse);
    await t.pumpAndSettle();
    expect(scroll.offset, 500);
  });

  testWidgets(
    'header origin shifts are consumed by the new viewport exactly once',
    (t) async {
      await t.pumpWidget(conversation(1200, top: 60));
      await t.pumpAndSettle();
      scroll.scrollBy(-200);
      final reading = scroll.offset;
      scroll.shiftOrigin(-60);
      await t.pumpWidget(conversation(1200));
      expect(scroll.offset, reading - 60);
      await t.pumpWidget(conversation(1300));
      expect(scroll.offset, reading - 60);
      scroll.shiftOrigin(60);
      await t.pumpWidget(conversation(1300, top: 60));
      expect(scroll.offset, reading);
      scroll.latest(reduced: false);
      await t.pump();
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'a nested reasoning panel follows independently without notifying the reader',
    (t) async {
      final inner = ConversationScroll(automatic: () => true);
      addTearDown(inner.dispose);
      Widget panel(double text) => MaterialApp(
        home: Scaffold(
          body: ConversationList(
            scroll: scroll,
            tooltip: 'latest',
            child: ListView(
              controller: scroll,
              padding: EdgeInsets.zero,
              children: [
                const SizedBox(height: 600),
                SizedBox(
                  height: 120,
                  child: ConversationList(
                    scroll: inner,
                    child: SingleChildScrollView(
                      controller: inner,
                      child: SizedBox(height: text),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await t.pumpWidget(panel(400));
      await t.pumpAndSettle();
      expect(inner.offset, 280);
      expect(scroll.offset, 120);
      inner.scrollBy(-30);
      await t.pumpWidget(panel(600));
      await t.pumpAndSettle();
      expect(inner.offset, 250);
      expect(scroll.following, isTrue);
      inner.reset();
      await t.pumpWidget(panel(640));
      await t.pumpAndSettle();
      expect(inner.offset, 520);
      expect(find.byTooltip('latest'), findsNothing);
    },
  );
  testWidgets('drags interrupt a command without a stale correction', (
    t,
  ) async {
    await t.pumpWidget(conversation(1500));
    await t.pumpAndSettle();
    scroll.scrollBy(-600);
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('latest'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 35));
    final drag = await t.startGesture(const Offset(180, 120));
    await drag.moveBy(const Offset(0, 40));
    await drag.moveBy(const Offset(0, 80));
    await t.pumpWidget(conversation(1800));
    await drag.up();
    await t.pumpAndSettle();
    expect(scroll.following, isFalse);
    expect(scroll.offset, lessThan(900));
    expect(find.byTooltip('latest'), findsOneWidget);
  });
}
