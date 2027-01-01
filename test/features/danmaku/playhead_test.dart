import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/danmaku/application/playhead.dart';

void main() {
  late DanmakuPlayhead<int> head;
  setUp(() {
    head = DanmakuPlayhead();
    for (var i = 0; i < 31; i++) {
      head.add(i * 100 + 11, i);
    }
    head.add(244, 42);
  });
  List<int>? move(int ms, {double rate = 1, int revision = 0}) {
    final range = head.advance(ms, revision: revision, rate: rate);
    return range == null ? null : head.read(range);
  }

  test(
    'irregular positions deliver all crossed buckets, once, in time order',
    () {
      expect(move(-15), [0]);
      expect(move(67), isNull);
      expect(move(207), [1, 2, 42]);
      expect(move(245), isNull);
      expect(move(515), [3, 4, 5]);
      expect(head.at(2), [2, 42]);
    },
  );
  test(
    'loop, seek within an interval and visibility resets do not catch up',
    () {
      expect(move(211), [2, 42]);
      expect(move(14), [0]);
      expect(move(333, revision: 1), [3]);
      expect(move(366, revision: 2), [3]);
      head.reset();
      expect(move(741, revision: 2), [7]);
      expect(move(2955, revision: 2), [29]);
    },
  );
  test(
    'higher playback rate gets bounded catch-up and never floods on resume',
    () {
      expect(move(155), [1]);
      expect(move(824, rate: 2), [2, 42, 3, 4, 5, 6, 7, 8]);
      expect(move(2713, rate: 8), [27]);
      head.clear();
      expect(move(2713), isNull);
    },
  );
  test('back to back segments join without changing stored lists', () {
    head
      ..add(359900, 99)
      ..add(360025, 100);
    expect(move(359802), isNull);
    expect(move(360124), [99, 100]);
    expect(move(359900), [99]);
    expect(move(360025), [100]);
  });
}
