import 'package:pilinarafuture/features/chat/application/message.dart';
import 'package:pilinarafuture/features/chat/domain/delta.dart';
import 'package:pilinarafuture/observability/performance.dart';

/// Measure the first visible delta separately from completion, without keeping
/// provider identifiers, request data, streamed text or error descriptions.
Future<Outcome> receiveAnswer(
  ChatMessage response,
  Stream<AiStreamDelta> deltas, {
  required bool Function() current,
}) => appPerformance.measure<Outcome>(Operation.chatResponse, () async {
  final first = appPerformance.begin(Operation.chatFirstDelta);
  var received = false;
  var outcome = Outcome.incomplete;
  try {
    if (!current()) return outcome = Outcome.cancelled;
    await for (final delta in deltas) {
      if (!current()) return outcome = Outcome.cancelled;
      if (delta.reasoningDelta.isEmpty && delta.contentDelta.isEmpty) continue;
      if (!received) {
        received = true;
        first?.end();
      }
      response.accept(
        content: delta.contentDelta,
        reasoning: delta.reasoningDelta,
      );
    }
    if (!current()) return outcome = Outcome.cancelled;
    return received ? Outcome.success : outcome;
  } catch (_) {
    if (!current()) return outcome = Outcome.cancelled;
    outcome = Outcome.failed;
    rethrow;
  } finally {
    if (!received) first?.end(outcome);
  }
}, classify: (outcome) => outcome);
