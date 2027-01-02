import 'dart:async';

import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/replies/application/pin.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;

ReplyInfo row(int id, {bool pinned = false}) {
  final item = ReplyInfo(id: Int64(id), oid: Int64(2), type: Int64.ONE);
  if (pinned) item.ensureReplyControl().isUpTop = true;
  return item;
}

void main() {
  test('刷新和重复点击都不会置顶错误的行，取消置顶不重排', () async {
    var rows = [row(1, pinned: true), row(2), row(3)];
    final pin = ReplyPin();
    final gate = Completer<LoadingState<void>>();
    final requests = <bool>[];
    Future<LoadingState<void>> send(bool desired) {
      requests.add(desired);
      return gate.future;
    }

    final first = pin.change(rows[1], read: () => rows, send: send);
    expect(await pin.change(rows.last, read: () => rows, send: send), isNull);
    rows = [row(1, pinned: true), row(3), row(2)];
    gate.complete(const Success(null));
    expect(await first, const Success(true));
    expect(rows.map((item) => item.id.toInt()), [2, 1, 3]);
    expect(rows.map((item) => item.replyControl.isUpTop), [true, false, false]);
    expect(
      await pin.change(rows.first, read: () => rows, send: send),
      const Success(false),
    );
    expect(requests, [true, false]);
    expect(rows.map((item) => item.id.toInt()), [2, 1, 3]);
    expect(rows.any((item) => item.replyControl.isUpTop), isFalse);
  });
  test('操作失效或被拒绝时不修改其他行，失败后可以再次提交', () async {
    final pin = ReplyPin();
    final rows = [row(1), row(2)];
    const failure = Failure('rejected');
    expect(
      await pin.change(rows.last, read: () => rows, send: (_) async => failure),
      failure,
    );
    expect(rows.first.id, Int64.ONE);
    final gate = Completer<LoadingState<void>>();
    var current = true;
    final result = pin.change(
      rows.last,
      read: () => current ? rows : null,
      send: (_) => gate.future,
    );
    current = false;
    gate.complete(const Success(null));
    expect(await result, isNull);
    expect(rows.first.id, Int64.ONE);
    expect(
      await pin.change(
        rows.last,
        read: () => rows,
        send: (_) async {
          rows.removeLast();
          return const Success(null);
        },
      ),
      isNull,
    );
    expect(rows.single.replyControl.isUpTop, isFalse);
  });
}
