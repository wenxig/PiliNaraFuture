import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/live/application/medals.dart';
import 'package:pilinarafuture/state/signals.dart';

void main() {
  test('a manual choice beats a stale automatic lookup and serializes behind an issued write', () async {
    final dispatched = <int?>[];
    final first = Completer<LoadingState<void>>();
    final started = Completer<void>();
    final session = MedalSession(
      current: () => true,
      wear: (id) async {
        dispatched.add(id);
        if (dispatched.length == 1) {
          started.complete();
          return first.future;
        }
        return const Success(null);
      },
    );
    final confirmed = <int?>[];
    addTearDown(
      session.changes.listenChanges((change) => confirmed.add(change!.id)),
    );
    final lookup = session.revision;
    final automatic = session.choose(1, automaticAt: lookup);
    await started.future;
    final manual = session.choose(2);
    final stale = await session.choose(3, automaticAt: lookup);
    expect(stale.isSuccess, isFalse);
    expect(dispatched, [1]);
    first.complete(const Success(null));
    expect((await automatic).isSuccess, isFalse);
    expect((await manual).isSuccess, isTrue);
    expect(dispatched, [1, 2]);
    expect(confirmed, [1, 2]);
    expect((await session.choose(null)).isSuccess, isTrue);
    expect(confirmed, [1, 2, null]);
  });
  test(
    'an old login loses its queued writes and cannot publish late results',
    () async {
      final first = Completer<LoadingState<void>>();
      final started = Completer<void>();
      final dispatched = <int?>[];
      var active = true;
      final session = MedalSession(
        current: () => active,
        wear: (id) {
          dispatched.add(id);
          started.complete();
          return first.future;
        },
      );
      final write = session.choose(5);
      await started.future;
      final next = session.choose(null);
      active = false;
      first.complete(const Success(null));
      expect((await write).isSuccess, isFalse);
      expect((await next).isSuccess, isFalse);
      expect(session.changes.value, isNull);
      expect(dispatched, [5]);
    },
  );
}
