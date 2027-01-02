import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/count.dart';

Widget counter(
  int value, {
  String? label,
  bool reduced = false,
  bool visible = true,
}) => MaterialApp(
  theme: ThemeData.dark(),
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: TickerMode(
      enabled: visible,
      child: Center(
        child: CountTransition(value: value, label: label ?? '$value'),
      ),
    ),
  ),
);

double offset(WidgetTester t, String label) {
  final slide = find.ancestor(
    of: find.text(label),
    matching: find.byType(FractionalTranslation),
  );
  return slide.evaluate().isEmpty
      ? 0
      : t.widget<FractionalTranslation>(slide.first).translation.dy;
}

void main() {
  for (final reduced in [false, true]) {
    testWidgets('burst counts reduced=$reduced', (t) async {
      for (var i = 8; i <= 18; i++) {
        await t.pumpWidget(counter(i, reduced: reduced));
        await t.pump(const Duration(milliseconds: 40));
        expect(
          find.byType(Text).evaluate().length,
          lessThanOrEqualTo(reduced ? 1 : 2),
        );
        if (i == 9) {
          expect(offset(t, '9'), reduced ? 0 : greaterThan(0));
          expect(find.bySemanticsLabel('8'), findsNothing);
          expect(find.bySemanticsLabel('9'), findsOneWidget);
        }
      }
      await t.pumpAndSettle();
      expect(find.byType(Text), findsOneWidget);
      expect(find.text('18'), findsOneWidget);
      await t.pumpWidget(counter(17, reduced: reduced));
      await t.pump(const Duration(milliseconds: 40));
      expect(offset(t, '17'), reduced ? 0 : lessThan(0));
      await t.pumpAndSettle();
    });
  }

  testWidgets('an immediate undo retraces the current animation', (t) async {
    await t.pumpWidget(counter(7));
    await t.pumpWidget(counter(8));
    await t.pump(const Duration(milliseconds: 60));
    final dy = offset(t, '8');
    expect(dy, greaterThan(0));
    await t.pumpWidget(counter(7));
    expect(offset(t, '8'), dy);
    await t.pump(const Duration(milliseconds: 12));
    expect(offset(t, '8'), greaterThan(dy));
    await t.pumpAndSettle();
    expect(find.text('8'), findsNothing);
    expect(find.text('7'), findsOneWidget);
  });

  testWidgets('same label skips motion, hidden and reduced changes settle it', (
    t,
  ) async {
    await t.pumpWidget(counter(12000, label: '1.2万'));
    await t.pumpWidget(counter(12100, label: '1.2万'));
    expect(find.byType(Text), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(CountTransition),
        matching: find.byType(SlideTransition),
      ),
      findsNothing,
    );
    await t.pumpWidget(counter(13000, label: '1.3万'));
    expect(find.byType(Text), findsNWidgets(2));
    await t.pumpWidget(counter(13000, label: '1.3万', visible: false));
    expect(find.byType(Text), findsOneWidget);
    await t.pumpWidget(counter(14000, label: '1.4万', visible: false));
    await t.pumpWidget(counter(14000, label: '1.4万'));
    expect(find.byType(Text), findsOneWidget);
    await t.pumpWidget(counter(14001));
    await t.pumpWidget(counter(14001, reduced: true));
    expect(find.byType(Text), findsOneWidget);
    await t.pumpAndSettle();
  });
}
