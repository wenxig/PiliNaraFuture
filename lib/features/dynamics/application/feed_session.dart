import 'dart:async';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';

String? postId(Object? value) {
  final id = value?.toString();
  return id == null || id.isEmpty || id == '0' ? null : id;
}

sealed class FeedChange {
  const FeedChange();
}

final class Published extends FeedChange {
  const Published(this.item);
  final DynamicItemModel item;
}

final class Removed extends FeedChange {
  const Removed(this.id);
  final String id;
}

final class HiddenAuthor extends FeedChange {
  const HiddenAuthor(this.mid);
  final int mid;
}

final class FeedSession {
  FeedSession({
    required this._current,
    required this._remove,
    required this._detail,
  });
  final bool Function() _current;
  final Future<LoadingState<void>> Function(String) _remove;
  final Future<LoadingState<DynamicItemModel>> Function(String) _detail;

  final _changes = StreamController<FeedChange>.broadcast(sync: true);
  Stream<FeedChange> get changes => _changes.stream;
  bool get current => _current();
  final _temporary = <int>{};
  Set<int> get temporary => Set.unmodifiable(_temporary);
  final _pending = <String>{};
  final _lookups = <String, Object>{};
  static const _cancelled = Failure(null, kind: FailureKind.cancelled);

  void hide(int mid, {required bool temporary}) {
    if (!current || mid <= 0) return;
    if (temporary) _temporary.add(mid);
    _changes.add(HiddenAuthor(mid));
  }

  void allow(int mid) {
    if (current) _temporary.remove(mid);
  }

  Future<LoadingState<void>> remove(String id) async {
    if (!current || postId(id) == null || !_pending.add(id)) return _cancelled;
    try {
      final result = await _remove(id);
      if (!current) return _cancelled;
      if (result.isSuccess) {
        _lookups.remove(id);
        _changes.add(Removed(id));
      }
      return result;
    } finally {
      _pending.remove(id);
    }
  }

  /// Fetch only for an active feed. Do not retain post content in the session.
  Future<void> published(Object? raw) async {
    final id = postId(raw);
    if (id == null || !current || !_changes.hasListener) return;
    final lookup = _lookups[id] = Object();
    try {
      final result = await _detail(id);
      final item = result.dataOrNull;
      if (current &&
          identical(_lookups[id], lookup) &&
          item != null &&
          postId(item.idStr) == id) {
        _changes.add(Published(item));
      }
    } finally {
      if (identical(_lookups[id], lookup)) _lookups.remove(id);
    }
  }
}
