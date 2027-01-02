import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/collapsing_app_bar.dart';

void main() {
  testWidgets('collapsed title fades in and out', (t) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomScrollView(
            controller: scroll,
            slivers: const [
              CollapsingAppBar(
                title: Text('title'),
                flexibleSpace: SizedBox(height: 180),
              ),
              SliverToBoxAdapter(child: SizedBox(height: 1800)),
            ],
          ),
        ),
      ),
    );
    AnimatedOpacity title() => t.widget<AnimatedOpacity>(
      find
          .ancestor(
            of: find.text('title'),
            matching: find.byType(AnimatedOpacity),
          )
          .first,
    );
    expect(title().opacity, 0);
    scroll.jumpTo(500);
    await t.pump();
    expect(title().opacity, 1);
    expect(title().duration, const Duration(milliseconds: 150));
    await t.pump(const Duration(milliseconds: 150));
    scroll.jumpTo(0);
    await t.pump();
    expect(title().opacity, 0);
  });
  for (final reduced in [false, true]) {
    testWidgets(
      'a live header tracks size, gestures and pinning, reduced=$reduced',
      (tester) async {
        final scroll = ScrollController();
        final height = ValueNotifier(220.0);
        addTearDown(scroll.dispose);
        addTearDown(height.dispose);
        var taps = 0, actions = 0, layouts = 0;
        final distances = <double>[];
        const surface = ValueKey('space');
        const body = ValueKey('body');
        const action = ValueKey('action');
        const minHeight = kToolbarHeight + 1.0;
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: Scaffold(
                body: CustomScrollView(
                  controller: scroll,
                  slivers: [
                    CollapsingAppBar(
                      title: const Text('collapsible'),
                      actions: [
                        IconButton(
                          key: action,
                          icon: const Icon(Icons.more_vert),
                          onPressed: () => actions++,
                        ),
                      ],
                      onCollapseDistance: distances.add,
                      flexibleSpace: ValueListenableBuilder<double>(
                        valueListenable: height,
                        builder: (_, value, child) => LayoutBuilder(
                          builder: (context, constraints) {
                            layouts++;
                            return SizedBox(
                              height: value,
                              key: surface,
                              child: child,
                            );
                          },
                        ),
                        child: GestureDetector(
                          onTap: () => taps++,
                          behavior: HitTestBehavior.opaque,
                          child: const Center(child: Text('profile')),
                        ),
                      ),
                    ),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: 1800, key: body),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        final page = find.byKey(surface);
        final content = find.byKey(body);
        final button = find.byKey(action);
        final y = tester.getCenter(button).dy;
        expect(tester.getTopLeft(content).dy, 220);
        expect(distances, [220 - minHeight]);
        expect(find.semantics.byLabel('profile'), findsOne);
        expect(find.semantics.byLabel('collapsible'), findsNothing);
        await tester.tapAt(const Offset(200, 24));
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect((taps, actions), (1, 1));
        height.value = 300;
        await tester.pump();
        expect(tester.getTopLeft(content).dy, 300);
        expect(distances, [220 - minHeight, 300 - minHeight]);
        final initialLayouts = layouts;
        for (final offset in [10.0, 40.0, 140.0, 202.0, 222.0]) {
          scroll.jumpTo(offset);
          await tester.pump();
          expect(tester.getTopLeft(content).dy, 300 - offset);
          expect(tester.getCenter(button).dy, y);
          expect(tester.getTopLeft(page).dy, reduced ? 0 : -offset / 4);
        }
        expect(layouts, initialLayouts);
        expect(distances, hasLength(2));
        await tester.tapAt(const Offset(200, 66));
        await tester.pumpAndSettle();
        expect(taps, 2);
        scroll.jumpTo(500);
        await tester.pump();
        expect(tester.getCenter(button).dy, y);
        final title = tester.widget<AnimatedOpacity>(
          find
              .ancestor(
                of: find.text('collapsible'),
                matching: find.byType(AnimatedOpacity),
              )
              .first,
        );
        expect(title.opacity, 1);
        expect(
          title.duration,
          reduced ? Duration.zero : const Duration(milliseconds: 150),
        );
        await tester.pumpAndSettle();
        expect(find.semantics.byLabel('profile'), findsNothing);
        expect(find.semantics.byLabel('collapsible'), findsOne);
        await tester.tapAt(const Offset(200, 30));
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect((taps, actions), (2, 2));
        scroll.jumpTo(0);
        await tester.pumpAndSettle();
        expect(find.semantics.byLabel('profile'), findsOne);
        await tester.tapAt(const Offset(200, 140));
        expect(taps, 3);
        tester.view.physicalSize =
            const Size(380, 780) * tester.view.devicePixelRatio;
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpAndSettle();
        expect(tester.getSize(page).width, 380);
        expect(tester.getTopLeft(content).dy, 300);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
