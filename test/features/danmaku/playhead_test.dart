import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/danmaku/application/playhead.dart';

void main() {
  late DanmakuPlayhead<int> head;
  setUp(() {
    head = DanmakuPlayhead((item) => item);
    for (var i = 0; i < 31; i++) {
      head.add(i * 100 + 11);
    }
    head.add(244);
  });
  Iterable<int> move(
    int ms, {
    double rate = 1,
    bool replace = false,
    int back = 200,
  }) {
    final range = head.advance(
      ms,
      replace: replace,
      lookBackMs: back,
      rate: rate,
    );
    return range == null ? const [] : head.read(range);
  }

  test('irregular positions deliver each crossed timestamp exactly once, never early', () {
    expect(move(-15), isEmpty);
    expect(move(67), [11]);
    expect(move(207), [111]);
    expect(move(245), [211, 244]);
    expect(move(245), isEmpty);
    expect(move(515), [311, 411, 511]);
    expect(head.at(2), [211, 244]);
  });

  test('loop, seek inside the same bucket and visibility restore only live history', () {
    expect(move(211), [11, 111, 211]);
    expect(move(14), [11]);
    expect(move(333, replace: true), [211, 244, 311]);
    expect(move(366, replace: true), [211, 244, 311]);
    expect(move(366, replace: true), [211, 244, 311]);
    head.reset();
    expect(move(741), [611, 711]);
    expect(move(2955), [2811, 2911]);
  });

  test(
    'higher playback rate gets bounded catch-up and never floods on resume',
    () {
      expect(move(155), [11, 111]);
      expect(move(824, rate: 2), [211, 244, 311, 411, 511, 611, 711, 811]);
      expect(move(2713, rate: 8), [2611, 2711]);
      head.clear();
      expect(move(2713), isEmpty);
    },
  );

  test('neighbouring segments join without changing stored lists', () {
    head
      ..add(360025)
      ..add(359900);
    expect(move(359802), isEmpty);
    expect(move(360124), [359900, 360025]);
    expect(move(359900), [359900]);
    expect(move(360025), [360025]);
    expect(move(360025, replace: true), [359900, 360025]);
    expect(head.at(3599), [359900]);
  });

  test('late arrivals, long motion cues and ties stay in order and expire precisely', () {
    head
      ..add(13, endMs: 4100)
      ..add(12, endMs: 4010)
      ..add(4003)
      ..add(4001)
      ..add(4003);
    expect(move(4001), [12, 13, 4001]);
    expect(move(4003), [4003, 4003]);
    expect(move(4010, replace: true), [13, 4001, 4003, 4003]);
    expect(move(4100, replace: true), [4001, 4003, 4003]);
    expect(move(240, back: 900), [11, 12, 13, 111, 211]);
    head.clear();
    expect(move(4000), isEmpty);
  });
}
