import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart';

/// The backend expects reverse display order for favorites, forward order for
/// watch later. Preserve the exact list from the instant the user acted.
final class TransferSelection {
  TransferSelection(Iterable<String?> addresses, {required this.folder})
    : resources = Set.unmodifiable(addresses.nonNulls);
  final int? folder;
  final Set<String> resources;
  String get payload {
    final entries = resources.toList(growable: false);
    return (folder == null ? entries : entries.reversed).join(',');
  }
}

mixin MediaActions<R, T> on DeleteItemMixin<R, T> {
  final account = activeAccounts.main;
  bool get currentAccount =>
      !disposed && identical(account, activeAccounts.main);
  int? get sourceFolder => null;
  int get transferMid => account.mid;
  String? resourceCode(T item);
  void updateCount(int removed) {}
  bool _busy = false;

  Future<void> runAction(Future<void> Function() work) async {
    if (!currentAccount || _busy) return;
    _busy = true;
    try {
      await work();
    } finally {
      _busy = false;
    }
  }

  TransferSelection snapshot() =>
      TransferSelection(allChecked.map(resourceCode), folder: sourceFolder);

  Future<LoadingState<void>> transfer(
    TransferSelection selected,
    int target, {
    required bool copy,
  }) {
    if (!currentAccount || selected.resources.isEmpty) {
      return Future.value(const Failure(null, kind: FailureKind.cancelled));
    }
    return FavHttp.copyOrMoveFav(
      isCopy: copy,
      isFav: selected.folder != null,
      srcMediaId: selected.folder,
      tarMediaId: target,
      resources: selected.payload,
      mid: copy ? transferMid : null,
    );
  }

  /// The original page could have refreshed while the dialog was open. Apply
  /// success to the current rows by resource identity, never a captured index.
  void reconcileResources(Set<String> resources, {bool remove = true}) {
    if (!currentAccount) return;
    if (remove) {
      final removed = removeRows(
        (row) => resources.contains(resourceCode(row)),
      );
      if (removed > 0) updateCount(removed);
    }
    if (enableMultiSelect.peek()) {
      selection.replaceAll(
        selection.items.where((row) => !resources.contains(resourceCode(row))),
      );
      if (selection.isEmpty) {
        handleSelect();
      } else {
        reconcileSelection();
      }
    }
    if (remove && list.isEmpty && !isEnd) onReload();
  }
}
