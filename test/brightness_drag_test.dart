import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/brightness.dart';

void main() {
  test('相同滑动距离在暗处比原来更细，在亮处比原来更快', () {
    const oldStep = 0.05 / 3;
    expect(dragBrightness(0.02, 0.05) - 0.02, inExclusiveRange(0, oldStep));
    expect(dragBrightness(0.8, 0.05) - 0.8, greaterThan(oldStep));
    expect(dragBrightness(0.8, -0.05), lessThan(0.8 - oldStep));
  });

  test('分段滑动与一次滑动一致，反向滑动可恢复', () {
    final value = dragBrightness(0.2, 0.1);
    expect(
      dragBrightness(value, 0.1),
      closeTo(dragBrightness(0.2, 0.2), 1e-12),
    );
    expect(dragBrightness(value, -0.1), closeTo(0.2, 1e-12));
  });

  test('可以从零调亮并限制在有效范围内', () {
    expect(dragBrightness(0, 0.01), greaterThan(0));
    expect(dragBrightness(0, 1), 1);
    expect(dragBrightness(1, -1), 0);
    expect(dragBrightness(0.5, 2), 1);
    expect(dragBrightness(0.5, -2), 0);
  });
}
