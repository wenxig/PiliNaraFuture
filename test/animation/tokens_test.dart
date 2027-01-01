import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';

void main() {
  test('interaction durations and curves', () {
    expect(
      [
        AppMotion.instant,
        AppMotion.press,
        AppMotion.title,
        AppMotion.feedback,
        AppMotion.standard,
        AppMotion.layout,
      ].map((d) => d.inMilliseconds),
      [100, 140, 150, 160, 200, 240],
    );
    for (final c in [AppMotion.out, AppMotion.move, AppMotion.drawer]) {
      expect(c.transform(0), 0);
      expect(c.transform(1), 1);
      expect(c.transform(.5), inExclusiveRange(.4, 1));
    }
    expect(AppMotion.out.transform(.5), greaterThan(.9));
  });
}
