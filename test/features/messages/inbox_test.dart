import 'dart:async';

import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protobuf/protobuf.dart' show PbMap;

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/messages/data/inbox.dart';
import 'package:pilinarafuture/features/messages/presentation/inbox.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pb.dart';

Session _row(int id, {int seq = 1}) => Session(
  id: SessionId(privateId: PrivateId(talkerUid: Int64(id))),
  sequenceNumber: Int64(seq),
  unread: Unread(number: Int64.ONE),
);

final class _Source implements InboxSource {
  @override
  bool current = true;
  List<Session> values = [_row(10), _row(20)];
  final changes = <Completer<LoadingState<void>>>[];
  Completer<void>? readBarrier;
  final batches = <InboxBulk>[];
  @override
  Future<LoadingState<InboxPage>> load(
    SessionPageType type,
    PbMap<int, Offset>? offsets,
  ) async {
    final pending = values;
    await readBarrier?.future;
    return Success((
      sessions: pending,
      pagination: PaginationParams(hasMore: true),
      menu: const <ThreeDotItem>[],
      outside: const <ThreeDotItem>[],
    ));
  }

  @override
  Future<LoadingState<void>> change(SessionId id, InboxAction action) {
    final result = Completer<LoadingState<void>>();
    changes.add(result);
    return result.future;
  }

  @override
  Future<LoadingState<void>> bulk(
    SessionPageType type,
    InboxBulk action,
  ) async {
    batches.add(action);
    return const Success(null);
  }
}

void main() {
  late InboxController controller;
  late _Source source;
  List<Session> rows() => controller.loadingState.value.data ?? const [];
  List<int> ids() =>
      rows().map((row) => row.id.privateId.talkerUid.toInt()).toList();
  setUp(() async {
    source = _Source();
    controller = InboxController(.SESSION_PAGE_TYPE_HOME, source: source)
      ..start();
    await controller.queryData();
  });
  tearDown(() => controller.dispose());
  test('an old pin cannot move the wrong session after a fetch; duplicates coalesce', () async {
    final work = controller.change(rows().last, .pin);
    source.values = [_row(10), _row(30), _row(20)];
    await controller.onRefresh();
    expect(await controller.change(rows().last, .pin), isNull);
    source.changes.single.complete(const Success(null));
    await work;
    expect(ids(), [20, 10, 30]);
    expect(rows().first.isPinned, isTrue);
    final removal = controller.change(rows()[1], .remove);
    source
      ..values = [_row(30), _row(20), _row(10)]
      ..readBarrier = Completer();
    final read = controller.onRefresh();
    source.changes.last.complete(const Success(null));
    await removal;
    source.readBarrier!.complete();
    await read;
    expect(ids(), [30, 20]);
  });
  test('a late read receipt must not hide a newer message', () async {
    final ack = controller.change(rows().first, .acknowledge);
    source.values = [_row(10, seq: 2), _row(20)];
    await controller.onRefresh();
    source.changes.single.complete(const Success(null));
    await ack;
    expect(rows().first.hasUnread(), isTrue);
    controller.opened(rows().first);
    expect(rows().first.hasUnread(), isFalse);
    expect(rows().last.hasUnread(), isTrue);
    await controller.bulk(.read);
    expect(rows().last.hasUnread(), isFalse);
  });
  test('delete all revokes an in-flight page and old row actions', () async {
    final change = controller.change(rows().last, .mute);
    source.readBarrier = Completer();
    final loading = controller.onRefresh();
    await controller.bulk(.delete);
    source.readBarrier!.complete();
    source.changes.single.complete(const Success(null));
    expect(await change, isNull);
    await loading;
    expect(ids(), isEmpty);
    expect(controller.isEnd, isTrue);
  });
  test(
    'a replaced account cannot write through a menu that is still open',
    () async {
      source.current = false;
      expect(await controller.change(rows().first, .mute), isNull);
      expect(await controller.bulk(.delete), isNull);
      expect(source.batches, isEmpty);
      expect(source.changes, isEmpty);
      expect(ids(), [10, 20]);
    },
  );
}
