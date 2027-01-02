import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/playback/listeners.dart';

void main() {
  test('listeners can detach themselves and replace another subscription in a tick', () {
    final listeners = ValueListeners<int>();
    final seen = <int>[];
    void last(int value) => seen.add(value * 10);
    void first(int value) {
      seen.add(value);
      listeners
        ..remove(first)
        ..remove(last)
        ..add(last);
    }

    listeners
      ..add(first)
      ..add(first)
      ..add(last)
      ..emit(2)
      ..emit(3);
    expect(seen, [2, 30]);
  });
  test(
    'clearing a nested dispatch also skips the remaining outer callbacks',
    () {
      final listeners = ValueListeners<int>();
      final values = <int>[];
      void run(int value) {
        values.add(value);
        if (value == 1) {
          listeners.emit(2);
        } else {
          listeners
            ..clear()
            ..add(values.add);
        }
      }

      listeners
        ..add(run)
        ..add((_) => fail('released'))
        ..emit(1)
        ..emit(3);
      expect(values, [1, 2, 3]);
    },
  );
  testWidgets(
    'a failing listener is reported without suppressing later listeners',
    (tester) async {
      final listeners = ValueListeners<int>();
      final values = <int>[];
      listeners
        ..add((_) => throw StateError('failed observer'))
        ..add(values.add)
        ..emit(11);
      expect(tester.takeException(), isA<StateError>());
      expect(values, [11]);
    },
  );
}
