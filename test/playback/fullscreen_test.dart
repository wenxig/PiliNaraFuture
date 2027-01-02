import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/observability/recording.dart';
import 'package:pilinarafuture/observability/report.dart';
import 'package:pilinarafuture/playback/fullscreen.dart';

void main() {
  test(
    'Back during rotation publishes immediately and runs after entry settles',
    () async {
      final calls = <bool>[];
      final gate = Completer<void>();
      final recording = Recording();
      final session = FullscreenSession(
        observe: (op) => recording.begin(op, Scene.video),
        onError: (_) => fail('unexpected failure'),
      );
      final entry = session.request(
        true,
        manual: false,
        apply: () async {
          calls.add(true);
          await gate.future;
        },
      );
      expect(session.fullscreen.peek(), isTrue);
      expect(session.manual, isFalse);
      final leave = session.request(false, apply: () async => calls.add(false));
      final repeated = session.request(
        false,
        apply: () async => fail('duplicate'),
      );
      expect(session.fullscreen.peek(), isFalse);
      expect(session.manual, isTrue);
      expect(calls, [true]);
      gate.complete();
      await Future.wait([entry, leave, repeated]);
      expect(calls, [true, false]);
      recording.stop();
      final spans = recording.report().spans;
      expect(spans.map((s) => s.operation), [
        Operation.fullscreen,
        Operation.fullscreen,
      ]);
      expect(spans.map((s) => s.outcome), [Outcome.cancelled, Outcome.success]);
    },
  );
  test(
    'drop intermediate requests and survive a rejected platform rotation',
    () async {
      final gate = Completer<void>();
      final errors = <Type>[];
      final calls = <int>[];
      final session = FullscreenSession(onError: errors.add);
      final entry = session.request(true, apply: () => gate.future);
      final leave = session.request(false, apply: () async => calls.add(1));
      final last = session.request(
        true,
        apply: () {
          calls.add(2);
          throw StateError('unavailable');
        },
      );
      gate.complete();
      await Future.wait([entry, leave, last]);
      expect(calls, [2]);
      expect(errors, [StateError]);
      expect(session.fullscreen.peek(), isTrue);
      await session.request(false, apply: () async => calls.add(3));
      expect(calls, [2, 3]);
    },
  );
  test(
    'disposing cancels queued commands and never resurrects the owner',
    () async {
      final gate = Completer<void>();
      var count = 0;
      final session = FullscreenSession(onError: (_) => fail('stale failure'));
      final first = session.request(true, apply: () => gate.future);
      final second = session.request(
        false,
        apply: () async {
          count++;
        },
      );
      session
        ..close()
        ..close();
      await Future.wait([first, second]);
      await session.request(
        true,
        apply: () async {
          count++;
        },
      );
      gate.completeError(StateError('closed'));
      await Future<void>.value();
      expect(count, 0);
      expect(session.fullscreen.peek(), isFalse);
    },
  );
}
