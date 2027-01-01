import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/domain/in_flight.dart';
import 'package:pilinarafuture/domain/loading_state.dart';

/// The user action and the result belong to the sender metadata that was
/// tapped, even if the decoder has already switched to a different part.
final class DanmakuReactions {
  DanmakuReactions({
    required this.account,
    required this.like,
    required this.recall,
    required this.feedback,
  });
  final int? Function() account;
  final Future<LoadingState<void>> Function({
    required bool isLike,
    required int cid,
    required int id,
  })
  like;
  final Future<LoadingState<void>> Function({required int cid, required int id})
  recall;
  final void Function(LoadingState<void>, bool? liked) feedback;
  final _pending = InFlight<(VideoDanmaku, bool), bool>();
  bool _current(VideoDanmaku item) =>
      account() == item.account && !item.recalled;

  Future<bool> toggle(VideoDanmaku item) =>
      _pending.run((item, false), () async {
        if (!_current(item)) return false;
        final wanted = !item.isLike;
        final result = await _send(
          () => like(isLike: wanted, cid: item.cid, id: item.id),
        );
        if (!_current(item)) return false;
        final confirmed = switch (result) {
          Success() => wanted,
          Failure(code: 65006) => true,
          Failure(code: 65004) => false,
          _ => null,
        };
        if (confirmed != null) {
          // The initial stats may have landed while this write was in flight.
          final delta = !result.isSuccess || confirmed == item.isLike
              ? 0
              : (confirmed ? 1 : -1);
          item.setLike(confirmed, item.like + delta);
        }
        feedback(result, wanted);
        return confirmed != null;
      });

  Future<bool> remove(VideoDanmaku item) =>
      _pending.run((item, true), () async {
        if (!_current(item)) return false;
        final result = await _send(() => recall(cid: item.cid, id: item.id));
        if (!_current(item)) return false;
        if (result.isSuccess) item.markRecalled();
        feedback(result, null);
        return result.isSuccess;
      });

  Future<LoadingState<void>> _send(
    Future<LoadingState<void>> Function() command,
  ) async {
    try {
      return await command();
    } catch (_) {
      return const Failure(null, kind: FailureKind.network);
    }
  }
}
