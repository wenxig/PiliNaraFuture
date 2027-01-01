import 'dart:async';
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/runtime/worker_channel.dart';

Future<void> _echo(SendPort replies) async {
  final requests = ReceivePort();
  replies.send(requests.sendPort);
  await for (final request in requests) {
    if (request == null || request == 'exit') break;
    if (request == 'ignore') continue;
    replies.send(request == 'wrong' ? 100 : request);
  }
  requests.close();
}

void _dead(SendPort _) {}

void main() {
  const wait = Duration(seconds: 4);
  WorkerChannel<String, String> channel([
    FutureOr<void> Function(SendPort) serve = _echo,
  ]) {
    final link = WorkerChannel<String, String>('test', serve);
    addTearDown(link.abort);
    return link;
  }

  test('handshake, serial replies and orderly shutdown', () async {
    final worker = channel();
    await worker.start();
    final pending = worker.request('first', timeout: wait);
    await expectLater(
      worker.request('ignore', timeout: wait),
      throwsStateError,
    );
    expect(await pending, 'first');
    expect(await worker.request('next', timeout: wait), 'next');
    await worker.close();
    await worker.close();
    await expectLater(worker.request('next', timeout: wait), throwsStateError);
    await expectLater(worker.start(), throwsStateError);
  });

  test('unexpected exit completes both startup and pending requests', () async {
    await expectLater(channel(_dead).start(), throwsStateError);
    final worker = channel();
    await worker.start();
    await expectLater(worker.request('exit', timeout: wait), throwsStateError);
  });

  test(
    'abort during spawn or an outstanding request cannot revive the channel',
    () async {
      final first = channel();
      final starting = first.start();
      first.abort();
      await expectLater(starting, throwsStateError);
      final second = channel();
      await second.start();
      final pending = second.request('ignore', timeout: wait);
      second.abort();
      await expectLater(pending, throwsStateError);
    },
  );

  test(
    'timeout and bad payloads invalidate a worker without swallowing errors',
    () async {
      final worker = channel();
      await worker.start();
      await expectLater(
        worker.request('ignore', timeout: Duration.zero),
        throwsA(isA<TimeoutException>()),
      );
      await expectLater(
        worker.request('next', timeout: wait),
        throwsStateError,
      );
      final other = channel();
      await other.start();
      await expectLater(
        other.request('wrong', timeout: wait),
        throwsA(isA<TypeError>()),
      );
      await expectLater(other.request('next', timeout: wait), throwsStateError);
    },
  );
}
