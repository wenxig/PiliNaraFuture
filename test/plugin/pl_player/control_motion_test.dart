import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/plugin/pl_player/widgets/app_bar_ani.dart';

void main() {
  testWidgets('上下栏与侧边同步，隐藏不挡触摸，反向保留速度，减少动态效果时立即到位', (tester) async {
    final animation = AnimationController(vsync: tester);
    addTearDown(animation.dispose);
    var taps = 0;
    Widget button(String label) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => taps++,
      child: SizedBox(width: 80, height: 48, key: ValueKey(label)),
    );
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            children: [
              for (final top in [true, false])
                AppBarAni(
                  controller: animation,
                  isTop: top,
                  isFullScreen: true,
                  removeSafeArea: true,
                  child: button(top ? 'top' : 'bottom'),
                ),
              PlayerControlTransition(
                controller: animation,
                offset: const Offset(6, 0),
                child: button('side'),
              ),
            ],
          ),
        ),
      ),
    );
    Offset center(String label) =>
        tester.getCenter(find.byKey(ValueKey(label)));
    final top = center('top');
    final bottom = center('bottom');
    final side = center('side');
    await tester.tapAt(top);
    expect(taps, 0);
    void show(bool value, {bool reduced = false}) =>
        PlayerControlTransition.setVisible(animation, value, reduced: reduced);
    show(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 48));
    expect(animation.value, inExclusiveRange(.5, .7));
    expect(center('top').dy, greaterThan(top.dy));
    expect(center('bottom').dy, lessThan(bottom.dy));
    expect(center('side').dx, lessThan(side.dx));
    await tester.tapAt(center('side'));
    expect(taps, 1);
    final value = animation.value;
    final velocity = animation.velocity;
    show(false);
    expect(animation.value, closeTo(value, .001));
    expect(animation.velocity, closeTo(velocity, .001));
    await tester.pump();
    await tester.tapAt(center('top'));
    expect(taps, 1);
    await tester.pump(const Duration(milliseconds: 64));
    show(true);
    await tester.pumpAndSettle();
    expect(animation.value, 1);
    expect(center('top'), top + const Offset(0, 10));
    show(false, reduced: true);
    expect(animation.value, 0);
    expect(animation.isAnimating, isFalse);
    show(true, reduced: true);
    expect(animation.value, 1);
    expect(animation.isAnimating, isFalse);
  });
}
