import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/common/widgets/gesture/immediate_tap_gesture_recognizer.dart';
import 'package:pilinarafuture/common/widgets/gesture/player_gesture_recognizer.dart';

void main() {
  testWidgets('抬手立即反馈，双击可撤回，长按和拖动不触发', (tester) async {
    var visible = false;
    late bool beforeTap;
    final events = <String>[];
    final tap = ImmediateTapGestureRecognizer(onTapUp: (_) => events.add('tap'))
      ..onPendingTapUp = (_) {
        beforeTap = visible;
        visible = !visible;
        events.add(visible ? 'show' : 'hide');
        return true;
      };
    final doubleTap = DoubleTapGestureRecognizer()
      ..onDoubleTapDown = (_) {
        if (tap.handledEarly) {
          visible = beforeTap;
          events.add('undo');
        }
      }
      ..onDoubleTap = () => events.add('double');
    final hold = LongPressGestureRecognizer()
      ..onLongPress = () => events.add('hold');
    final scale = PlayerScaleGestureRecognizer()..onStart = (_) {};
    final gestures = [tap, doubleTap, hold, scale];
    addTearDown(() {
      for (final gesture in gestures) {
        gesture.dispose();
      }
    });
    await tester.pumpWidget(
      Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (event) {
          for (final gesture in gestures) {
            gesture.addPointer(event);
          }
        },
      ),
    );
    const point = Offset(100, 100);
    final first = await tester.startGesture(point);
    await first.moveBy(const Offset(5, 0));
    await first.up();
    expect(events, ['show']);
    await tester.pump(kDoubleTapTimeout);
    expect(events, ['show']);
    for (final initial in [true, false]) {
      events.clear();
      final action = initial ? 'hide' : 'show';
      await tester.tapAt(point);
      expect(visible, !initial);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tapAt(point);
      expect(visible, initial);
      await tester.pump(kDoubleTapTimeout);
      expect(events, [action, 'undo', 'double']);
      events.clear();
      await tester.tapAt(point);
      expect(visible, !initial);
      await tester.pump(kDoubleTapTimeout);
      expect(events, [action]);
    }
    events.clear();
    await tester.longPressAt(point);
    await tester.dragFrom(point, const Offset(80, 0));
    await tester.pump(kDoubleTapTimeout);
    expect(events, ['hold']);
  });
}
