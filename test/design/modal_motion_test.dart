import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/design/route_result.dart';

const _trigger = ValueKey('trigger');
const _surface = ValueKey('surface');

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
      'a dialog scales from its button, with one result on early dismissal, reduced=$reduced',
      (tester) async {
        final results = <int?>[];
        final disable = ValueNotifier(reduced);
        addTearDown(disable.dispose);
        await tester.pumpWidget(
          _app(disable, (context) async {
            results.add(
              await showAppDialog<int>(
                context: context,
                barrierDismissible: false,
                builder: (context) => AlertDialog(
                  key: _surface,
                  title: const Text('Choose'),
                  actions: [
                    TextButton(
                      onPressed: () => finishRoute(context, 17),
                      child: const Text('Done'),
                    ),
                  ],
                ),
              ),
            );
          }),
        );
        await tester.tap(find.byKey(_trigger));
        await tester.pump();
        final surface = find.byKey(_surface);
        final route = ModalRoute.of(tester.element(surface))!;
        if (reduced) {
          expect(route.transitionDuration, Duration.zero);
          expect(route.animation!.isCompleted, isTrue);
        } else {
          await tester.pump(const Duration(milliseconds: 35));
          final scale = tester.widget<ScaleTransition>(
            find
                .ancestor(of: surface, matching: find.byType(ScaleTransition))
                .first,
          );
          expect(scale.scale.value, inExclusiveRange(.96, 1));
          final origin = scale.alignment;
          expect(origin.x, lessThan(-.5));
          expect(origin.y, lessThan(-.5));
        }
        await tester.tapAt(const Offset(20, 560));
        await tester.pump();
        expect(route.isCurrent, isTrue);
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        expect(results, [17]);
        expect(surface, findsNothing);
      },
    );

    testWidgets(
      'a bottom panel keeps drag dismissal and safe area, reduced=$reduced',
      (tester) async {
        final results = <int?>[];
        final disable = ValueNotifier(reduced);
        addTearDown(disable.dispose);
        await tester.pumpWidget(
          _app(disable, (context) async {
            results.add(
              await showAppSheet<int>(
                context: context,
                useSafeArea: true,
                isScrollControlled: true,
                constraints: const BoxConstraints(maxWidth: 480),
                builder: (_) => const SizedBox(
                  key: _surface,
                  width: double.infinity,
                  height: 220,
                  child: ColoredBox(color: Colors.white),
                ),
              ),
            );
          }),
        );
        await tester.tap(find.byKey(_trigger));
        await tester.pump();
        final surface = find.byKey(_surface);
        final route = ModalRoute.of(tester.element(surface))!;
        expect(
          route.transitionDuration,
          reduced ? Duration.zero : AppMotion.layout,
        );
        expect(
          route.reverseTransitionDuration,
          reduced ? Duration.zero : AppMotion.standard,
        );
        await tester.pumpAndSettle();
        expect(tester.getSize(surface).width, 480);
        await tester.fling(surface, const Offset(0, 200), 1200);
        await tester.pumpAndSettle();
        expect(results, [null]);
        expect(surface, findsNothing);
      },
    );
  }

  testWidgets('switching reduced motion does not lose an open dialog edit', (
    tester,
  ) async {
    final disable = ValueNotifier(false);
    addTearDown(disable.dispose);
    await tester.pumpWidget(
      _app(disable, (context) {
        showAppDialog<void>(
          context: context,
          builder: (_) =>
              const AlertDialog(key: _surface, content: TextField()),
        );
      }),
    );
    await tester.tap(find.byKey(_trigger));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.enterText(find.byType(TextField), 'draft');
    disable.value = true;
    await tester.pump();
    expect(find.text('draft'), findsOneWidget);
    final transition = tester.widget<ScaleTransition>(
      find
          .ancestor(
            of: find.byKey(_surface),
            matching: find.byType(ScaleTransition),
          )
          .first,
    );
    expect(transition.scale.value, 1);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(_surface), findsNothing);
  });
}

Widget _app(ValueNotifier<bool> reduced, ValueChanged<BuildContext> open) =>
    MaterialApp(
      builder: (context, child) => ValueListenableBuilder<bool>(
        valueListenable: reduced,
        builder: (context, disable, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: disable),
          child: child!,
        ),
        child: child,
      ),
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: Builder(
            builder: (context) => TextButton(
              key: _trigger,
              onPressed: () => open(context),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
