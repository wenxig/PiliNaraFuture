import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/reorder_wrap.dart';

Widget _wrap({
  required void Function(String, String) move,
  VoidCallback? onStart,
  bool reduced = false,
  bool enabled = true,
  bool rtl = false,
  FocusNode? focus,
}) => MaterialApp(
  home: Scaffold(
    body: MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: SizedBox(
          width: 168,
          child: ReorderWrap<String>(
            items: const ['one', 'two', 'three', 'four'],
            itemKey: (text) => text,
            enabled: enabled,
            move: move,
            onStart: onStart,
            buildItem: (text) => Focus(
              focusNode: text == 'two' ? focus : null,
              autofocus: text == 'two',
              child: SizedBox(
                width: 74,
                height: 40,
                child: Center(child: Text(text)),
              ),
            ),
            buildFeedback: (text) => Text('moving $text'),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
      'long press moves across rows and cancel leaves order intact reduced=$reduced',
      (tester) async {
        var starts = 0;
        final moves = <(String, String)>[];
        await tester.pumpWidget(
          _wrap(
            onStart: () => starts++,
            reduced: reduced,
            move: (a, b) => moves.add((a, b)),
          ),
        );
        final origin = tester.getCenter(find.text('one'));
        final target = tester.getCenter(find.text('four'));
        expect(target.dy, greaterThan(origin.dy));
        for (final accept in [false, true]) {
          final pointer = await tester.startGesture(origin);
          await tester.pump(
            kLongPressTimeout + const Duration(milliseconds: 20),
          );
          await tester.pump();
          expect(find.text('moving one'), findsOneWidget);
          await pointer.moveTo(target);
          await tester.pump();
          final shift = tester.widget<AnimatedSlide>(
            find.ancestor(
              of: find.text('four'),
              matching: find.byType(AnimatedSlide),
            ),
          );
          expect(shift.offset == Offset.zero, reduced);
          expect(moves, isEmpty);
          if (accept) {
            await pointer.up();
          } else {
            await pointer.cancel();
          }
          await tester.pumpAndSettle();
          expect(find.text('moving one'), findsNothing);
          expect(moves.length, accept ? 1 : 0);
        }
        expect(starts, 2);
        expect(moves.single, ('one', 'four'));
      },
    );
  }
  testWidgets('entering edit mode from a long press keeps the drag attached', (
    tester,
  ) async {
    var editing = false;
    final items = ['a', 'b', 'c'];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, redraw) => ReorderWrap<String>(
              items: items,
              itemKey: (text) => text,
              onStart: () => redraw(() => editing = true),
              move: (item, target) => redraw(() {
                final at = items.indexOf(target);
                items
                  ..remove(item)
                  ..insert(at, item);
              }),
              buildItem: (text) => SizedBox(
                width: 72,
                height: 44,
                child: Text(editing ? 'edit $text' : text),
              ),
              buildFeedback: (text) => Text('moving $text'),
            ),
          ),
        ),
      ),
    );
    final drag = await tester.startGesture(tester.getCenter(find.text('a')));
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 20));
    await tester.pump();
    expect(editing, true);
    await drag.moveTo(tester.getCenter(find.text('edit c')));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();
    expect(items, ['b', 'c', 'a']);
    expect(tester.takeException(), isNull);
  });
  for (final rtl in [false, true]) {
    testWidgets(
      'keyboard order follows text direction and disables while saving rtl=$rtl',
      (tester) async {
        final focus = FocusNode();
        addTearDown(focus.dispose);
        final moves = <(String, String)>[];
        for (final enabled in [true, false]) {
          await tester.pumpWidget(
            _wrap(
              rtl: rtl,
              focus: focus,
              enabled: enabled,
              move: (a, b) => moves.add((a, b)),
            ),
          );
          await tester.pump();
          expect(focus.hasFocus, true);
          await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
          await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
          await tester.pump();
          expect(moves, [('two', rtl ? 'one' : 'three')]);
        }
      },
    );
  }
}
