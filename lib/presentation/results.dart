import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/design/motion/load_transition.dart';
import 'package:pilinarafuture/domain/loading_state.dart';

/// Build inside the caller's signal observer. Loading placeholders and items
/// are both lazy, and null/empty/error share the same retry action.
Widget resultsSliver<T>(
  LoadingState<List<T>?> state, {
  required VoidCallback onReload,
  required Widget Function() loading,
  Widget? Function()? empty,
  required Widget Function(List<T> items) content,
}) => LoadTransition.sliver(
  state: state,
  child: switch (state) {
    Loading() => loading(),
    Success(:final response?) when response.isNotEmpty => content(response),
    Success() => empty?.call() ?? HttpError(onReload: onReload),
    Failure(:final errMsg) => HttpError(errMsg: errMsg, onReload: onReload),
  },
);
