import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/state/signals.dart';

/// For fixed tabs whose actions also live in the parent toolbar. Allocate a
/// model on first access, and keep it until the parent page goes away.
/// Use TabChildren instead when the child owns its own shorter lifetime.
mixin PageTabs<W extends StatefulWidget, M extends ViewModel>
    on State<W>, ModelOwner<W> {
  final _pages = <int, M>{};
  final _index = signal(0);
  TabController? _tabs;

  TabController get tabsController => _tabs!;
  Iterable<M> get loadedPages => _pages.values.toList(growable: false);
  M get activePage => pageAt(_index.value);
  M pageAt(int index) =>
      _pages.putIfAbsent(index, () => own(createPage(index)));

  M createPage(int index);
  void leavePage(M model) {}

  /// A server-provided list of tabs can arrive after the initial page.
  void configureTabs({
    required TickerProvider vsync,
    required int length,
    int initialIndex = 0,
  }) {
    if (_tabs != null) throw StateError('Tabs have already been configured');
    _index.value = initialIndex;
    final tabs = _tabs = AppTabController(
      length: length,
      initialIndex: initialIndex,
      vsync: vsync,
    );
    tabs.addListener(() {
      final previous = _index.peek();
      if (previous == tabs.index) return;
      if (_pages[previous] case final page?) leavePage(page);
      _index.value = tabs.index;
    });
    onDispose(tabs.dispose);
  }
}
