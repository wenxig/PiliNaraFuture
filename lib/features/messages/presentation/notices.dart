import 'dart:async';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/messages/data/notices.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/msg/msg_like/item.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

/// Latest and cumulative likes are distinct sections. A server edit affects
/// the same ID in both, even if a refresh replaced the originating object.
final class NoticeController<T> extends ListPageModel<NoticeBatch<T>, T> {
  NoticeController(this.source);

  final NoticeSource<T> source;
  final latest = <T>[];
  final _recentIds = <int>{};
  final _ids = <int>{};
  final _seen = <NoticeCursor>{};
  final _removed = <int>{};
  final _pending = <int>{};
  final _changes = <int, void Function(T)>{};
  NoticeCursor? _next;
  bool manual = false;
  bool get current => !disposed && source.current;
  List<T> get _rows => loadingState.peek().dataOrNull ?? const [];
  static const _cancelled = Failure(null, kind: FailureKind.cancelled);

  @override
  void initialize() {
    super.initialize();
    unawaited(queryData());
  }

  @override
  Future<LoadingState<NoticeBatch<T>>> customGetData() async {
    if (!current) return _cancelled;
    final result = await source.read(page == 1 ? null : _next);
    return current ? result : _cancelled;
  }

  @override
  Future<void> onRefresh() {
    _changes.clear();
    return super.onRefresh();
  }

  @override
  List<T> getDataList(NoticeBatch<T> response) {
    if (page == 1) {
      _ids.clear();
      _recentIds.clear();
      _seen.clear();
      latest.clear();
      if (response.readThrough case final cursor?) {
        unawaited(source.acknowledge?.call(cursor));
      }
    }
    final next = _next = response.next;
    isEnd = next == null || !_seen.add(next);
    final recent = _unique(response.latest, _recentIds);
    latest.addAll(recent);
    final rows = _unique(response.rows, _ids);
    manual = !isEnd && rows.isEmpty && recent.isEmpty;
    return rows;
  }

  List<T> _unique(List<T> incoming, Set<int> seen) {
    final rows = <T>[];
    for (final item in incoming) {
      final id = source.id(item);
      if (id != null) {
        if (_removed.contains(id) || !seen.add(id)) continue;
        _changes[id]?.call(item);
      }
      rows.add(item);
    }
    return rows;
  }

  @override
  bool get hasFooter => true;

  @override
  bool consumeFilteredPage(NoticeBatch<T> response) => !isEnd;

  @override
  void onPaginationFailure(Failure error) {
    manual = true;
    loadingState.notifyMutation();
  }

  Future<LoadingState<void>> remove(int? id) => _modify(id, source.remove);

  Future<LoadingState<void>> edit(
    int? id,
    Future<LoadingState<void>> Function(int id) save, {
    required void Function(T) change,
  }) => _modify(id, save, change: change);

  Future<LoadingState<void>> _modify(
    int? id,
    Future<LoadingState<void>> Function(int id) save, {
    void Function(T)? change,
  }) async {
    if (id == null || !current || _removed.contains(id) || !_pending.add(id)) {
      return _cancelled;
    }
    try {
      final result = await save(id);
      if (!current) return _cancelled;
      if (!result.isSuccess) return result;
      if (change == null) {
        _removed.add(id);
        _changes.remove(id);
        latest.removeWhere((row) => source.id(row) == id);
        loadingState.peek().dataOrNull?.removeWhere(
          (row) => source.id(row) == id,
        );
        if (!isEnd && latest.isEmpty && _rows.isEmpty) manual = true;
      } else {
        _changes[id] = change;
        for (final row in latest.followedBy(_rows)) {
          if (source.id(row) == id) change(row);
        }
      }
      loadingState.notifyMutation();
      return result;
    } catch (_) {
      return current
          ? Failure(tr('messages.failedAction'), kind: FailureKind.unavailable)
          : _cancelled;
    } finally {
      _pending.remove(id);
    }
  }

  Future<void> onRemove(int? id) async {
    final result = await remove(id);
    if (!current) return;
    if (result.isSuccess) {
      SmartDialog.showToast(tr('messages.remove'));
    } else {
      result.toast();
    }
  }
}

extension LikeNotices on NoticeController<MsgLikeItem> {
  Future<void> onSetNotice(MsgLikeItem item, bool enabled) async {
    final state = enabled ? 1 : 0;
    final result = await edit(
      item.id,
      (id) => Notifications.setNotice(id, state),
      change: (item) => item.noticeState = state,
    );
    if (!current) return;
    if (result.isSuccess) {
      SmartDialog.showToast(
        tr('pages.msg_feed_top.like_me.controller.showtoast_c48405ac'),
      );
    } else {
      result.toast();
    }
  }
}
