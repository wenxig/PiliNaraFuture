import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/state/signals.dart';

void main() {
  test('observers can detach inside delivery and do not replay', () {
    final active = signal(true);
    final calls = <bool>[];
    late final EffectCleanup stop;
    stop = active.listenChanges((value) {
      calls.add(value);
      stop();
    });
    expect(calls, isEmpty);
    active
      ..value = true
      ..invert()
      ..invert();
    stop();
    expect(calls, [false]);
  });

  test('in-place updates and new collection snapshots each notify once', () {
    final queue = ListSignal<int>([]);
    final sizes = <int>[];
    final stop = queue.listenChanges((v) => sizes.add(v.length));
    queue.peek().add(1);
    expect(sizes, isEmpty);
    queue.notifyMutation();
    queue.value = [...queue.peek(), 2, 3]..removeAt(0);
    queue.removeAt(0);
    expect(sizes, [1, 2, 1]);
    stop();
    queue.clear();
    expect(sizes, [1, 2, 1]);
  });
}
