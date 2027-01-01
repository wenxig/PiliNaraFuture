import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/features/accounts/application/profile.dart';
import 'package:pilinarafuture/features/shell/presentation/badges.dart';
import 'package:pilinarafuture/features/shell/presentation/layout.dart';
import 'package:pilinarafuture/models/common/bar_hide_type.dart';
import 'package:pilinarafuture/models/common/nav_bar_config.dart';
import 'package:pilinarafuture/runtime/feature_scope.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/settings/navigation.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';

/// Keep the session above the navigator. Pushed versions of home, live, rank
/// and feed can display the same badges without sharing list controllers.
final class ShellHost extends StatefulWidget {
  const ShellHost({super.key, required this.child});
  final Widget child;
  @override
  State<ShellHost> createState() => _ShellHostState();
}

class _ShellHostState extends State<ShellHost> with ModelOwner {
  late final shell = own(ShellSession(mainProfile));
  @override
  Widget build(BuildContext context) =>
      FeatureScope(value: shell, child: widget.child);
}

extension ShellAccess on BuildContext {
  ShellSession get shell => readFeature<ShellSession>();
}

List<T> orderedTabs<T extends Enum>(
  List<T> values,
  List<int>? indices,
  List<T> fallback,
) {
  if (indices == null || indices.isEmpty) return fallback;
  final filtered = {
    for (final i in indices)
      if (i >= 0 && i < values.length) values[i],
  };
  return filtered.isEmpty ? fallback : List.unmodifiable(filtered);
}

final class ShellSession extends ViewModel {
  ShellSession(this.profile);

  final AccountProfile profile;
  final navigationBars = orderedTabs(
    NavigationBarType.values,
    prefs.stored(K.navBarSort),
    NavigationBarType.defaultOrder,
  );
  late final hasHome = navigationBars.contains(NavigationBarType.home);
  final selectedIndex = signal(0);
  NavigationBarType get active => navigationBars[selectedIndex.value];
  final _layout = signal(ShellLayout.read());
  ShellLayout get layout => _layout.value;
  bool bottomAt(BuildContext context) =>
      layout.bottomAt(MediaQuery.sizeOf(context));
  final hideSideBarLabel = prefs.read(K.hideSideBarLabel);
  final optTabletNav = prefs.read(K.optTabletNav);
  final barHideType = prefs.barHideType;
  late final hideBottomBar =
      !layout.sideOnly &&
      navigationBars.length > 1 &&
      prefs.read(K.hideBottomBar);
  late final hideTopBar = !layout.sideOnly && prefs.read(K.hideTopBar);
  late final barOffset =
      barHideType == BarHideType.sync && (hideTopBar || hideBottomBar)
      ? signal(0.0)
      : null;
  late final showBottomBar = barHideType == BarHideType.instant && hideBottomBar
      ? signal(true)
      : null;
  late final showTopBar = barHideType == BarHideType.instant && hideTopBar
      ? signal(true)
      : null;

  late final ShellBadges badges = ShellBadges(
    hasHome: hasHome,
    hasFeed: navigationBars.contains(NavigationBarType.dynamics),
    profile: profile,
  );
  bool _checking = false;
  late final void Function() _stop;

  void selectInitial(String? restored) {
    final index = navigationBars.indexWhere((tab) => tab.name == restored);
    final fallback = navigationBars.indexOf(prefs.defaultHomePage);
    selectedIndex.value = index >= 0
        ? index
        : fallback < 0
        ? 0
        : fallback;
    if (!_checking) {
      _checking = true;
      badges.start(onFeed: active == NavigationBarType.dynamics);
    }
  }

  @override
  void initialize() {
    super.initialize();
    void refresh() => _layout.value = ShellLayout.read();
    _stop = prefs.observe({
      K.alwaysBottomNav: refresh,
      K.floatingNavBar: refresh,
      K.enableMYBar: refresh,
      K.autoSideBar: refresh,
      K.sideBarThreshold: refresh,
      K.floatingNavBarStyle: refresh,
    });
  }

  void revealBars() {
    barOffset?.value = 0;
    showBottomBar?.value = true;
    showTopBar?.value = true;
  }

  @override
  void release() {
    _stop();
    if (_checking) badges.dispose();
    super.release();
  }
}
