import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/player/application/clock.dart';

void main() {
  testWidgets('分钟边界更新，重复显示不会重建时钟，离屏后停止', (tester) async {
    var time = DateTime(2026, 12, 31, 23, 59, 48, 266, 901);
    final values = <DateTime>[];
    final clock = PlayerClock(values.add, now: () => time)
      ..start()
      ..start();
    expect(values, [time]);
    await tester.pump(const Duration(milliseconds: 11733));
    expect(values, hasLength(1));
    time = DateTime(2027);
    await tester.pump(const Duration(milliseconds: 1));
    expect(values.last, time);
    expect(values, hasLength(2));
    time = time.add(const Duration(minutes: 1));
    await tester.pump(const Duration(minutes: 1));
    expect(values.last, time);
    expect(values, hasLength(3));
    clock.stop();
    await tester.pump(const Duration(minutes: 10));
    expect(values, hasLength(3));
    time = time.add(const Duration(minutes: 10));
    clock
      ..start()
      ..stop();
    expect(values.last, time);
  });
}
