import 'package:pilinarafuture/design/item_selection.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

abstract interface class MultiSelectBase<T> {
  ItemSelection<T> get selection;
  Signal<bool> get enableMultiSelect;
  int get checkedCount;
  void onSelect(T item);
  void handleSelect({bool checked = false, bool disableSelect = true});
}

abstract interface class RemovableSelection<T> implements MultiSelectBase<T> {
  void onRemove();
}

/// One owner per list. Selecting a row must not emit a new network result or
/// republish the download queue, both of which may have other consumers.
mixin MultiSelectMixin<T> implements MultiSelectBase<T> {
  @override
  final selection = ItemSelection<T>();
  @override
  late final Signal<bool> enableMultiSelect = signal(false);
  late final Signal<int> rxCount = signal(0);
  @override
  int get checkedCount => rxCount.value;

  List<T> get list;
  bool get allSelected => checkedCount > 0 && checkedCount == list.length;

  // Preserve display order even when users tap rows in reverse order.
  Iterable<T> get allChecked => list.where(selection.contains);

  @override
  void onSelect(T item) {
    selection.toggle(item);
    _sync(disableWhenEmpty: true);
  }

  @override
  void handleSelect({bool checked = false, bool disableSelect = true}) {
    if (checked) {
      selection.replaceAll(list);
    } else {
      selection.clear();
    }
    _sync(disableWhenEmpty: disableSelect && !checked);
  }

  /// A refresh in another tab must not reset a shared toolbar. An empty
  /// selection is also valid just after entering multi-select mode.
  void reconcileSelection() {
    if (selection.isEmpty) return;
    selection.retain(list);
    _sync(disableWhenEmpty: true);
  }

  void _sync({required bool disableWhenEmpty}) {
    rxCount.value = selection.length;
    if (disableWhenEmpty && selection.isEmpty) enableMultiSelect.value = false;
  }
}

mixin DeleteItemMixin<R, T> on ListQuery<R, T>, MultiSelectMixin<T>
    implements RemovableSelection<T> {
  @override
  List<T> get list => loadingState.value.dataOrNull ?? const [];

  @override
  Future<void> onRefresh() async {
    await super.onRefresh();
    if (!disposed) reconcileSelection();
  }

  Future<void> afterDelete(Set<T> removeList) async {
    final rows = loadingState.value.dataOrNull;
    if (rows == null || disposed) return;
    rows.removeWhere(removeList.contains);
    if (enableMultiSelect.value) handleSelect();
    if (rows.isNotEmpty || isEnd) {
      loadingState.notifyMutation();
    } else {
      await onReload();
    }
  }
}

abstract class SelectionPageModel<R, T> = ListPageModel<R, T>
    with MultiSelectMixin<T>, DeleteItemMixin;
