import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/replies/application/rows.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;

/// A discussion has one pin. Resolve the row twice because loading or
/// moderation can reorder the list while waiting for the server.
final class ReplyPin {
  bool _pending = false;

  Future<LoadingState<bool>?> change(
    ReplyInfo target, {
    required List<ReplyInfo>? Function() read,
    required Future<LoadingState<void>> Function(bool pinned) send,
  }) async {
    if (_pending) return null;
    final before = read();
    if (before == null) return null;
    final original = replyIndex(before, target);
    if (original < 0) return null;
    final pin = !target.replyControl.isUpTop;
    if (before[original].replyControl.isUpTop == pin) return null;
    _pending = true;
    try {
      final result = await send(pin);
      final rows = read();
      if (rows == null) return null;
      final index = replyIndex(rows, target);
      if (index < 0) return null;
      if (result case final Failure error) return error;
      if (!result.isSuccess) return null;
      if (pin && index != 0) {
        rows.first.ensureReplyControl().isUpTop = false;
        rows.insert(0, rows.removeAt(index));
      }
      rows[pin ? 0 : index].ensureReplyControl().isUpTop = pin;
      return Success(pin);
    } finally {
      _pending = false;
    }
  }
}
