import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

abstract class FavoriteCollection<R, T, K extends Object>
    extends ListPageModel<R, T> {
  final account = activeAccounts.main;
  final _pending = <K>{};
  final _removed = <K>{};

  @override
  Future<void> onRefresh() {
    _removed.clear();
    return super.onRefresh();
  }

  @override
  void applyPage(bool isRefresh, Success<R> response) {
    if (current) super.applyPage(isRefresh, response);
  }

  /// A refresh that *started* after our edit is authoritative. Older reads
  /// and their remaining pages can still contain a removed resource.
  @override
  List<T>? getDataList(R response) {
    final list = entries(response);
    if (_removed.isEmpty || list == null) return list;
    return list.where((row) => !_removed.contains(identityOf(row))).toList();
  }

  List<T>? entries(R response) => super.getDataList(response);

  bool get current => !disposed && identical(activeAccounts.main, account);
  K? identityOf(T item);
  Future<LoadingState<void>> unfavorite(K id);
  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  Future<LoadingState<void>?> remove(T item) async {
    final id = identityOf(item);
    if (id == null || !current || !_pending.add(id)) return null;
    try {
      final result = await unfavorite(id);
      if (!current) return null;
      if (result.isSuccess) {
        _removed.add(id);
        removeRows((row) => identityOf(row) == id);
      }
      return result;
    } finally {
      _pending.remove(id);
    }
  }
}

Future<void> removeFavorite<T>(
  FavoriteCollection<dynamic, T, Object> model,
  T item, {
  String? message,
}) async {
  final result = await model.remove(item);
  if (result == null) return;
  if (result.isSuccess) {
    SmartDialog.showToast(message ?? tr('favorites.removed'));
  } else {
    result.toast();
  }
}
