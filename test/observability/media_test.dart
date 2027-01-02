import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/player/presentation/first_frame.dart';
import 'package:pilinarafuture/observability/performance.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(appPerformance.clear);

  test(
    'only a real ready signal succeeds, never a hidden or disposed cover',
    () async {
      appPerformance.start();
      FirstFrame()
        ..finish()
        ..dispose();
      FirstFrame().dispose();
      final output = ValueNotifier(false);
      final frame = FirstFrame()
        ..watch(
          rendered: Future.value(),
          output: output,
          sizes: const Stream.empty(),
          hasPicture: () => output.value,
        );
      await Future<void>.value();
      expect(frame.value, isFalse);
      output.value = true;
      expect(frame.value, isTrue);
      frame.dispose();
      output.dispose();
      await appPerformance.stop();
      final stats = appPerformance.report!.operations[Operation.firstPicture]!;
      expect(stats.outcomes[Outcome.cancelled], 2);
      expect(stats.duration.count, 1);
    },
  );

  test('an old first-frame error cannot mark a replacement or a disposed stream as failed', () async {
    appPerformance.start();
    final ready = ValueNotifier(true);
    final frame = FirstFrame();
    final old = Completer<void>();
    void bind(Future<void> incoming) => frame.watch(
      rendered: incoming,
      output: ready,
      sizes: const Stream.empty(),
      hasPicture: () => ready.value,
    );
    bind(old.future);
    final current = Completer<void>();
    bind(current.future);
    old.completeError(StateError('superseded'));
    await Future<void>.value();
    expect(frame.value, isFalse);
    current.completeError(StateError('unchanged'));
    await Future<void>.value();
    expect(frame.value, isTrue);
    frame.dispose();
    ready.dispose();
    await appPerformance.stop();
    final stats = appPerformance.report!.operations[Operation.firstPicture]!;
    expect(stats.outcomes[Outcome.failed], 1);
    expect(stats.duration.count, 0);
  });

  test('failed synchronous work keeps the original exception', () async {
    appPerformance.start();
    final error = StateError('sensitive');
    expect(
      () =>
          appPerformance.measureSync(Operation.danmakuIndex, () => throw error),
      throwsA(same(error)),
    );
    await appPerformance.stop();
    expect(appPerformance.report!.spans.single.outcome, Outcome.failed);
  });
}
