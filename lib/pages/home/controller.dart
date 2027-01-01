import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/domain/elapsed.dart';
import 'package:pilinarafuture/features/search/data/suggestion.dart';
import 'package:pilinarafuture/features/shell/presentation/session.dart';
import 'package:pilinarafuture/models/common/home_tab_type.dart';
import 'package:pilinarafuture/presentation/refresh_tabs.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

final class HomeController extends ViewModel with RefreshTabs<HomeTabType> {
  HomeController(
    this._vsync, {
    required this._initial,
    required this._selected,
    this._load = defaultSearchSuggestion,
    this._now = elapsedTime,
  });
  final TickerProvider _vsync;
  final String? _initial;
  final void Function(HomeTabType) _selected;
  final Future<String?> Function() _load;
  final Duration Function() _now;
  late final tabs = orderedTabs(
    HomeTabType.values,
    prefs.stored(K.tabBarSort),
    HomeTabType.values,
  );
  late final TabController tabController;
  @override
  HomeTabType get activeTab => tabs[tabController.index];
  final defaultSearch = signal('');
  void Function()? _detach;
  Duration? _last;
  int _suggestion = 0;

  @override
  void initialize() {
    super.initialize();
    final restored = tabs.indexWhere((tab) => tab.name == _initial);
    tabController = AppTabController(
      initialIndex: restored >= 0
          ? restored
          : max(0, tabs.indexOf(HomeTabType.rcmd)),
      length: tabs.length,
      vsync: _vsync,
    );
    int lastIndex = tabController.index;
    tabController.addListener(() {
      if (lastIndex == tabController.index) return;
      lastIndex = tabController.index;
      _selected(activeTab);
    });
    _detach = prefs.observe({
      K.enableSearchWord: () {
        _last = null;
        _suggestion++;
        if (Pref.enableSearchWord) {
          checkSuggestion();
        } else {
          defaultSearch.value = '';
        }
      },
    });
    checkSuggestion();
  }

  bool select(HomeTabType type, {bool animate = true}) {
    final index = tabs.indexOf(type);
    if (index < 0 || disposed) return false;
    if (animate) {
      tabController.animateTo(index);
    } else {
      tabController.index = index;
    }
    return true;
  }

  Future<void> checkSuggestion() async {
    if (disposed || !Pref.enableSearchWord) return;
    final now = _now();
    final last = _last;
    if (last != null && now - last < const Duration(minutes: 5)) return;
    _last = now;
    final ticket = ++_suggestion;
    final text = await _load();
    if (!disposed &&
        ticket == _suggestion &&
        text != null &&
        Pref.enableSearchWord) {
      defaultSearch.value = text;
    }
  }

  @override
  void release() {
    _detach?.call();
    tabController.dispose();
    super.release();
  }
}
