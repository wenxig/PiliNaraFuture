import 'dart:async';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/history/application/session.dart';
import 'package:pilinarafuture/features/history/data/source.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/history/data.dart';
import 'package:pilinarafuture/models_new/history/list.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

Future<bool> confirmHistoryDeletion(BuildContext context) => showConfirmDialog(
  context: context,
  title: Text(tr('pages.history.controller.text_f56c6c82')),
  content: Text(tr('pages.history.controller.text_86569071')),
);

mixin HistoryRows
    on
        ListPageModel<HistoryData, HistoryItemModel>,
        DeleteItemMixin<HistoryData, HistoryItemModel> {
  HistorySource get source;
  Future<bool> Function() get confirmDeletion;
  StreamSubscription<Set<String>?>? _subscription;
  bool _deleting = false;

  @override
  void initialize() {
    super.initialize();
    _subscription = source.session.deletions.listen(_apply);
  }

  void _apply(Set<String>? keys) {
    if (disposed) return;
    if (keys == null) {
      pageRead.invalidate();
      isEnd = true;
      loadingState.value = const Success(null);
      handleSelect();
      return;
    }
    final interrupted = isLoading;
    if (interrupted) pageRead.invalidate();
    final rows = loadingState.peek().dataOrNull;
    if (rows != null) {
      final original = rows.length;
      rows.removeWhere((row) => keys.contains(historyKey(row)));
      if (rows.length != original) {
        reconcileSelection();
        loadingState.notifyMutation();
        if (rows.isEmpty && !isEnd) {
          onReload();
          return;
        }
      }
    }
    if (interrupted) {
      if (page == 1) {
        onRefresh();
      } else {
        onLoadMore();
      }
    }
  }

  Future<void> deleteHistory(
    Iterable<HistoryItemModel> items, {
    bool confirm = false,
    bool loading = true,
  }) async {
    final snapshot = items.toList(growable: false);
    if (_deleting || snapshot.isEmpty || disposed) return;
    _deleting = true;
    try {
      if (confirm && (!await confirmDeletion() || disposed)) return;
      if (loading) {
        SmartDialog.showLoading(
          msg: tr('pages.history.controller.msg_7af78bc8'),
        );
      }
      final result = await source.session.delete(snapshot).whenComplete(() {
        if (loading) SmartDialog.dismiss();
      });
      if (disposed) return;
      if (result.isSuccess) {
        SmartDialog.showToast(
          tr('pages.history.controller.showtoast_077a6d37'),
        );
      } else {
        result.toast();
      }
    } finally {
      _deleting = false;
    }
  }

  @override
  Future<void> onRemove() => deleteHistory(allChecked, confirm: true);

  @override
  void release() {
    _subscription?.cancel();
    super.release();
  }
}
