import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/observability/performance.dart';

Future<LoadingState<T>> observeLoad<T>(
  Operation operation,
  Future<LoadingState<T>> Function() load,
) => appPerformance.measure(
  operation,
  load,
  classify: (state) => switch (state) {
    Success() => Outcome.success,
    Failure(kind: FailureKind.cancelled) => Outcome.cancelled,
    _ => Outcome.failed,
  },
);
