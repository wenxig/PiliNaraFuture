import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/domain/folder.dart';
import 'package:pilinarafuture/models_new/fav/fav_folder/list.dart';

abstract interface class AssignmentSource {
  bool get current;
  Future<LoadingState<List<FavFolderInfo>>> folders();
  Future<LoadingState<void>> update({
    required List<int> add,
    required List<int> remove,
  });
  Future<LoadingState<void>> removeAll();
}

/// Per sheet. Server DTOs are snapshots. A cancelled edit changes neither
/// the shared DTO nor the next sheet, including the displayed item count.
final class FolderSelection {
  FolderSelection(Iterable<FavFolderInfo> folders) {
    final ids = <int>{};
    for (final f in folders) {
      if (!ids.add(f.id)) continue;
      _folders.add(f);
      if (f.favState == 1) {
        _initial.add(f.id);
        _checked.add(f.id);
      }
    }
  }
  final _folders = <FavFolderInfo>[];
  final _initial = <int>{};
  final _checked = <int>{};
  bool _locked = false;
  int get length => _folders.length;
  FavFolderInfo operator [](int index) => _folders[index];
  bool get saved => _checked.isNotEmpty;
  bool selected(int id) => _checked.contains(id);
  int count(FavFolderInfo f) =>
      (f.mediaCount +
              (selected(f.id) ? 1 : 0) -
              (_initial.contains(f.id) ? 1 : 0))
          .clamp(0, 1 << 31);
  bool full(FavFolderInfo f) =>
      !selected(f.id) && FolderAccess(f.attr).isFull(count(f));

  void toggle(FavFolderInfo f) {
    if (_locked || full(f)) return;
    if (!_checked.remove(f.id)) _checked.add(f.id);
  }

  void created(FavFolderInfo f) {
    if (_locked) return;
    if (!_folders.any((e) => e.id == f.id)) {
      _folders.insert(_folders.isEmpty ? 0 : 1, f);
    }
    _checked.add(f.id);
  }

  List<int> get added => [
    for (final f in _folders)
      if (selected(f.id) && !_initial.contains(f.id)) f.id,
  ];
  List<int> get removed => [
    for (final f in _folders)
      if (!selected(f.id) && _initial.contains(f.id)) f.id,
  ];
}

/// Single acknowledgement point for quick actions and manual selection.
/// An obsolete resource or account can never paint an update on its successor.
final class FavoriteAssignment {
  FavoriteAssignment(
    this.source, {
    required this.active,
    required this.onSaved,
  });
  final AssignmentSource source;
  final bool Function() active;
  final void Function(bool saved) onSaved;
  bool get current => source.current && active();
  bool _saving = false;
  bool get saving => _saving;

  Future<LoadingState<FolderSelection>> load() async {
    if (!current) return const Failure(null, kind: FailureKind.cancelled);
    final res = await source.folders();
    if (!current) return const Failure(null, kind: FailureKind.cancelled);
    return res.mapSuccess(FolderSelection.new);
  }

  Future<LoadingState<bool>?> quick({
    required bool remove,
    int? preferred,
    required void Function() forgetPreferred,
  }) => _save(() async {
    final result = await load();
    if (result case Failure reason) return reason;
    final selection = result.data;
    if (remove) return (await source.removeAll()).mapSuccess((_) => false);
    if (selection.length == 0) {
      return const Failure(null, kind: FailureKind.unavailable);
    }
    int? id;
    if (preferred != null) {
      if (selection._folders.any((f) => f.id == preferred)) {
        id = preferred;
      } else {
        forgetPreferred();
      }
    }
    final target = id ?? selection[0].id;
    final ack = await source.update(add: [target], remove: const []);
    return ack.mapSuccess((_) => true);
  });

  Future<LoadingState<bool>?> apply(FolderSelection selection) =>
      _save(() async {
        final added = selection.added;
        final removed = selection.removed;
        if (added.isEmpty && removed.isEmpty) return Success(selection.saved);
        selection._locked = true;
        try {
          final result = await source.update(add: added, remove: removed);
          return result.mapSuccess((_) => selection.saved);
        } finally {
          selection._locked = false;
        }
      });

  Future<LoadingState<bool>?> _save(
    Future<LoadingState<bool>> Function() command,
  ) async {
    if (_saving || !current) return null;
    _saving = true;
    try {
      final result = await command();
      if (!current) return null;
      if (result case Success(:final response)) onSaved(response);
      return result;
    } finally {
      _saving = false;
    }
  }
}
