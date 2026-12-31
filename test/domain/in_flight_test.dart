import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/domain/in_flight.dart';

void main() {
  test(
    'publishes the shared future before starting and never caches results',
    () async {
      final calls = InFlight<String, int>();
      late Future<int> joined;
      final first = calls.run('key', () async {
        joined = calls.run('key', () async => -1);
        return 3;
      });
      expect(joined, same(first));
      expect(await first, 3);
      expect(await calls.run('key', () async => 7), 7);
    },
  );
  test('an old completion cannot invalidate its successor', () async {
    final calls = InFlight<String, int>();
    for (final drop in [() => calls.forget('key'), calls.clear]) {
      final old = Completer<int>(), current = Completer<int>();
      final initial = calls.run('key', () => old.future);
      drop();
      final pending = calls.run('key', () => current.future);
      old.complete(1);
      expect(await initial, 1);
      expect(calls.run('key', () async => -1), same(pending));
      current.complete(2);
      expect(await pending, 2);
    }
  });
  test('synchronous and asynchronous failures release the entry', () async {
    final calls = InFlight<int, void>();
    await expectLater(
      calls.run(1, () => throw StateError('sync')),
      throwsStateError,
    );
    final failed = calls.run(
      1,
      () async => throw const FormatException('async'),
    );
    expect(calls.run(1, () async {}), same(failed));
    await expectLater(failed, throwsFormatException);
    await calls.run(1, () async {});
  });
}
