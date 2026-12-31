import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/entry_fade.dart';
import 'package:pilinarafuture/plugin/pl_player/widgets/forward_seek.dart';
import 'package:pilinarafuture/plugin/pl_player/widgets/backward_seek.dart';

void main() {
  for (final forward in [true, false]) {
    for (final reduced in [true, false]) {
      testWidgets('seek forward=$forward reduced=$reduced', (t) async {
        final values = <Duration>[];
        const step = Duration(seconds: 5);
        await t.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: EntryFade(
                child: forward
                    ? ForwardSeekIndicator(
                        duration: step,
                        onSubmitted: values.add,
                      )
                    : BackwardSeekIndicator(
                        duration: step,
                        onSubmitted: values.add,
                      ),
              ),
            ),
          ),
        );
        double opacity() => t
            .widget<Opacity>(
              find
                  .descendant(
                    of: find.byType(EntryFade),
                    matching: find.byType(Opacity),
                  )
                  .first,
            )
            .opacity;
        expect(opacity(), reduced ? 1 : 0);
        await t.pump(const Duration(milliseconds: 50));
        expect(opacity(), greaterThan(.9));
        await t.pump(const Duration(milliseconds: 50));
        expect(opacity(), 1);
        await t.pump(const Duration(milliseconds: 100));
        await t.tap(find.byType(InkWell));
        await t.pump();
        expect(
          t
              .widget<Text>(
                find.descendant(
                  of: find.byType(EntryFade),
                  matching: find.byType(Text),
                ),
              )
              .data,
          contains('10'),
        );
        await t.pump(const Duration(milliseconds: 399));
        expect(values, isEmpty);
        await t.pump(const Duration(milliseconds: 1));
        expect(values, [step * 2]);
      });
    }
  }
}
