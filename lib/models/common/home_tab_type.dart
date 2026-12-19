import 'package:pilinarafuture/i18n/strings.dart';

import 'package:pilinarafuture/models/common/enum_with_label.dart';
import 'package:pilinarafuture/pages/common/common_controller.dart';
import 'package:pilinarafuture/pages/hot/controller.dart';
import 'package:pilinarafuture/pages/hot/view.dart';
import 'package:pilinarafuture/pages/live/controller.dart';
import 'package:pilinarafuture/pages/live/view.dart';
import 'package:pilinarafuture/pages/pgc/controller.dart';
import 'package:pilinarafuture/pages/pgc/view.dart';
import 'package:pilinarafuture/pages/rank/controller.dart';
import 'package:pilinarafuture/pages/rank/view.dart';
import 'package:pilinarafuture/pages/rcmd/controller.dart';
import 'package:pilinarafuture/pages/rcmd/view.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

enum HomeTabType implements EnumWithLabel {
  live('models.homeTabType.live'),
  rcmd('models.homeTabType.rcmd'),
  hot('models.homeTabType.hot'),
  rank('models.homeTabType.rank'),
  bangumi('models.homeTabType.bangumi'),
  cinema('models.homeTabType.cinema');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const HomeTabType(this._labelKey);

  ScrollOrRefreshMixin Function() get ctr => switch (this) {
    HomeTabType.live => Get.find<LiveController>,
    HomeTabType.rcmd => Get.find<RcmdController>,
    HomeTabType.hot => Get.find<HotController>,
    HomeTabType.rank => Get.find<RankController>,
    HomeTabType.bangumi ||
    HomeTabType.cinema => () => Get.find<PgcController>(tag: name),
  };

  Widget get page => switch (this) {
    HomeTabType.live => const LivePage(),
    HomeTabType.rcmd => const RcmdPage(),
    HomeTabType.hot => const HotPage(),
    HomeTabType.rank => const RankPage(),
    HomeTabType.bangumi => const PgcPage(tabType: HomeTabType.bangumi),
    HomeTabType.cinema => const PgcPage(tabType: HomeTabType.cinema),
  };
}
