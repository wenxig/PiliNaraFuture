import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/floating_navigation_bar.dart';
import 'package:pilinarafuture/common/widgets/main_layout.dart';
import 'package:pilinarafuture/design/motion/bars.dart';
import 'package:pilinarafuture/models/common/floating_nav_bar_style.dart';

void main() {
  const bodyKey = ValueKey('body');
  const navKey = ValueKey('nav');
  const safeArea = 24.0;
  const screenHeight = 600.0;

  Future<void> pumpLayout(
    WidgetTester tester, {
    required bool floating,
    double fraction = 0,
    bool? shown,
    VoidCallback? onBodyTap,
  }) async {
    final gap = floating ? 10.0 : 0.0;
    final Widget nav = floating
        ? FloatingNavigationBar(
            key: navKey,
            style: FloatingNavBarStyle.iconAndLabel,
            selectedIndex: 0,
            bottomPadding: 12,
            destinations: const [
              FloatingNavigationDestination(
                icon: Icon(Icons.home),
                label: '首页',
              ),
              FloatingNavigationDestination(
                icon: Icon(Icons.search),
                label: '搜索',
              ),
            ],
          )
        : NavigationBar(
            key: navKey,
            maintainBottomViewPadding: true,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home), label: '首页'),
              NavigationDestination(icon: Icon(Icons.search), label: '搜索'),
            ],
          );
    Widget layout(double hiddenFraction) => MainLayout(
      sideBar: null,
      bottomNav: nav,
      reserveForBottomNav: true,
      bottomNavGap: gap,
      bottomSafeArea: safeArea,
      bottomNavHiddenFraction: hiddenFraction,
      body: GestureDetector(
        key: bodyKey,
        behavior: HitTestBehavior.opaque,
        onTap: onBodyTap,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(800, screenHeight),
            padding: EdgeInsets.only(bottom: safeArea),
            viewPadding: EdgeInsets.only(bottom: safeArea),
          ),
          child: Material(
            child: shown == null
                ? layout(fraction)
                : BarHideTransition(
                    shown: shown,
                    builder: (_, progress, _) => layout(progress),
                  ),
          ),
        ),
      ),
    );
  }

  Rect bodyRect(WidgetTester tester) => tester.getRect(find.byKey(bodyKey));
  Rect navRect(WidgetTester tester) => tester.getRect(find.byKey(navKey));

  for (final floating in [false, true]) {
    final style = floating ? 'floating' : 'filled';
    final gap = floating ? 10.0 : 0.0;

    testWidgets('$style scroll sync reclaims clearance and reverses', (
      tester,
    ) async {
      var bodyTaps = 0;
      void tapBody() => bodyTaps++;
      await pumpLayout(tester, floating: floating, onBodyTap: tapBody);
      final shownBody = bodyRect(tester);
      final shownBar = navRect(tester);
      expect(shownBar.bottom, screenHeight);
      expect(shownBody.bottom, closeTo(shownBar.top - gap, 0.001));

      await pumpLayout(tester, floating: floating, fraction: 0.5);
      expect(
        navRect(tester).top,
        closeTo(screenHeight - shownBar.height / 2, 0.001),
      );
      expect(
        bodyRect(tester).bottom,
        closeTo(navRect(tester).top - gap / 2, 0.001),
      );

      // A stale overscroll value must not eat into the system gesture area.
      await pumpLayout(
        tester,
        floating: floating,
        fraction: 1.2,
        onBodyTap: tapBody,
      );
      expect(navRect(tester).top, screenHeight);
      expect(bodyRect(tester).bottom, screenHeight - safeArea);
      await tester.tapAt(Offset(shownBar.center.dx, shownBar.top + 5));
      expect(bodyTaps, 1);
      await tester.tapAt(const Offset(400, screenHeight - safeArea / 2));
      expect(bodyTaps, 1);

      await pumpLayout(tester, floating: floating, fraction: -0.2);
      expect(bodyRect(tester), shownBody);
      expect(navRect(tester), shownBar);
    });

    testWidgets(
      '$style instant transition keeps position and clearance in sync',
      (tester) async {
        await pumpLayout(tester, floating: floating, shown: true);
        final shownBody = bodyRect(tester);
        final shownBar = navRect(tester);
        await pumpLayout(tester, floating: floating, shown: false);
        await tester.pump(const Duration(milliseconds: 220));
        final intermediateBar = navRect(tester);
        final intermediateBody = bodyRect(tester);
        expect(intermediateBar.top, greaterThan(shownBar.top));
        expect(intermediateBar.top, lessThan(screenHeight));
        expect(intermediateBody.bottom, greaterThan(shownBody.bottom));
        expect(intermediateBody.bottom, lessThanOrEqualTo(intermediateBar.top));

        // Reverse before the animation finishes; neither child should jump.
        await pumpLayout(tester, floating: floating, shown: true);
        expect(navRect(tester), intermediateBar);
        expect(bodyRect(tester), intermediateBody);
        await tester.pumpAndSettle();
        expect(bodyRect(tester), shownBody);
        expect(navRect(tester), shownBar);

        await pumpLayout(tester, floating: floating, shown: false);
        await tester.pumpAndSettle();
        expect(navRect(tester).top, screenHeight);
        expect(bodyRect(tester).bottom, screenHeight - safeArea);
        await pumpLayout(tester, floating: floating, shown: true);
        await tester.pumpAndSettle();
        expect(bodyRect(tester), shownBody);
        expect(navRect(tester), shownBar);
      },
    );
  }

  testWidgets('sidebar and absent bottom nav keep their previous geometry', (
    tester,
  ) async {
    for (final sideBar in [null, const SizedBox(width: 80)]) {
      await tester.pumpWidget(
        MainLayout(
          sideBar: sideBar,
          bottomNav: null,
          bottomSafeArea: safeArea,
          bottomNavHiddenFraction: 1,
          body: const SizedBox(key: bodyKey),
        ),
      );
      expect(bodyRect(tester).left, sideBar == null ? 0 : 80);
      expect(bodyRect(tester).bottom, screenHeight);
    }
  });
}
