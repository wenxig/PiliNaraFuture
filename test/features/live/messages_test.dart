import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/live/application/messages.dart';
import 'package:pilinarafuture/features/live/domain/event.dart';
import 'package:pilinarafuture/observability/performance.dart';

class _Link implements RoomTransport {
  final ready = Completer<void>();
  late final void Function(RoomEvent) emit;
  int starts = 0;
  int closes = 0;
  @override
  bool get active => ready.isCompleted && closes == 0;
  @override
  Future<void> connect(void Function(RoomEvent) receive) {
    emit = receive;
    starts++;
    return ready.future;
  }

  @override
  void close() => closes++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(appPerformance.clear);
  late List<int> delivered;
  late List<Object> failures;
  late List<Completer<_Link?>> reads;
  late RoomEvents feed;
  setUp(() {
    delivered = [];
    failures = [];
    reads = [];
    feed = RoomEvents(
      lookup: (_) {
        final lookup = Completer<_Link?>();
        reads.add(lookup);
        return lookup.future;
      },
      onMessage: (message) => delivered.add(message['id'] as int),
      onError: failures.add,
    );
  });
  tearDown(() => feed.stop());

  test(
    'stop before token and A to B to A cannot open an abandoned socket',
    () async {
      appPerformance.start();
      late bool Function() current;
      final a = feed.start(1, prefetch: (check) => current = check);
      expect(current(), isTrue);
      expect(identical(feed.start(1), a), isTrue);
      final b = feed.start(2);
      expect(current(), isFalse);
      final last = feed.start(1);
      final lateLink = _Link();
      final live = _Link()..ready.complete();
      reads[2].complete(live);
      await last;
      reads[1].completeError(StateError('private-error'));
      reads[0].complete(lateLink);
      await Future.wait([a, b]);
      expect(current(), isFalse);
      await feed.start(1);
      expect(reads, hasLength(3));
      expect((lateLink.starts, lateLink.closes), (0, 1));
      expect((live.starts, live.closes), (1, 0));
      expect(failures, isEmpty);
      live.emit({'id': 1, 'msg': 'private-text'});
      feed
        ..stop()
        ..stop();
      live.emit({'id': 2});
      expect(live.closes, 1);
      expect(delivered, [1]);
      await appPerformance.stop();
      final report = appPerformance.report!;
      expect(
        report.operations[Operation.liveConnect]!.outcomes[Outcome.cancelled],
        2,
      );
      expect(jsonEncode(report.toJson()), isNot(contains('private-')));
    },
  );

  test(
    'a stop during handshake closes once, even if the handshake fails later',
    () async {
      final link = _Link();
      final starting = feed.start(2);
      reads.single.complete(link);
      await Future<void>.delayed(Duration.zero);
      expect(link.starts, 1);
      feed.stop();
      link.ready.completeError(StateError('closed'));
      await starting;
      link.emit({'id': 42});
      expect((link.closes, failures.length, delivered.length), (1, 0, 0));
    },
  );

  test('empty lookup and failed transport allow a fresh attempt', () async {
    final first = feed.start(1);
    reads.single.complete(null);
    await first;
    final second = feed.start(1);
    final link = _Link();
    reads.last.complete(link);
    await Future<void>.delayed(Duration.zero);
    link.ready.completeError(StateError('offline'));
    await second;
    expect(link.closes, 1);
    expect(failures.single, isStateError);
    final retry = feed.start(1);
    final recovered = _Link()..ready.complete();
    reads.last.complete(recovered);
    await retry;
    recovered.emit({'id': 4});
    expect(delivered, [4]);
    expect(reads, hasLength(3));
  });
}
