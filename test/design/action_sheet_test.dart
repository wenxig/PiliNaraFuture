import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/action_sheet.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
      'a long action list scrolls and returns once at 2x text, reduced=$reduced',
      (tester) async {
        tester.view.physicalSize = const Size(320, 490);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final received = <int?>[];
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2),
                disableAnimations: reduced,
              ),
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    received.add(
                      await chooseAction(context, [
                        for (var i = 0; i < 15; i++)
                          SheetChoice(
                            i,
                            'Action $i',
                            icon: Icons.copy_outlined,
                          ),
                      ]),
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final last = find.byKey(const ValueKey(14));
        await tester.ensureVisible(last);
        await tester.pumpAndSettle();
        final tap = tester.getCenter(last);
        await tester.tapAt(tap);
        await tester.tapAt(tap);
        await tester.pumpAndSettle();
        expect(received, [14]);
        expect(find.text('open'), findsOneWidget);
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(received, [14, null]);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
