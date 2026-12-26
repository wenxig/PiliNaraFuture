import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/count_transition.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets('burst counts reduced=$reduced', (t) async {
      for (var i = 8; i <= 18; i++) {
        await t.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: CountTransition(child: Text('$i', key: ValueKey(i))),
            ),
          ),
        );
        await t.pump(const Duration(milliseconds: 40));
        expect(find.byType(Text).evaluate().length, lessThanOrEqualTo(2));
        if (i == 9) {
          final offset = t
              .widget<FractionalTranslation>(
                find
                    .ancestor(
                      of: find.text('9'),
                      matching: find.byType(FractionalTranslation),
                    )
                    .first,
              )
              .translation
              .dy;
          expect(offset, reduced ? 0 : greaterThan(0));
        }
      }
      await t.pump(const Duration(milliseconds: 160));
      expect(find.byType(Text), findsOneWidget);
      expect(find.text('18'), findsOneWidget);
    });
  }
}
