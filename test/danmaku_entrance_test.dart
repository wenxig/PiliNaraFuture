import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/pages/danmaku/entrance.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets('弹幕浮层从箭头位置淡入，同一弹幕重建不重播，减少动态效果=$reduced', (tester) async {
      const anchor = Alignment(-.6, -1.4);
      Widget build(int id) => MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Center(
          child: DanmakuEntrance(
            key: ValueKey(id),
            origin: anchor,
            child: const SizedBox(width: 120, height: 30),
          ),
        ),
      );
      double opacity() => tester.widget<Opacity>(find.byType(Opacity)).opacity;
      Transform transform() => tester.widget<Transform>(find.byType(Transform));
      await tester.pumpWidget(build(1));
      expect(opacity(), 0);
      await tester.pump(const Duration(milliseconds: 40));
      expect(opacity(), inExclusiveRange(0, 1));
      expect(transform().alignment, anchor);
      final scale = transform().transform.storage[0];
      expect(scale, reduced ? equals(1) : inExclusiveRange(.94, 1));
      await tester.pumpAndSettle();
      await tester.pumpWidget(build(1));
      expect(opacity(), 1);
      expect(transform().transform.storage[0], 1);
      await tester.pumpWidget(build(2));
      expect(opacity(), 0);
    });
  }
}
