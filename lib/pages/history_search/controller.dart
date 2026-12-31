import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/history/data/source.dart';
import 'package:pilinarafuture/features/history/presentation/rows.dart';
import 'package:pilinarafuture/features/search/presentation/results.dart';
import 'package:pilinarafuture/models_new/history/data.dart';
import 'package:pilinarafuture/models_new/history/list.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart';

class HistorySearchController
    extends SearchResults<HistoryData, HistoryItemModel>
    with MultiSelectMixin<HistoryItemModel>, DeleteItemMixin, HistoryRows {
  HistorySearchController(this.source, this.confirmDeletion);

  @override
  final HistorySource source;
  @override
  final Future<bool> Function() confirmDeletion;

  @override
  Future<LoadingState<HistoryData>> customGetData() =>
      source.search(page, keyword);

  @override
  List<HistoryItemModel>? getDataList(HistoryData response) => response.list;
}
