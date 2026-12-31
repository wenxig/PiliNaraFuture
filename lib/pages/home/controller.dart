import 'dart:async';
import 'dart:math';

import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/models/common/home_tab_type.dart';
import 'package:pilinarafuture/pages/common/common_controller.dart';
import 'package:pilinarafuture/pages/hot/controller.dart';
import 'package:pilinarafuture/pages/live/controller.dart';
import 'package:pilinarafuture/pages/main/controller.dart';
import 'package:pilinarafuture/pages/pgc/controller.dart';
import 'package:pilinarafuture/pages/rank/controller.dart';
import 'package:pilinarafuture/pages/rcmd/controller.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/services/route_restore_service.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/wbi_sign.dart';

class HomeController extends GetxController
    with GetSingleTickerProviderStateMixin, ScrollOrRefreshMixin {
  late List<HomeTabType> tabs;
  late TabController tabController;

  Signal<bool>? showTopBar;
  late final bool hideTopBar;

  bool get enableSearchWord => Pref.enableSearchWord;
  void Function()? _detach;
  int _suggestion = 0;
  late final Signal<String> defaultSearch = signal('');
  late int lateCheckSearchAt = 0;

  ScrollOrRefreshMixin get controller {
    final active = tabs[tabController.index];
    return switch (active) {
      .live => Get.find<LiveController>(),
      .rcmd => Get.find<RcmdController>(),
      .hot => Get.find<HotController>(),
      .rank => Get.find<RankController>(),
      .bangumi || .cinema => Get.find<PgcController>(tag: active.name),
    };
  }

  @override
  ScrollController get scrollController => controller.scrollController;

  @override
  void onInit() {
    super.onInit();

    hideTopBar = !Pref.useSideBar && Pref.hideTopBar;
    if (hideTopBar) {
      final mainCtr = Get.find<MainController>();
      switch (mainCtr.barHideType) {
        case .instant:
          showTopBar = Signal<bool>(true);
        case .sync:
          mainCtr.barOffset ??= Signal<double>(0.0);
      }
    }

    _detach = prefs.observe({
      K.enableSearchWord: () {
        _suggestion++;
        if (enableSearchWord) {
          querySearchDefault();
        } else {
          defaultSearch.value = '';
        }
      },
    });
    if (enableSearchWord) {
      lateCheckSearchAt = DateTime.now().millisecondsSinceEpoch;
      querySearchDefault();
    }

    setTabConfig();
  }

  @override
  Future<void> onRefresh() => controller.onRefresh();

  @override
  Future<void> showRefresh() => controller.showRefresh();

  @override
  void toTopAndRefresh() {
    controller.toTopAndRefresh();
  }

  void setTabConfig() {
    final tabs = prefs.stored(K.tabBarSort) as List?;
    if (tabs != null) {
      this.tabs = tabs.map((i) => HomeTabType.values[i]).toList();
    } else {
      this.tabs = HomeTabType.values;
    }

    final restoration = RouteRestoreService.instance;
    final restoredIndex = this.tabs.indexWhere(
      (tab) => tab.name == (nav.homeTab ?? restoration.homeTab),
    );
    tabController =
        TabController(
          initialIndex: restoredIndex >= 0
              ? restoredIndex
              : max(0, this.tabs.indexOf(HomeTabType.rcmd)),
          length: this.tabs.length,
          vsync: this,
        )..addListener(() {
          final tab = this.tabs[tabController.index].name;
          restoration.updateTabs(home: tab);
          final main = Get.find<MainController>();
          if (main.navigationBars[main.selectedIndex.value].name == 'home') {
            nav.selectTab('home', tab: tab, replace: true);
          }
        });
  }

  @override
  void dispose() {
    _detach?.call();
    _suggestion++;
    tabController.dispose();
    super.dispose();
  }

  Future<void> querySearchDefault() async {
    if (!enableSearchWord) return;
    final ticket = ++_suggestion;
    try {
      final res = await biliHttp.get(
        Api.searchDefault,
        queryParameters: await WbiSign.makSign({'web_location': 333.1365}),
      );
      if (ticket == _suggestion && enableSearchWord && res.data['code'] == 0) {
        defaultSearch.value = res.data['data']?['name'] ?? '';
        // defaultSearch.value = res.data['data']?['show_name'] ?? '';
      }
    } catch (_) {}
  }
}
