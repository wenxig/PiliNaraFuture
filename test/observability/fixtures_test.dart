import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../tool/performance/fixtures.dart';

void main() {
  setUpAll(openFixtureStorage);
  tearDownAll(closeFixtureStorage);

  for (final scene in ScrollFixture.cases) {
    testWidgets('offline profile fixture ${scene.name} supports a round trip', (
      tester,
    ) async {
      final fixture = ScrollFixture(scene);
      addTearDown(fixture.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(width: 390, height: 600, child: fixture.body),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      final scroll = fixture.controller;
      expect(scroll.position.maxScrollExtent, greaterThan(6000));
      for (final offset in [1000.0, 3000.0, 6000.0, 0.0]) {
        scroll.jumpTo(offset);
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      expect(scroll.hasClients, isFalse);
    });
  }
}
