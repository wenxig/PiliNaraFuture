import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart'
    show ExtendedNestedScrollViewState;
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/models/common/member/tab_type.dart';
import 'package:pilinarafuture/models_new/space/space/tab2.dart';
import 'package:pilinarafuture/utils/extension/nested_scroll_ext.dart';

/// Both levels belong to the space route. A link to an unmounted child tab
/// can select its destination before the scroll view builds the child.
final class SpaceNavigation {
  SpaceNavigation(this._vsync);
  final TickerProvider _vsync;
  final scrollKey = GlobalKey<ExtendedNestedScrollViewState>();
  List<SpaceTab2> sections = const [];
  List<SpaceTab2Item> posts = const [];
  TabController? primary;
  TabController? secondary;

  SpaceTab2Item? get currentPost =>
      posts.isEmpty ? null : posts[secondary?.index ?? 0];

  void setSections(
    Iterable<SpaceTab2> source, {
    bool showShop = true,
    bool hasHome = true,
    String? collectionsTitle,
    String? defaultTab,
    MemberTabType preference = MemberTabType.def,
  }) {
    final previous = primary == null ? null : sections[primary!.index].param;
    final post = currentPost;
    final seen = <String>{};
    final visible = <SpaceTab2>[];
    for (final section in source) {
      final param = section.param;
      if (param == null ||
          !MemberTabType.contains(param, showMemberShop: showShop) ||
          !seen.add(param)) {
        continue;
      }
      if (!hasHome && visible.isEmpty && param == 'home') continue;
      visible.add(section);
    }
    final content = visible
        .where((tab) => tab.param == 'contribute')
        .firstOrNull;
    final items = content?.items ?? const <SpaceTab2Item>[];
    sections = List.unmodifiable(visible);
    posts = List.unmodifiable([
      ...items,
      if (content != null &&
          collectionsTitle != null &&
          !items.any((item) => item.param == 'ugcSeason'))
        SpaceTab2Item(param: 'ugcSeason', title: collectionsTitle),
    ]);

    int start = 0;
    for (final key in [
      previous,
      if (preference != MemberTabType.def) preference.name,
      defaultTab == 'video' ? 'contribute' : defaultTab,
    ]) {
      final index = sections.indexWhere((section) => section.param == key);
      if (index >= 0) {
        start = index;
        break;
      }
    }
    final initialPost = posts.indexWhere(
      (item) =>
          post != null &&
          item.param == post.param &&
          item.seasonId == post.seasonId &&
          item.seriesId == post.seriesId,
    );
    dispose();
    if (sections.isNotEmpty) primary = _tabs(sections.length, start);
    if (posts.length > 1) {
      secondary = _tabs(posts.length, initialPost < 0 ? 0 : initialPost);
    }
  }

  TabController _tabs(int length, int index) => TabController(
    length: length,
    vsync: _vsync,
    initialIndex: index,
    animationDuration: AppMotion.reduced ? Duration.zero : null,
  );

  bool select(String? section, {String? contribution}) {
    final index = sections.indexWhere((tab) => tab.param == section);
    final controller = primary;
    if (index < 0 || controller == null) return false;
    if (section == 'contribute' && contribution != null && secondary != null) {
      final item = posts.indexWhere((item) => item.param == contribution);
      if (item >= 0) secondary!.index = item;
    }
    if (AppMotion.reduced) {
      controller.index = index;
    } else {
      controller.animateTo(index);
    }
    return true;
  }

  void onTap(int index) {
    final view = scrollKey.currentState;
    if (primary?.indexIsChanging == false &&
        view != null &&
        view.innerNestedPositions.isNotEmpty) {
      view.animToTop();
    }
  }

  void jumpInner(double pixels) {
    final view = scrollKey.currentState;
    if (view != null && view.mounted) {
      view.innerNestedPositions.firstOrNull?.localJumpTo(pixels);
    }
  }

  void onlyInner(bool value) {
    final view = scrollKey.currentState;
    if (view != null && view.mounted) view.onlyInnerScroll = value;
  }

  void settleOuter() {
    final outer = scrollKey.currentState?.outerController;
    if (outer != null && outer.hasClients) outer.jumpTo(outer.offset);
  }

  void dispose() {
    primary?.dispose();
    secondary?.dispose();
    primary = null;
    secondary = null;
  }
}
