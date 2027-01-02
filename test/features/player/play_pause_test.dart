import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/player/presentation/play_pause.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
      'a decoder switch detaches and resets both action label and progress ($reduced)',
      (t) async {
        final a = StreamController<bool>.broadcast(sync: true);
        final b = StreamController<bool>.broadcast(sync: true);
        addTearDown(a.close);
        addTearDown(b.close);
        int taps = 0;
        Future<void> show(Stream<bool> stream) => t.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: Center(
                child: PlayPauseButton(
                  changes: stream,
                  initialPlaying: false,
                  onPressed: () => taps++,
                ),
              ),
            ),
          ),
        );
        AnimatedIcon icon() =>
            t.widget<AnimatedIcon>(find.byType(AnimatedIcon));
        await show(a.stream);
        final play = icon().semanticLabel;
        expect(play, isNotEmpty);
        expect(icon().progress.value, 0);
        a.add(true);
        await t.pump();
        await t.pump(const Duration(milliseconds: 45));
        expect(icon().semanticLabel, isNot(play));
        final mid = icon().progress.value;
        expect(mid, reduced ? equals(1) : inExclusiveRange(0, 1));
        a.add(false);
        await t.pump();
        expect(icon().progress.value, reduced ? 0 : mid);
        await t.pumpAndSettle();
        expect(icon().progress.value, 0);
        a.add(true);
        await t.pumpAndSettle();
        await show(b.stream);
        expect(a.hasListener, isFalse);
        expect(icon().semanticLabel, play);
        expect(icon().progress.value, 0);
        await t.tap(find.byType(PlayPauseButton));
        await t.pumpAndSettle();
        expect(taps, 1);
        await t.pumpWidget(const SizedBox());
        expect(b.hasListener, isFalse);
      },
    );
  }
}
