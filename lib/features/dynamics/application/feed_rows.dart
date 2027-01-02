import 'package:pilinarafuture/features/dynamics/application/feed_session.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';

/// Track edits made since a refresh began. Never let a delayed page reinsert
/// a confirmed deletion or lose a newer publication.
final class FeedRows {
  final _published = <String, DynamicItemModel>{};
  final _deleted = <String>{};
  final _hidden = <int>{};

  void begin() {
    _published.clear();
    _deleted.clear();
    _hidden.clear();
  }

  bool get hasPublished => _published.isNotEmpty;

  bool apply(FeedChange change, List<DynamicItemModel> rows) {
    final before = rows.length;
    switch (change) {
      case Published(:final item):
        final id = postId(item.idStr);
        if (id == null || _deleted.contains(id)) return false;
        _published.remove(id);
        _published[id] = item;
        rows
          ..removeWhere((row) => postId(row.idStr) == id)
          ..insert(0, item);
        return true;
      case Removed(:final id):
        _published.remove(id);
        _deleted.add(id);
        rows.removeWhere((row) => postId(row.idStr) == id);
      case HiddenAuthor(:final mid):
        _hidden.add(mid);
        _published.removeWhere(
          (_, item) => item.modules.moduleAuthor?.mid == mid,
        );
        rows.removeWhere((row) => row.modules.moduleAuthor?.mid == mid);
    }
    return before != rows.length;
  }

  List<DynamicItemModel> merge(
    List<DynamicItemModel>? page, {
    required bool refresh,
  }) {
    if (_deleted.isEmpty && _published.isEmpty && _hidden.isEmpty) {
      return page ?? [];
    }
    return [
      if (refresh) ..._published.values.toList().reversed,
      for (final item in page ?? const <DynamicItemModel>[])
        if (!_deleted.contains(postId(item.idStr)) &&
            !_published.containsKey(postId(item.idStr)) &&
            !_hidden.contains(item.modules.moduleAuthor?.mid))
          item,
    ];
  }

  static int index(List<DynamicItemModel> rows, DynamicItemModel item) {
    final id = postId(item.idStr);
    return rows.indexWhere(
      (row) => identical(row, item) || (id != null && postId(row.idStr) == id),
    );
  }

  static bool unfold(List<DynamicItemModel> rows, DynamicItemModel item) {
    final start = index(rows, item);
    if (start < 0) return false;
    final parent = rows[start];
    final ids = parent.modules.moduleFold?.ids?.toSet();
    if (ids == null || ids.isEmpty) return false;
    for (var i = start + 1; i < rows.length && ids.isNotEmpty; i++) {
      final row = rows[i];
      if (ids.remove(postId(row.idStr))) row.visible = true;
    }
    parent.modules.moduleFold = null;
    return true;
  }
}
