import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/app/routing.dart' show configureNavigation;
import 'package:pilinarafuture/common/app_motion.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/domain/page_motion.dart';
import 'package:pilinarafuture/router/navigation.dart';

void main() {
  for (final (transition, reduced, sidePanel) in [
    (PageMotion.native, false, false),
    (PageMotion.native, false, true),
    (PageMotion.native, true, false),
    (PageMotion.fade, false, false),
  ]) {
    testWidgets(
      'page accents follow $transition, reduced=$reduced side=$sidePanel',
      (t) async {
        final router = AppNavigation(
          builder: (input) => Scaffold(
            body: MediaQuery(
              data: MediaQueryData(
                disableAnimations: reduced,
                size: const Size(400, 800),
              ),
              child: SizedBox(
                key: ValueKey(input.id),
                width: 100,
                height: 100,
                child: RouteAccent(
                  sidePanel: sidePanel,
                  child: ColoredBox(
                    key: ValueKey(input.id.name),
                    color: Colors.blue,
                  ),
                ),
              ),
            ),
          ),
        );
        configureNavigation(router);
        await t.pumpWidget(
          GetMaterialApp.router(
            defaultTransition: Transition.native,
            theme: ThemeData(
              pageTransitionsTheme: pageTransitions(
                style: transition,
                predictiveBack: false,
                swipeBack: true,
              ),
            ),
            routerDelegate: router,
            routeInformationParser: const AddressParser(),
          ),
        );
        await t.pumpAndSettle();
        for (final id in [
          RouteId.search,
          RouteId.searchResult,
          RouteId.member,
          RouteId.liveRoom,
        ]) {
          if (id == RouteId.member) {
            router.space(42);
          } else {
            router.open(
              id,
              parameters: id == RouteId.searchResult
                  ? {'keyword': 'test'}
                  : null,
              arguments: id == RouteId.liveRoom ? 42 : null,
            );
          }
          await t.pump();
          await t.pump();
          final item = find.byKey(ValueKey(id.name));
          expect(item, findsOneWidget, reason: id.name);
          final route = ModalRoute.of(t.element(item))!;
          Rect rect() {
            final box = t.renderObject<RenderBox>(item);
            final outer = t.renderObject<RenderBox>(find.byKey(ValueKey(id)));
            return Rect.fromPoints(
              box.localToGlobal(Offset.zero, ancestor: outer),
              box.localToGlobal(const Offset(100, 100), ancestor: outer),
            );
          }

          await t.pump(route.transitionDuration ~/ 2);
          final mid = rect();
          if (id == RouteId.search) {
            final clip = t
                .widget<ClipRect>(
                  find
                      .ancestor(
                        of: item,
                        matching: find.byType(ClipRect),
                      )
                      .first,
                )
                .clipper!;
            final expected = reduced || transition != PageMotion.native
                ? 1.0
                : AppMotion.move.transform(.5);
            expect(
              clip.getClip(const Size(100, 100)).height,
              closeTo(100 * expected, .1),
            );
          }
          if (reduced || transition != PageMotion.native) {
            expect(mid, const Rect.fromLTWH(0, 0, 100, 100));
          } else {
            expect(route.allowSnapshotting, isFalse);
            final remaining = 1 - AppMotion.move.transform(.5);
            switch (id) {
              case RouteId.search:
                expect(mid.top, closeTo(-16 * remaining, .1));
              case RouteId.searchResult:
                expect(mid.left, closeTo(24 * remaining, .1));
              case RouteId.member:
                expect(mid.width, closeTo(100 - 12 * remaining, .1));
              case RouteId.liveRoom:
                expect(mid.left, closeTo(sidePanel ? 28 * remaining : 0, .1));
                expect(mid.top, closeTo(sidePanel ? 0 : 24 * remaining, .1));
              default:
                fail('unhandled page');
            }
          }
          Get.back();
          await t.pump();
          expect(rect(), mid);
          await t.pumpAndSettle();
          expect(item, findsNothing);
        }
      },
    );
  }
}
