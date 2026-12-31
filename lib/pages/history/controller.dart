import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/history/data/source.dart';
import 'package:pilinarafuture/features/history/presentation/rows.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/history/data.dart';
import 'package:pilinarafuture/models_new/history/list.dart';
import 'package:pilinarafuture/models_new/history/tab.dart';
import 'package:pilinarafuture/pages/common/multi_select/multi_select_controller.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

class HistoryController
    extends SelectionPageModel<HistoryData, HistoryItemModel>
    with HistoryRows {
  HistoryController(
    this.source,
    this.type,
    this.confirmDeletion, {
    this.onTabs,
  });

  @override
  final HistorySource source;
  @override
  final Future<bool> Function() confirmDeletion;
  final String type;
  final void Function(List<HistoryTab>)? onTabs;
  int? _max;
  int? _viewAt;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  Future<void> onRefresh() {
    _max = null;
    _viewAt = null;
    return super.onRefresh();
  }

  @override
  List<HistoryItemModel>? getDataList(HistoryData response) {
    final last = response.list?.lastOrNull;
    isEnd = last == null;
    _max = last?.history.oid;
    _viewAt = last?.viewAt;
    if (response.tab case final tabs? when page == 1) onTabs?.call(tabs);
    return response.list;
  }

  void onDelViewedHistory() {
    final viewed = list.where((e) => e.progress == -1);
    if (viewed.isEmpty) {
      SmartDialog.showToast(tr('pages.history.controller.showtoast_f097a02d'));
      return;
    }
    deleteHistory(viewed);
  }

  @override
  Future<LoadingState<HistoryData>> customGetData() =>
      source.browse(type, _max, _viewAt);

  @override
  Future<void> onReload() {
    scrollController.jumpToTop();
    return super.onReload();
  }
}
