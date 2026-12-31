import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/favorites/presentation/watch_status.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/models_new/fav/fav_pgc/data.dart';
import 'package:pilinarafuture/models_new/fav/fav_pgc/list.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

typedef ChangeFollow = Future<LoadingState<String>> Function({
  required List<int> seasons,
  required WatchStatus? destination,
});

Future<LoadingState<String>> _send({
  required List<int> seasons,
  required WatchStatus? destination,
}) => destination == null
    ? VideoHttp.pgcDel(seasonId: seasons.single)
    : VideoHttp.pgcUpdate(
        seasonId: seasons.join(','),
        status: destination.code,
      );

/// Changes belong to a single page and one media category. Only an
/// acknowledged transition is broadcast to its mounted tabs.
final class WatchList {
  WatchList(this.target, {required this.pages, ChangeFollow send = _send})
    : _sendChange = send;
  final FollowTarget target;
  final Iterable<FavPgcController> Function() pages;
  final ChangeFollow _sendChange;
  final _account = activeAccounts.main;
  final _pending = <int>{};
  bool get current => identical(activeAccounts.main, _account);

  Future<LoadingState<String>?> move(
    FavPgcController origin,
    Iterable<FavPgcItemModel> input,
    WatchStatus? destination,
  ) async {
    if (!current || origin.disposed || destination == origin.status) {
      return null;
    }
    final rows = {
      for (final item in input) ?item.seasonId: item,
    };
    if (rows.isEmpty || rows.keys.any(_pending.contains)) return null;
    if (destination == null && rows.length != 1) return null;
    _pending.addAll(rows.keys);
    try {
      final result = await _sendChange(
        seasons: List.unmodifiable(rows.keys),
        destination: destination,
      );
      if (!current || origin.disposed) return null;
      if (result.isSuccess) {
        for (final page in pages()) {
          if (!page.disposed) page._accept(rows, destination);
        }
      }
      return result;
    } finally {
      _pending.removeAll(rows.keys);
    }
  }
}

class FavPgcController extends ListPageModel<FavPgcData, FavPgcItemModel>
    with MultiSelectMixin<FavPgcItemModel> {
  FavPgcController(this.shelf, this.status);
  final WatchList shelf;
  final WatchStatus status;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  List<FavPgcItemModel> get list => loadingState.value.dataOrNull ?? const [];

  /// Retain the latest edits while an older read is pending. A subsequent
  /// refresh is authoritative. Later pages cannot reintroduce a moved row.
  final _arrivals = <int, FavPgcItemModel>{};
  final _departures = <int>{};

  @override
  Future<LoadingState<FavPgcData>> customGetData() async {
    if (!shelf.current) return const Failure(null, kind: FailureKind.cancelled);
    if (page == 1) {
      _arrivals.clear();
      _departures.clear();
    }
    final result = await FavHttp.favPgc(
      type: shelf.target.code,
      followStatus: status.code,
      pn: page,
    );
    return shelf.current
        ? result
        : const Failure(null, kind: FailureKind.cancelled);
  }

  @override
  List<FavPgcItemModel> getDataList(FavPgcData response) {
    final seen = <int>{..._departures};
    if (page > 1) seen.addAll(list.map((item) => item.seasonId).nonNulls);
    final incoming = response.list ?? const <FavPgcItemModel>[];
    if (incoming.isEmpty) isEnd = true;
    final rows = <FavPgcItemModel>[
      if (page == 1) ..._arrivals.values,
    ];
    seen.addAll(_arrivals.keys);
    for (final item in incoming) {
      if (item.seasonId == null || seen.add(item.seasonId!)) rows.add(item);
    }
    return rows;
  }

  @override
  Future<void> onRefresh() async {
    await super.onRefresh();
    if (!disposed) reconcileSelection();
  }

  void _accept(Map<int, FavPgcItemModel> items, WatchStatus? destination) {
    final current = loadingState.peek();
    final arrived = destination == status;
    if (arrived) {
      _departures.removeAll(items.keys);
      final earlier = Map.of(_arrivals)
        ..removeWhere((id, _) => items.containsKey(id));
      _arrivals
        ..clear()
        ..addAll(items)
        ..addAll(earlier);
    } else {
      _departures.addAll(items.keys);
      _arrivals.removeWhere((key, _) => items.containsKey(key));
    }
    if (!current.isSuccess) return;
    final before = current.data ?? const <FavPgcItemModel>[];
    final retained = before
        .where((row) => !items.containsKey(row.seasonId))
        .toList();
    if (!arrived && retained.length == before.length) return;
    loadingState.value = Success([if (arrived) ...items.values, ...retained]);
    reconcileSelection();
    if (!arrived && retained.isEmpty && !isEnd && !isLoading) onReload();
  }

  Future<void> change(
    Iterable<FavPgcItemModel> items,
    WatchStatus? destination,
  ) async {
    final result = await shelf.move(this, items, destination);
    if (result case Success(:final response)) {
      SmartDialog.showToast(response);
    } else {
      result?.toast();
    }
  }
}
