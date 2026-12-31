import 'dart:async';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/design/viewport.dart';

void main() {
  const data = MediaQueryData(
    size: Size(600, 800),
    devicePixelRatio: 2,
    padding: EdgeInsets.fromLTRB(2, 400, 8, 24),
    viewPadding: EdgeInsets.fromLTRB(2, 400, 8, 50),
    viewInsets: EdgeInsets.only(bottom: 100),
    systemGestureInsets: EdgeInsets.only(left: 30),
    textScaler: TextScaler.linear(1.7),
    disableAnimations: true,
    displayFeatures: [
      DisplayFeature(
        bounds: Rect.fromLTWH(300, 0, 10, 800),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.postureFlat,
      ),
    ],
  );
  late BuildContext context;
  late MediaQueryData actual;
  Widget viewport({double scale = 1, double text = 1, bool android = true}) =>
      MediaQuery(
        data: data,
        child: AppViewport(
          android: android,
          scale: scale,
          textScale: text,
          child: Builder(
            builder: (c) {
              context = c;
              actual = MediaQuery.of(c);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

  testWidgets('scales fold, keyboard, gestures and safe areas consistently', (
    tester,
  ) async {
    await tester.pumpWidget(viewport(scale: 2));
    expect(actual.size, const Size(300, 400));
    expect(actual.devicePixelRatio, 4);
    expect(actual.padding, const EdgeInsets.fromLTRB(1, 0, 4, 12));
    expect(actual.viewPadding.bottom, 25);
    expect(actual.viewInsets.bottom, 50);
    expect(actual.systemGestureInsets.left, 15);
    expect(
      actual.displayFeatures.single.bounds,
      const Rect.fromLTWH(150, 0, 5, 400),
    );
    expect(actual.textScaler, same(data.textScaler));
    expect(actual.disableAnimations, isTrue);
    await tester.pumpWidget(viewport(text: 1.2, android: false));
    expect(actual.viewPadding, data.viewPadding);
    expect(actual.textScaler.scale(20), 24);
  });

  testWidgets('a late hide completion cannot release a newer padding hold', (
    tester,
  ) async {
    await tester.pumpWidget(viewport());
    final old = Completer<void>();
    final next = Completer<void>();
    final first = AppViewport.holdInsets(
      context,
      EdgeInsets.zero,
      () => old.future,
    );
    const held = EdgeInsets.all(14);
    final second = AppViewport.holdInsets(context, held, () => next.future);
    await tester.pumpWidget(viewport(scale: 2));
    expect(actual.viewPadding, held);
    old.complete();
    await tester.pumpAndSettle();
    await first;
    expect(actual.viewPadding, held);
    next.complete();
    await tester.pumpAndSettle();
    await second;
    expect(actual.viewPadding.bottom, 25);
  });

  testWidgets('platform completions after window removal are harmless', (
    tester,
  ) async {
    await tester.pumpWidget(viewport());
    final change = Completer<void>();
    final pending = AppViewport.holdInsets(
      context,
      EdgeInsets.zero,
      () => change.future,
    );
    await tester.pumpWidget(const SizedBox());
    change.complete();
    await tester.pumpAndSettle();
    await pending;
    expect(tester.takeException(), isNull);
  });
}
