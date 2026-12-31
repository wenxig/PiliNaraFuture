import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/shell/application/badge_counter.dart';

void main() {
  test(
    'clearing an indicator ignores old results and starts a fresh interval',
    () async {
      Object? actor = Object();
      var now = Duration.zero;
      final reads = <Completer<int?>>[];
      final counter = BadgeCounter(
        owner: () => actor,
        read: () {
          final job = Completer<int?>();
          reads.add(job);
          return job.future;
        },
        interval: () => const Duration(minutes: 5),
        now: () => now,
      );
      final old = counter.refresh();
      await counter.refresh();
      expect(reads, hasLength(1));
      counter.clear(visited: true);
      reads.single.complete(8);
      await old;
      expect(counter.count.value, 0);
      now = const Duration(minutes: 4);
      await counter.refresh();
      expect(reads, hasLength(1));
      now = const Duration(minutes: 5);
      final refresh = counter.refresh();
      final settings = counter.refresh(force: true);
      reads.last.complete(121);
      await settings;
      reads[1].complete(7);
      await refresh;
      expect(counter.count.value, 121);
      actor = Object();
      final other = counter.refresh();
      expect(counter.count.value, 0);
      actor = null;
      reads.last.complete(6);
      await other;
      await counter.refresh();
      expect(counter.count.value, 0);
      actor = Object();
      final last = counter.refresh();
      counter.close();
      reads.last.complete(3);
      await last;
      expect(counter.count.value, 0);
    },
  );
}
