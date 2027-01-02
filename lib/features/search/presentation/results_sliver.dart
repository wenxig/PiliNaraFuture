import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/search/presentation/results.dart';
import 'package:pilinarafuture/presentation/load_view.dart';

/// Each tab owns exactly one response type and one row type. Both grids and
/// lists request another page only as their last visible row is built.
Widget searchResultsSliver<T>({
  required SearchResults<Object?, T> model,
  required Widget Function() loading,
  required Widget Function(int count, T Function(int index) row) rows,
}) => LoadView<List<T>?>.sliver(
  source: model.loadingState,
  builder: (_, state) => switch (state) {
    Loading() => loading(),
    Success(response: final items?) when items.isNotEmpty => rows(
      items.length,
      (index) {
        if (index == items.length - 1) model.onLoadMore();
        return items[index];
      },
    ),
    Success() => HttpError(onReload: model.onReload),
    Failure(:final errMsg) => HttpError(
      errMsg: errMsg,
      onReload: model.onReload,
    ),
  },
);
