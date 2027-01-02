import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/replies/presentation/highlight.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
      'highlight waits without scheduling frames then respects reduced=$reduced',
      (tester) async {
        final key = GlobalKey<ReplyHighlightState>();
        var ends = 0;
        const colors = ColorScheme.light(onInverseSurface: Color(0xffe6e5f4));
        await tester.pumpWidget(
          Theme(
            data: ThemeData(colorScheme: colors),
            child: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: ReplyHighlight(
                key: key,
                autoStart: false,
                onEnd: () => ends++,
                child: const SizedBox(),
              ),
            ),
          ),
        );
        Color color() =>
            tester.widget<ColoredBox>(find.byType(ColoredBox)).color;
        expect(color(), colors.surface);
        final pending = key.currentState!.flash();
        expect(key.currentState!.flash(), same(pending));
        await tester.pump();
        expect(color(), colors.onInverseSurface);
        await tester.pump(const Duration(milliseconds: 799));
        expect(tester.binding.hasScheduledFrame, isFalse);
        await tester.pump(const Duration(milliseconds: 1));
        await tester.pump(const Duration(milliseconds: 75));
        if (reduced) {
          expect(ends, 1);
          expect(color(), colors.surface);
        } else {
          expect(ends, 0);
          expect(
            color(),
            isNot(anyOf(colors.onInverseSurface, colors.surface)),
          );
        }
        await tester.pumpAndSettle();
        await pending;
        expect(ends, 1);
        expect(color(), colors.surface);
        final next = key.currentState!.flash();
        await tester.pumpWidget(const SizedBox());
        await next;
        expect(ends, 1);
      },
    );
  }
  testWidgets(
    'unmounting during the fade releases its caller without touching an old target',
    (tester) async {
      final key = GlobalKey<ReplyHighlightState>();
      await tester.pumpWidget(
        MaterialApp(
          home: ReplyHighlight(
            key: key,
            onEnd: () => fail('stale'),
            child: const SizedBox(),
          ),
        ),
      );
      final pending = key.currentState!.flash();
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 20));
      await tester.pumpWidget(const SizedBox());
      await pending;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
