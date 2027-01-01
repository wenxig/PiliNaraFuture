import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/msg.dart';
import 'package:pilinarafuture/models_new/msg/msg_at/item.dart';
import 'package:pilinarafuture/models_new/msg/msg_like/item.dart';
import 'package:pilinarafuture/models_new/msg/msg_reply/item.dart';
import 'package:pilinarafuture/models_new/msg/msg_sys/data.dart';

typedef NoticeCursor = ({int? id, int? time});

final class NoticeBatch<T> {
  const NoticeBatch({
    required this.rows,
    this.latest = const [],
    this.next,
    this.readThrough,
  });

  final List<T> rows;
  final List<T> latest;
  final NoticeCursor? next;
  final int? readThrough;
}

typedef NoticeRead<T> = Future<LoadingState<NoticeBatch<T>>> Function(
  NoticeCursor? cursor,
);

final class NoticeSource<T> {
  NoticeSource({
    required this.id,
    required this.read,
    required this.remove,
    this.acknowledge,
  });

  final _owner = activeAccounts.captureMain();
  bool get current => _owner.current;
  final int? Function(T) id;
  final NoticeRead<T> read;
  final Future<LoadingState<void>> Function(int) remove;
  final Future<LoadingState<void>> Function(int)? acknowledge;
}

abstract final class Notifications {
  static NoticeCursor? _next(bool? done, int? id, int? time) =>
      done == true || (id == null && time == null)
      ? null
      : (id: id, time: time);

  static NoticeSource<MsgAtItem> mentions() => NoticeSource(
    id: (item) => item.id,
    remove: (id) => MsgHttp.delMsgfeed(2, id),
    read: (cursor) async {
      final result = await MsgHttp.msgFeedAtMe(
        cursor: cursor?.id,
        cursorTime: cursor?.time,
      );
      return result.mapSuccess((value) {
        final next = value.cursor;
        return NoticeBatch(
          rows: value.items ?? const [],
          next: _next(next?.isEnd, next?.id, next?.time),
        );
      });
    },
  );

  static NoticeSource<MsgReplyItem> replies() => NoticeSource(
    id: (item) => item.id,
    remove: (id) => MsgHttp.delMsgfeed(1, id),
    read: (cursor) async {
      final result = await MsgHttp.msgFeedReplyMe(
        cursor: cursor?.id,
        cursorTime: cursor?.time,
      );
      return result.mapSuccess((value) {
        final next = value.cursor;
        return NoticeBatch(
          rows: value.items ?? const [],
          next: _next(next?.isEnd, next?.id, next?.time),
        );
      });
    },
  );

  static NoticeSource<MsgLikeItem> likes() => NoticeSource(
    id: (item) => item.id,
    remove: (id) => MsgHttp.delMsgfeed(0, id),
    read: (cursor) async {
      final result = await MsgHttp.msgFeedLikeMe(
        cursor: cursor?.id,
        cursorTime: cursor?.time,
      );
      return result.mapSuccess((value) {
        final next = value.total?.cursor;
        return NoticeBatch(
          latest: value.latest?.items ?? const [],
          rows: value.total?.items ?? const [],
          next: _next(next?.isEnd, next?.id, next?.time),
        );
      });
    },
  );

  static NoticeSource<MsgSysItem> system() => NoticeSource(
    id: (item) => item.id,
    remove: MsgHttp.delSysMsg,
    acknowledge: MsgHttp.msgSysUpdateCursor,
    read: (cursor) async {
      final result = await MsgHttp.msgFeedNotify(cursor: cursor?.id);
      return result.mapSuccess(
        (value) => NoticeBatch(
          rows: value ?? const [],
          next: _next(false, value?.lastOrNull?.cursor, null),
          readThrough: value?.firstOrNull?.cursor,
        ),
      );
    },
  );

  static Future<LoadingState<void>> setNotice(int id, int state) =>
      MsgHttp.msgSetNotice(id: id, noticeState: state);
}
