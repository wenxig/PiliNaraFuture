import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/pages/common/common_data_controller.dart';
import 'package:pilinarafuture/pages/common/common_list_controller.dart';

final class _List extends CommonListController<List<int>, int> {
  final reads = <Completer<LoadingState<List<int>>>>[];
  @override
  Future<LoadingState<List<int>>> customGetData() {
    final read = Completer<LoadingState<List<int>>>();
    reads.add(read);
    return read.future;
  }
}

final class _Detail extends CommonDataController<int, int> {
  int calls = 0;
  @override
  Future<LoadingState<int>> customGetData() async {
    if (++calls == 1) throw const FormatException('sensitive input');
    return const Success(42);
  }
}

void main() {
  test(
    'duplicate pagination joins one request and appends to a copy',
    () async {
      final controller = _List();
      addTearDown(controller.onClose);
      const first = [1];
      final start = controller.onRefresh();
      controller.reads.single.complete(const Success(first));
      await start;

      final next = controller.onLoadMore();
      expect(controller.onLoadMore(), same(next));
      expect(controller.reads, hasLength(2));
      controller.reads.last.complete(const Success([2]));
      await next;
      expect(first, [1]);
      expect(controller.loadingState.value.data, [1, 2]);
      expect(controller.page, 3);

      final end = controller.onLoadMore();
      controller.reads.last.complete(const Success([]));
      await end;
      await controller.onLoadMore();
      expect(controller.reads, hasLength(3));
      expect(controller.isEnd, isTrue);
    },
  );

  test(
    'refresh supersedes old pages even if they ignore cancellation',
    () async {
      final controller = _List();
      addTearDown(controller.onClose);
      final start = controller.onRefresh();
      controller.reads.single.complete(const Success([1]));
      await start;
      final page = controller.onLoadMore();
      final pending = controller.reads.last;
      final token = controller.pageRead.token!;
      final refresh = controller.onRefresh();
      expect(token.isCancelled, isTrue);
      controller.reads.last.complete(const Success([9]));
      await refresh;
      pending.complete(const Success([2, 3]));
      await page;
      expect(controller.loadingState.value.data, [9]);
      expect(controller.page, 2);
      expect(controller.isLoading, isFalse);
    },
  );

  test(
    'a detached page ignores success and cannot start another read',
    () async {
      final controller = _List();
      final pending = controller.onRefresh();
      controller.onClose();
      controller.reads.single.complete(const Success([1]));
      await pending;
      await controller.queryData();
      expect(controller.loadingState.value, isA<Loading>());
      expect(controller.reads, hasLength(1));
      expect(controller.isLoading, isFalse);
    },
  );

  test('details sanitize malformed responses and allow retry', () async {
    final controller = _Detail();
    addTearDown(controller.onClose);
    await controller.onRefresh();
    final failure = controller.loadingState.value as Failure;
    expect(failure.kind, FailureKind.malformed);
    expect(failure.toString(), isNot(contains('sensitive')));
    expect(controller.isLoading, isFalse);
    await controller.onReload();
    expect(controller.loadingState.value.data, 42);
  });

  test('stale completions cannot release a newer slot or its token', () async {
    final slot = RequestSlot();
    final slow = Completer<void>();
    final fresh = Completer<void>();
    late ReadAttempt stale;
    final pending = slot.run((attempt) {
      stale = attempt;
      return slow.future;
    });
    final next = slot.run((_) => fresh.future, replace: true);
    slow.complete();
    await pending;
    expect(stale.current, isFalse);
    expect(stale.token.isCancelled, isTrue);
    expect(slot.busy, isTrue);
    expect(slot.token!.isCancelled, isFalse);
    fresh.complete();
    await next;
    expect(slot.busy, isFalse);
    await expectLater(
      slot.run((_) => throw StateError('sync')),
      throwsStateError,
    );
    expect(slot.busy, isFalse);
    slot.close();
  });
}
