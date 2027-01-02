import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/platform/screen.dart';

void main() {
  test(
    'requests collapse during rotation and a final close waits for restoration',
    () async {
      final applied = <int>[];
      final apply = Completer<void>();
      final state = ScreenRequest<int>(
        (value) async {
          applied.add(value);
          if (applied.length == 1) await apply.future;
        },
        initial: 0,
        onError: (error) => fail('$error'),
      );
      expect(state.request(0), isNull);
      final first = state.request(1);
      expect(state.request(1), same(first));
      expect(state.request(2), same(first));
      expect(state.request(3), same(first));
      expect(state.request(0), same(first));
      expect(state.target, 0);
      expect(applied, [1]);
      apply.complete();
      await first;
      expect(applied, [1, 0]);
      expect(state.request(0), isNull);
      await state.request(0, force: true);
      expect(applied, [1, 0, 0]);
    },
  );

  test(
    'failed platform calls allow retry and cannot suppress a pending restore',
    () async {
      final errors = <Type>[];
      final attempts = <bool>[];
      final state = ScreenRequest<bool>(
        (value) async {
          attempts.add(value);
          if (attempts.length < 3) throw StateError('unavailable');
        },
        initial: true,
        onError: errors.add,
      );
      await state.request(false);
      expect(state.target, isTrue);
      final next = state.request(false);
      expect(next, isNotNull);
      state.request(true);
      await next;
      expect(errors, [StateError, StateError]);
      expect(attempts, [false, false, true]);
      expect(state.target, isTrue);
    },
  );
}
