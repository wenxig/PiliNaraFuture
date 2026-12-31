import 'package:pilinarafuture/features/replies/application/visibility.dart';
import 'package:pilinarafuture/http/reply.dart';
import 'package:pilinarafuture/models/common/reply/reply_sort_type.dart';
import 'package:pilinarafuture/observability/performance.dart';

Future<VisibilityEvidence> verifyReply({
  required bool Function() current,
  required int oid,
  required int type,
  required int id,
  required int root,
}) {
  final probe = ReplyVisibility(
    current: current,
    listed: () async {
      final result = await ReplyHttp.replyList(
        isLogin: false,
        oid: oid,
        nextOffset: '',
        type: type,
        sort: ReplySortType.time.index,
        page: 1,
      );
      return result.mapSuccess(
        (data) => data.replies?.any((row) => row.rpid == id) ?? false,
      );
    },
    thread: (parent, page, signedIn) async {
      final result = await ReplyHttp.replyReplyList(
        isLogin: signedIn,
        oid: oid,
        root: parent,
        pageNum: page,
        type: type,
      );
      return result.mapSuccess((data) {
        final info = data.page;
        final size = info?.size ?? 0;
        final count = info?.count ?? 0;
        return (
          root: data.root?.rpid,
          ids: [
            for (final item in data.replies ?? const [])
              if (item.rpid case final int value) value,
          ],
          last:
              info?.num == page &&
              size > 0 &&
              count > 0 &&
              page * size >= count,
        );
      });
    },
  );
  return appPerformance.measure(
    Operation.replyVisibility,
    () => probe.check(root: root, id: id),
    classify: (evidence) => switch (evidence) {
      .inconclusive => .failed,
      .cancelled => .cancelled,
      _ => .success,
    },
  );
}
