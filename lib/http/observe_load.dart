import 'package:pilinarafuture/http/loading_state.dart';
import 'package:pilinarafuture/observability/performance.dart';

Future<LoadingState<T>> observeLoad<T>(
  Operation operation,
  Future<LoadingState<T>> Function() load,
) => appPerformance.measure(
  operation,
  load,
  classify: (state) => state.isSuccess ? Outcome.success : Outcome.failed,
);
