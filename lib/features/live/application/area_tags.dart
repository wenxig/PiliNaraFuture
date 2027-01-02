import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/models_new/live/live_area_list/area_item.dart';
import 'package:pilinarafuture/state/signals.dart';

/// The feed and favorites endpoints may use an int and a string for the
/// same tag, or omit its parent. The save contract accepts area IDs only.
String? areaTagId(AreaItem item) {
  final id = item.id?.toString();
  return id == null || id.isEmpty ? null : id;
}

final class AreaOrder {
  factory AreaOrder(Iterable<AreaItem> rows) {
    final byId = <String, AreaItem>{};
    for (final item in rows) {
      final id = areaTagId(item);
      if (id != null) byId.putIfAbsent(id, () => item);
    }
    return AreaOrder._(
      List.unmodifiable(byId.values),
      Set.unmodifiable(byId.keys),
    );
  }
  AreaOrder._(this.items, this._ids);
  final List<AreaItem> items;
  final Set<String> _ids;
  bool contains(AreaItem item) => _ids.contains(areaTagId(item));
  String get ids => _ids.join(',');
}

typedef FetchTags = Future<LoadingState<List<AreaItem>>> Function(CancelToken);
typedef SaveTags = Future<LoadingState<void>> Function(String);

/// One editor per continuous sign-in. A refresh arriving during editing
/// must neither erase a draft nor allow a second save of the same order.
final class AreaTags {
  AreaTags({
    required bool Function() current,
    required this._read,
    required this._write,
  }) : _owner = current;
  final bool Function() _owner;
  final FetchTags _read;
  final SaveTags _write;
  final _reads = RequestSlot();
  final order = signal(LoadingState<AreaOrder>.loading());
  final _editing = signal(false);
  final _saving = signal(false);
  bool _closed = false;
  bool get _active => !_closed && _owner();
  bool get editing => _editing.value;
  bool get saving => _saving.value;
  bool get canChange => _active && !saving && order.value.isSuccess;

  Future<void> refresh() {
    if (!_active || editing || saving) return Future.value();
    return _reads.run((attempt) async {
      if (order.peek() is Failure) {
        order.value = LoadingState<AreaOrder>.loading();
      }
      final result = await _read(attempt.token);
      if (!attempt.current || !_active) return;
      if (result case Success(:final response)) {
        order.value = Success(AreaOrder(response));
      } else if (result is Failure && !order.peek().isSuccess) {
        order.value = result;
      }
    }, replace: true);
  }

  void edit() {
    if (!canChange) return;
    _reads.invalidate();
    _editing.value = true;
  }

  void toggle(AreaItem item) {
    final id = areaTagId(item);
    if (!canChange || !editing || id == null) return;
    final before = order.peek().data;
    if (id == '0' && !before.contains(item)) return;
    order.value = Success(
      AreaOrder(
        before.contains(item)
            ? before.items.where((row) => areaTagId(row) != id)
            : [...before.items, item],
      ),
    );
  }

  void move(AreaItem dragged, AreaItem anchor) {
    if (!canChange || !editing) return;
    final rows = order.peek().data.items;
    final from = rows.indexWhere((row) => identical(dragged, row));
    final to = rows.indexWhere((row) => identical(anchor, row));
    if (from < 0 || to < 0 || from == to) return;
    final updated = rows.toList();
    updated.insert(to, updated.removeAt(from));
    order.value = Success(AreaOrder(updated));
  }

  Future<LoadingState<void>?> save() async {
    if (!canChange || !editing) return null;
    final snapshot = order.peek().data;
    _saving.value = true;
    try {
      final result = await _write(snapshot.ids);
      if (!_active) return null;
      if (result.isSuccess) _editing.value = false;
      return result;
    } on Failure catch (error) {
      return _active ? error : null;
    } finally {
      if (!_closed) _saving.value = false;
    }
  }

  void close() {
    _closed = true;
    _reads.close();
  }
}
