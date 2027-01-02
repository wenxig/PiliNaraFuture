import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/features/replies/presentation/body.dart';
import 'package:pilinarafuture/observability/report.dart';

import '../../tool/performance/fixtures.dart';

void main() {
  setUpAll(openFixtureStorage);
  tearDownAll(closeFixtureStorage);

  for (final double width in [360.0, 390.0]) {
    for (final (scene, previews) in [
      for (final scene in ScrollFixture.cases) (scene, false),
      (Scene.comments, true),
      (Scene.other, false),
    ]) {
      testWidgets(
        'offline profile ${scene.name} previews=$previews width=$width supports a round trip',
        (
          tester,
        ) async {
          final fixture = ScrollFixture(scene, previews: previews);
          addTearDown(fixture.dispose);
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: width,
                    child: SizedBox(
                      width: 390,
                      height: 600,
                      child: fixture.body,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          if (scene == Scene.other) {
            expect(fixture.label, 'bands');
            expect(find.byType(Text), findsNothing);
            expect(find.byType(ColoredBox), findsWidgets);
          }
          if (scene == Scene.comments) {
            expect(PendantAvatar.showDecorate, isFalse);
            final children = tester
                .widgetList<ReplyBody>(find.byType(ReplyBody))
                .map((body) => body.preview)
                .nonNulls;
            expect(children.isNotEmpty, previews);
            for (final child in children) {
              expect(child.id.toInt(), greaterThan(240));
            }
          }
          final scroll = fixture.controller;
          expect(scroll.position.maxScrollExtent, greaterThan(6000));
          expect(
            tester.getSize(find.byType(Scrollable).first),
            Size(width, 600),
          );
          for (final offset in [1000.0, 3000.0, 6000.0, 0.0]) {
            scroll.jumpTo(offset);
            await tester.pump();
            expect(tester.takeException(), isNull);
          }
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 1));
          expect(scroll.hasClients, isFalse);
        },
      );
    }
  }
}
