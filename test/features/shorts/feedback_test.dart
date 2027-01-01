import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/shorts/application/playback.dart';
import 'package:pilinarafuture/features/shorts/presentation/feedback.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
      'a repeated reaction renews the feedback without retaining a paused icon, reduced=$reduced',
      (tester) async {
        final hints = ClipHints();
        addTearDown(hints.dispose);
        var builds = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Builder(
                    builder: (_) {
                      builds++;
                      return const SizedBox.expand();
                    },
                  ),
                  ClipFeedback(hints: hints),
                ],
              ),
            ),
          ),
        );
        final initial = builds;
        hints
          ..like(const Offset(100, 100))
          ..toggle()
          ..speed(true);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byIcon(Icons.favorite), findsOneWidget);
        expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
        expect(hints.fast, isTrue);
        if (reduced) expect(tester.binding.transientCallbackCount, 0);
        await tester.pump(const Duration(milliseconds: 500));
        hints
          ..like(const Offset(155, 190))
          ..speed(false)
          ..toggle();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 240));
        expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
        expect(
          tester.getCenter(find.byIcon(Icons.favorite)),
          const Offset(155, 190),
        );
        expect(hints.fast, isFalse);
        await tester.pump(const Duration(milliseconds: 900));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.favorite), findsNothing);
        expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
        expect(builds, initial);
        hints
          ..toggle()
          ..reset();
        await tester.pumpAndSettle();
        expect(hints.toggle(), isFalse);
        hints.reset();
        await tester.pumpAndSettle();
      },
    );
    testWidgets(
      'status stops receiving input at dismissal and is immediately replaced in reduced motion, reduced=$reduced',
      (tester) async {
        var retry = 0;
        Future<void> render(ClipStage stage) => tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: MediaQuery(
                data: MediaQueryData(disableAnimations: reduced),
                child: ClipStatus(stage: stage, retry: () => retry++),
              ),
            ),
          ),
        );
        await render(.failed);
        await tester.tap(find.byType(TextButton));
        expect(retry, 1);
        await render(.playing);
        if (reduced) expect(find.byType(TextButton), findsNothing);
        await tester.tapAt(const Offset(400, 326));
        expect(retry, 1);
        await tester.pumpAndSettle();
        expect(find.byType(TextButton), findsNothing);
      },
    );
  }
}
