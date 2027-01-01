import 'package:pilinarafuture/models/common/bar_hide_type.dart';
import 'package:pilinarafuture/models/common/dynamic/dynamic_badge_mode.dart';
import 'package:pilinarafuture/models/common/dynamic/dynamics_type.dart';
import 'package:pilinarafuture/models/common/dynamic/up_panel_position.dart';
import 'package:pilinarafuture/models/common/floating_nav_bar_style.dart';
import 'package:pilinarafuture/models/common/follow_order_type.dart';
import 'package:pilinarafuture/models/common/member/tab_type.dart';
import 'package:pilinarafuture/models/common/mine_tab_type.dart';
import 'package:pilinarafuture/models/common/msg/msg_unread_type.dart';
import 'package:pilinarafuture/models/common/nav_bar_config.dart';
import 'package:pilinarafuture/settings/settings.dart';

extension NavigationSettings on Settings {
  MemberTabType get memberTab => choice(K.memberTab, MemberTabType.def);

  DynamicBadgeMode get dynamicBadgeMode =>
      choice(K.dynamicBadgeMode, DynamicBadgeMode.number);

  DynamicBadgeMode get msgBadgeMode =>
      choice(K.msgBadgeMode, DynamicBadgeMode.number);

  Set<MsgUnReadType> get msgUnReadTypeV2 =>
      stored(K.msgUnReadTypeV2)
          ?.map((index) => MsgUnReadType.values[index])
          .toSet() ??
      MsgUnReadType.values.toSet();

  NavigationBarType get defaultHomePage =>
      choice(K.defaultHomePage, NavigationBarType.home);

  int get defaultHomePageIndex => defaultHomePage.index;

  UpPanelPosition get upPanelPosition =>
      choice(K.upPanelPosition, UpPanelPosition.leftFixed);

  DynamicsTabType get defaultDynamicType =>
      choice(K.defaultDynamicType, DynamicsTabType.all);

  int get defaultDynamicTypeIndex => defaultDynamicType.index;

  BarHideType get barHideType => choice(K.barHideType, BarHideType.sync);

  FollowOrderType get followOrderType =>
      choice(K.followOrderType, FollowOrderType.def);

  FloatingNavBarStyle get floatingNavBarStyle =>
      choice(K.floatingNavBarStyle, FloatingNavBarStyle.iconAndLabel);

  Set<MineTabType> get mineTabs {
    final selected = stored(K.mineTabs);
    if (selected != null && selected.isNotEmpty) {
      return selected
          .where((i) => i >= 0)
          .map(MineTabType.values.elementAtOrNull)
          .whereType<MineTabType>()
          .toSet();
    }
    // Older versions encoded history, favorites and watch later in that order.
    const cards = [
      MineTabType.history,
      MineTabType.favorite,
      MineTabType.later,
    ];
    final legacy = stored(K.mineCardSort)
        ?.where((i) => i >= 0)
        .map(cards.elementAtOrNull)
        .whereType<MineTabType>()
        .toSet();
    return legacy != null && legacy.isNotEmpty ? legacy : MineTabType.kDefault;
  }
}
