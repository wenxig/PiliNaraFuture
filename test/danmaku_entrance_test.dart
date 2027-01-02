import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/danmaku/presentation/entrance.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets('菜单沿箭头退场并立即放行点击，减少动态效果=$reduced', (tester) async {
      var taps = 0;
      Widget build(bool open) => Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => taps++,
                ),
              ),
              DanmakuMenuLayer(
                menu: open
                    ? Positioned(
                        key: const ValueKey(1),
                        top: 10,
                        right: 10,
                        child: DanmakuEntrance(
                          origin: Alignment.topLeft,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => fail('退场菜单拦截点击'),
                            child: const SizedBox(width: 120, height: 30),
                          ),
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      );
      await tester.pumpWidget(build(false));
      await tester.pumpWidget(build(true));
      await tester.pumpAndSettle();
      final center = tester.getCenter(find.byType(Opacity));
      await tester.pumpWidget(build(false));
      await tester.tapAt(center);
      expect(taps, 1);
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        tester.widget<Opacity>(find.byType(Opacity)).opacity,
        inExclusiveRange(0, 1),
      );
      final transform = tester.widget<Transform>(find.byType(Transform));
      expect(transform.alignment, Alignment.topLeft);
      expect(
        transform.transform.storage[0],
        reduced ? equals(1) : inExclusiveRange(.94, 1),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Opacity), findsNothing);
    });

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
