import 'dart:async';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/presentation/profile_listener.dart';
import 'package:pilinarafuture/features/dynamics/application/feed_rows.dart';
import 'package:pilinarafuture/features/dynamics/application/feed_session.dart';
import 'package:pilinarafuture/features/dynamics/data/feed_session.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/dynamic/dynamics_type.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

class DynamicsTabController
    extends ListPageModel<DynamicsDataModel, DynamicItemModel>
    with ProfileBinding {
  DynamicsTabController({
    required this.dynamicsType,
    required this.onFeedRead,
    required this._author,
  });
  final void Function() onFeedRead;
  final int Function() _author;
  final DynamicsTabType dynamicsType;
  final _rows = FeedRows();
  final _offsets = <String>{};
  String? offset;
  late FeedSession _session;
  StreamSubscription<FeedChange>? _events;

  void _attach() {
    _events?.cancel();
    _session = activeFeed;
    _events = _session.changes.listen(_changed);
  }

  @override
  void initialize() {
    super.initialize();
    _attach();
    queryData();
  }

  @override
  void release() {
    _events?.cancel();
    super.release();
  }

  void _changed(FeedChange change) {
    if (disposed || !_session.current) return;
    if (change is Published && dynamicsType != DynamicsTabType.all) return;
    if (change is HiddenAuthor && dynamicsType == DynamicsTabType.up) return;
    final current = loadingState.peek().dataOrNull;
    final rows = current ?? <DynamicItemModel>[];
    if (!_rows.apply(change, rows)) return;
    if (current == null) {
      loadingState.value = Success(rows);
    } else {
      loadingState.notifyMutation();
    }
  }

  @override
  Future<void> onRefresh() {
    if (dynamicsType == DynamicsTabType.all) onFeedRead();
    return super.onRefresh();
  }

  @override
  Future<LoadingState<DynamicsDataModel>> customGetData() async {
    if (page == 1) {
      _offsets.clear();
      offset = null;
      _rows.begin();
    }
    final session = _session;
    if (!session.current) {
      return const Failure(null, kind: FailureKind.cancelled);
    }
    final response = await DynamicsHttp.followDynamic(
      offset: offset,
      type: dynamicsType,
      hostMid: _author(),
      tempBannedList: session.temporary,
    );
    return session.current
        ? response
        : const Failure(null, kind: FailureKind.cancelled);
  }

  @override
  List<DynamicItemModel> getDataList(DynamicsDataModel response) {
    offset = response.offset;
    final next = offset;
    isEnd =
        response.hasMore == false ||
        next == null ||
        next.isEmpty ||
        !_offsets.add(next);
    return _rows.merge(response.items, refresh: page == 1);
  }

  @override
  bool handleError(String? errMsg) =>
      _rows.hasPublished && loadingState.peek().isSuccess;

  Future<void> onRemove(Object raw) async {
    final id = postId(raw);
    if (id == null || disposed) return;
    final session = _session;
    final res = await session.remove(id);
    if (!session.current || disposed) return;
    if (res.isSuccess) {
      SmartDialog.showToast(
        tr('pages.dynamics_tab.controller.showtoast_5223f91b'),
      );
    } else {
      res.toast();
    }
  }

  @override
  Future<void> onReload() {
    scrollController.jumpToTop();
    return super.onReload();
  }

  void onBlock(DynamicItemModel item) {
    if (dynamicsType == DynamicsTabType.up) return;
    final id = postId(item.idStr);
    removeRows(
      (row) => identical(row, item) || (id != null && postId(row.idStr) == id),
    );
  }

  void updateItem(DynamicItemModel old, DynamicItemModel updated) {
    final rows = loadingState.peek().dataOrNull;
    if (disposed ||
        rows == null ||
        postId(old.idStr) != postId(updated.idStr)) {
      return;
    }
    final index = FeedRows.index(rows, old);
    if (index < 0) return;
    rows[index] = updated;
    loadingState.notifyMutation();
  }

  void onUnfold(DynamicItemModel item) {
    final rows = loadingState.peek().dataOrNull;
    if (!disposed && rows != null && FeedRows.unfold(rows, item)) {
      loadingState.notifyMutation();
    }
  }

  @override
  void onChangeAccount(bool isLogin) {
    _attach();
    onReload();
  }
}
