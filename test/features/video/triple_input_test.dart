import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/video/presentation/reactions.dart';
import 'package:pilinarafuture/features/video/presentation/triple_press.dart';
import 'package:pilinarafuture/runtime/feature_scope.dart';

class _Target extends Fake implements TripleMixin {
  @override
  bool favoriteActive = true;
  @override
  Object coinTarget = Object();
  @override
  bool hasTriple = false;
  int liked = 0;
  int tripled = 0;
  @override
  void actionLikeVideo() => liked++;
  @override
  void actionTriple() => tripled++;
}

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
      'a tap and hold stay distinct even across route and item changes (reduced=$reduced)',
      (tester) async {
        final target = _Target();
        late TripleInput press;
        Widget build({bool enabled = true}) => MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: TickerMode(
            enabled: enabled,
            child: TriplePress(
              target: target,
              child: Builder(
                builder: (context) {
                  press = context.watchFeature<TripleInput>();
                  return const SizedBox();
                },
              ),
            ),
          ),
        );
        await tester.pumpWidget(build());
        press
          ..start()
          ..end(true);
        expect(target.liked, 1);
        press.start();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 550));
        expect(target.tripled, 0);
        expect(
          press.progress.value,
          reduced ? equals(1) : inExclusiveRange(0, 1),
        );
        press.end(true);
        await tester.pumpAndSettle();
        expect(press.progress.value, 0);
        expect(target.liked, 1);
        press.start();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpWidget(build(enabled: false));
        await tester.pump(const Duration(seconds: 2));
        expect(target.tripled, 0);
        await tester.pumpWidget(build());
        press.start();
        await tester.pump(const Duration(milliseconds: 600));
        target.coinTarget = Object();
        await tester.pump(const Duration(seconds: 2));
        expect(target.tripled, 0);
        press.start();
        await tester.pump(const Duration(milliseconds: 1399));
        expect(target.tripled, 0);
        await tester.pump(const Duration(milliseconds: 100));
        press.end(true);
        expect((target.liked, target.tripled), (1, 1));
        press.start();
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 2));
        expect(target.tripled, 1);
      },
    );
  }
}
