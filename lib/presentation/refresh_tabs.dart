import 'package:pilinarafuture/runtime/tab_children.dart';

/// Public operations of a navigable list, independent of how it scrolls.
abstract interface class RefreshTarget {
  Future<void> animateToTop();
  Future<void> showRefresh();
  void toTopAndRefresh();
  void toTopOrRefresh();
}

/// A tab host forwards an action once, to the child visible at that instant.
/// No scroll controller is created for missing or still mounting pages.
mixin RefreshTabs<K> implements RefreshTarget {
  final panes = TabChildren<K, RefreshTarget>();
  K get activeTab;
  RefreshTarget? get visiblePane => panes[activeTab];
  @override
  Future<void> animateToTop() => visiblePane?.animateToTop() ?? Future.value();
  @override
  Future<void> showRefresh() => visiblePane?.showRefresh() ?? Future.value();
  @override
  void toTopAndRefresh() => visiblePane?.toTopAndRefresh();
  @override
  void toTopOrRefresh() => visiblePane?.toTopOrRefresh();
}
