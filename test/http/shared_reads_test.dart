import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/transport/shared_reads.dart';
import 'package:pilinarafuture/observability/performance.dart';

final class _Session {
  @override
  bool operator ==(Object other) => other is _Session;
  @override
  int get hashCode => 1;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedReads<int, int> pool;
  late _Session session;
  late List<CancelToken> tokens;
  late List<Completer<LoadingState<int>>> jobs;
  Future<LoadingState<int>> start(CancelToken token) {
    final job = Completer<LoadingState<int>>();
    tokens.add(token);
    jobs.add(job);
    return job.future;
  }

  setUp(() {
    pool = SharedReads(parallelism: 1);
    session = _Session();
    tokens = [];
    jobs = [];
  });
  tearDown(appPerformance.clear);

  test('equal accounts never share reads across login sessions', () async {
    final first = pool.read(session, 1, start);
    final second = pool.read(_Session(), 1, start);
    expect(jobs, hasLength(1));
    jobs.first.complete(const Success(2));
    expect((await first).data, 2);
    expect(jobs, hasLength(2));
    jobs.last.complete(const Success(4));
    expect((await second).data, 4);
    final third = pool.read(session, 1, start);
    expect(jobs, hasLength(3));
    jobs.last.complete(const Success(6));
    expect((await third).data, 6);
  });

  test('only the final subscriber cancels the shared operation', () async {
    final a = CancelToken(), b = CancelToken();
    final first = pool.read(session, 1, start, cancelToken: a);
    final second = pool.read(session, 1, start, cancelToken: b);
    expect(jobs, hasLength(1));
    a.cancel();
    expect((await first as Failure).kind, FailureKind.cancelled);
    expect(tokens.single.isCancelled, isFalse);
    b.cancel();
    expect((await second as Failure).kind, FailureKind.cancelled);
    expect(tokens.single.isCancelled, isTrue);
    final fresh = pool.read(session, 1, start);
    jobs.single.complete(const Success(-1));
    await Future<void>.delayed(Duration.zero);
    expect(jobs, hasLength(2));
    final join = pool.read(session, 1, start);
    jobs.last.complete(const Success(3));
    expect((await fresh).data, 3);
    expect((await join).data, 3);
    expect(jobs, hasLength(2));
  });

  test('a cancelled waiter does no work, the rest keep FIFO order', () async {
    appPerformance.start();
    final a = pool.read(session, 1, start);
    final joined = pool.read(session, 1, start);
    final token = CancelToken();
    final b = pool.read(session, 2, start, cancelToken: token);
    final c = pool.read(session, 3, start);
    token.cancel();
    expect((await b as Failure).kind, FailureKind.cancelled);
    expect(
      (await pool.read(session, 4, start, cancelToken: token) as Failure).kind,
      FailureKind.cancelled,
    );
    jobs.first.complete(const Success(2));
    expect((await a).data, 2);
    expect((await joined).data, 2);
    jobs.last.complete(const Success(6));
    expect((await c).data, 6);
    expect(jobs, hasLength(2));
    await appPerformance.stop();
    expect(
      appPerformance.report!.spans.map((s) => (s.operation, s.outcome)),
      unorderedEquals([
        (Operation.sharedRead, Outcome.success),
        (Operation.requestQueue, Outcome.success),
        (Operation.requestQueue, Outcome.cancelled),
      ]),
    );
  });

  test('a synchronous error frees its slot and permits a retry', () async {
    await expectLater(
      pool.read(session, 1, (_) => throw StateError('failed')),
      throwsStateError,
    );
    final retry = pool.read(session, 1, start);
    jobs.single.complete(const Success(42));
    expect((await retry).data, 42);
    expect(() => SharedReads<int, int>(parallelism: 0), throwsArgumentError);
  });
}
