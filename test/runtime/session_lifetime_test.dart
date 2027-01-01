import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/runtime/session_lifetime.dart';

void main() {
  test('overlapping pages and mini player can detach in any order', () {
    for (final order in const [
      [0, 1, 2],
      [0, 2, 1],
      [1, 0, 2],
      [1, 2, 0],
      [2, 0, 1],
      [2, 1, 0],
    ]) {
      var calls = 0;
      final session = SessionLifetime(() => calls++);
      final release = List.generate(3, (_) => session.retain());
      for (var i = 0; i < order.length; i++) {
        release[order[i]]();
        release[order[i]]();
        expect(calls, i == 2 ? 1 : 0);
      }
      expect(session.retain, throwsStateError);
    }
  });

  test('cleanup cannot reopen a retired session even when it fails', () {
    late final SessionLifetime session;
    session = SessionLifetime(() {
      expect(session.retain, throwsStateError);
      throw ArgumentError();
    });
    final release = session.retain();
    expect(release, throwsArgumentError);
    release();
    expect(session.retain, throwsStateError);
  });
}
