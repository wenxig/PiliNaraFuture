import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

abstract class FavoriteCollection<R, T, K extends Object>
    extends ListPageModel<R, T> {
  final _pending = <K>{};
  K? identityOf(T item);
  Future<LoadingState<void>> unfavorite(K id);
  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  Future<LoadingState<void>?> remove(T item) async {
    final id = identityOf(item);
    if (id == null || disposed || !_pending.add(id)) return null;
    try {
      final result = await unfavorite(id);
      if (disposed) return null;
      if (result.isSuccess) removeRows((row) => identityOf(row) == id);
      return result;
    } finally {
      _pending.remove(id);
    }
  }
}

Future<void> removeFavorite<T>(
  FavoriteCollection<dynamic, T, Object> model,
  T item,
) async {
  final result = await model.remove(item);
  if (result == null) return;
  if (result.isSuccess) {
    SmartDialog.showToast(tr('favorites.removed'));
  } else {
    result.toast();
  }
}
