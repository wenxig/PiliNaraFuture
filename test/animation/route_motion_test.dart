import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/image_viewer/hero_dialog_route.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/pages/common/publish/publish_route.dart';

void main() {
  const panel = SizedBox.expand(key: ValueKey('panel'));
  const base = SizedBox.expand(key: ValueKey('base'));
  final surface = find.byWidget(panel);
  Future<NavigatorState> setup(WidgetTester t, {bool reduced = false}) async {
    await t.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: child!,
        ),
        home: base,
      ),
    );
    return Navigator.of(t.element(find.byWidget(base)));
  }

  PublishRoute<void> route(PublishMotion motion) =>
      PublishRoute<void>(motion: motion, pageBuilder: (_, _, _) => panel);

  testWidgets(
    'panel exit moves immediately and starts at presentation position',
    (t) async {
      final nav = await setup(t);
      for (final ms in [60, 240]) {
        nav.push(route(PublishMotion.bottom));
        await t.pump();
        await t.pump(Duration(milliseconds: ms));
        final before = t.getTopLeft(surface);
        if (ms == 60) expect(before.dy, inExclusiveRange(0, 600));
        nav.pop();
        await t.pump();
        expect(t.getTopLeft(surface), before);
        await t.pump(const Duration(milliseconds: 40));
        expect(t.getTopLeft(surface).dy, greaterThan(before.dy + 60));
        await t.pumpAndSettle();
        expect(surface, findsNothing);
      }
    },
  );

  testWidgets('only landscape panels recess the underlying page', (t) async {
    final nav = await setup(t);
    final under = find.byWidget(base);
    nav.push(route(PublishMotion.adaptive));
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    expect(t.getTopLeft(surface).dx, inExclusiveRange(0, 800));
    expect(t.getTopLeft(surface).dy, 0);
    await t.pumpAndSettle();
    expect(t.getTopLeft(under).dx, closeTo(6, .01));
    t.view.physicalSize = const Size(400, 800) * t.view.devicePixelRatio;
    addTearDown(t.view.resetPhysicalSize);
    await t.pumpAndSettle();
    expect(MediaQuery.orientationOf(t.element(surface)), Orientation.portrait);
    expect(t.getTopLeft(under), Offset.zero);
    nav.pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(t.getTopLeft(surface).dy, greaterThan(0));
    expect(t.getTopLeft(surface).dx, 0);
    await t.pumpAndSettle();
  });

  testWidgets('save dialog begins at 94 percent and fades in', (t) async {
    final nav = await setup(t);
    nav.push(route(PublishMotion.scale));
    await t.pump();
    expect(t.getTopLeft(surface).dx, closeTo(24, .01));
    await t.pump(const Duration(milliseconds: 40));
    expect(t.getTopLeft(surface).dx, inExclusiveRange(0, 24));
    await t.pumpAndSettle();
    expect(t.getTopLeft(surface), Offset.zero);
  });

  testWidgets('reduced motion keeps all panel modes and gallery stationary', (
    t,
  ) async {
    final nav = await setup(t, reduced: true);
    for (final page in <Route<void>>[
      ...PublishMotion.values.map(route),
      HeroDialogRoute<void>(pageBuilder: (_, _, _) => panel),
    ]) {
      nav.push(page);
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(t.getTopLeft(surface), Offset.zero);
      expect(t.getTopLeft(find.byWidget(base)), Offset.zero);
      if (page is HeroDialogRoute) {
        final mode = t.widget<HeroMode>(
          find.ancestor(of: surface, matching: find.byType(HeroMode)),
        );
        expect(mode.enabled, isFalse);
      }
      expect(
        find.ancestor(of: surface, matching: find.byType(FadeTransition)),
        findsWidgets,
      );
      await t.pumpAndSettle();
      nav.pop();
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(t.getTopLeft(surface), Offset.zero);
      await t.pumpAndSettle();
    }
  });

  testWidgets(
    'custom card callbacks keep independent one-shot covers across awaits',
    (t) async {
      final ready = [Completer<void>(), Completer<void>()];
      final tapped = <String?>[];
      final tags = <int, String?>{};
      await t.pumpWidget(
        GetMaterialApp(
          home: Row(
            children: [
              for (var i = 0; i < 2; i++)
                Builder(
                  builder: (context) {
                    final flight = VideoCardFlight(context, 'same');
                    tags[i] = flight.tag;
                    return GestureDetector(
                      onTap: flight.tap(() async {
                        await ready[i].future;
                        tapped
                          ..add(VideoCardFlight.takeTag())
                          ..add(VideoCardFlight.takeTag());
                      }),
                      child: flight.cover(Text('item $i')),
                    );
                  },
                ),
            ],
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(tags[0], isNotNull);
      expect(tags[0], isNot(tags[1]));
      await t.tap(find.text('item 0'));
      await t.tap(find.text('item 1'));
      expect(VideoCardFlight.takeTag(), isNull);
      for (final gate in ready.reversed) {
        gate.complete();
        await t.pump();
      }
      expect(tapped, [tags[1], null, tags[0], null]);
    },
  );

  testWidgets(
    'missing covers and reduced motion skip both ends of a card link',
    (t) async {
      await t.pumpWidget(
        GetMaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Builder(
              builder: (context) {
                final flight = VideoCardFlight(context, 'cover');
                expect(flight.tag, isNull);
                expect(VideoCardFlight(context, null).tag, isNull);
                expect(flight.tap(null), isNull);
                return flight.cover(const Text('still'));
              },
            ),
          ),
        ),
      );
      expect(
        find.ancestor(of: find.text('still'), matching: find.byType(Hero)),
        findsNothing,
      );
    },
  );

  testWidgets('identical covers fly independently without moving the player', (
    t,
  ) async {
    final tags = <int, String>{};
    await t.pumpWidget(
      GetMaterialApp(
        home: Row(
          children: [
            for (var i = 0; i < 2; i++)
              Builder(
                builder: (context) {
                  final flight = VideoCardFlight(context, 'same');
                  tags[i] = flight.tag!;
                  return flight.cover(
                    SizedBox(width: 100, height: 60, child: Text('card $i')),
                  );
                },
              ),
          ],
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(tags[0], isNot(tags[1]));
    final nav = Navigator.of(t.element(find.text('card 0')))
      ..push(
        MaterialPageRoute<void>(
          builder: (_) => Stack(
            children: [
              const Text('player'),
              Positioned.fill(child: playerCoverTarget(tags[1]!)),
            ],
          ),
        ),
      );
    await t.pump();
    await t.pump(const Duration(milliseconds: 80));
    expect(find.text('card 1'), findsNWidgets(2));
    expect(find.text('card 0'), findsOneWidget);
    expect(find.text('player'), findsOneWidget);
    await t.pumpAndSettle();
    nav.pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 80));
    expect(find.text('card 1'), findsNWidgets(2));
    await t.pumpAndSettle();
    expect(find.text('card 1'), findsOneWidget);
  });
}
