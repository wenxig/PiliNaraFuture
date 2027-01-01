import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/page_motion.dart';

void main() {
  test('old integer preferences keep their exact meaning', () {
    const names = [
      'fade',
      'fadeIn',
      'rightToLeft',
      'leftToRight',
      'upToDown',
      'downToUp',
      'rightToLeftWithFade',
      'leftToRightWithFade',
      'zoom',
      'topLevel',
      'noTransition',
      'cupertino',
      'cupertinoDialog',
      'size',
      'circularReveal',
      'native',
      'sharedAxis',
    ];
    for (final (index, name) in names.indexed) {
      expect(PageMotion.fromIndex(index).name, name);
    }
    for (final index in [null, -1, 999]) {
      expect(PageMotion.fromIndex(index), PageMotion.native);
    }
  });

  for (final style in PageMotion.values) {
    testWidgets('push, interrupt, return and reduce ${style.name}', (
      tester,
    ) async {
      final dispatcher = tester.binding.platformDispatcher;
      addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            pageTransitionsTheme: pageTransitions(
              style: style,
              predictiveBack: true,
              swipeBack: true,
            ),
          ),
          home: const Scaffold(body: Text('source')),
        ),
      );
      final origin = tester.element(find.text('source'));
      expect(pageMotionOf(origin), style);
      final result = openPage<int>(
        origin,
        (_) => const Scaffold(body: Text('target')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      final target = tester.element(find.text('target'));
      final route = ModalRoute.of(target)!;
      expect(route.animation!.isCompleted, style == PageMotion.noTransition);
      expect(finishRoute(target, 17), isTrue);
      await tester.pumpAndSettle();
      expect(await result, 17);
      expect(find.text('source'), findsOneWidget);
      dispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pump();
      openPage<void>(origin, (_) => const Scaffold(body: Text('target')));
      await tester.pump();
      final reduced = tester.element(find.text('target'));
      expect(ModalRoute.of(reduced)!.animation!.isCompleted, isTrue);
      expect(pageMotionEnabled(reduced), isFalse);
      dismissRoute(reduced);
      await tester.pump();
      expect(find.text('target', skipOffstage: false), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('circular reveal covers a large desktop window', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          pageTransitionsTheme: pageTransitions(
            style: .circularReveal,
            predictiveBack: false,
            swipeBack: false,
          ),
        ),
        home: const Text('home'),
      ),
    );
    openPage<void>(
      tester.element(find.text('home')),
      (_) => const Text('revealed'),
    );
    await tester.pumpAndSettle();
    final clipper = tester
        .widget<ClipPath>(
          find
              .ancestor(
                of: find.text('revealed'),
                matching: find.byType(ClipPath),
              )
              .first,
        )
        .clipper!;
    final clip = clipper.getClip(const Size(2800, 1600));
    expect(clip.contains(const Offset(2799, 1599)), isTrue);
    expect(clip.contains(const Offset(1, 1)), isTrue);
  });
}
