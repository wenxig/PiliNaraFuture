import 'package:pilinarafuture/domain/loading_state.dart';

typedef PostReceipt = ({Object? id, Failure? commentFailure});

/// A repost and an optional comment are two separate writes. Never submit the
/// second one when the first failed, or offer to repost a confirmed message.
Future<LoadingState<PostReceipt>> submitPost({
  required bool Function() current,
  required Future<LoadingState<Object?>> Function() send,
  Future<LoadingState<void>> Function()? comment,
}) async {
  if (!current()) return const Failure(null, kind: FailureKind.cancelled);
  final result = await send();
  switch (result) {
    case Failure():
      return result;
    case Loading():
      return LoadingState<PostReceipt>.loading();
    case Success(:final response):
      Failure? failed;
      if (comment != null && current()) {
        try {
          final reply = await comment();
          if (reply case Failure()) failed = reply;
        } catch (_) {
          failed = const Failure(null, kind: FailureKind.unavailable);
        }
      }
      return Success((id: response, commentFailure: failed));
  }
}
