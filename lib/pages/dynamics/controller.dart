import 'dart:async';

import 'package:easy_debounce/easy_throttle.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart' show TabController;

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/models/common/dynamic/dynamics_type.dart';
import 'package:pilinarafuture/models/dynamics/up.dart';
import 'package:pilinarafuture/pages/common/common_data_controller.dart';
import 'package:pilinarafuture/pages/dynamics_tab/controller.dart';
import 'package:pilinarafuture/services/account_service.dart';
import 'package:pilinarafuture/services/dynamic_up_read_service.dart';
import 'package:pilinarafuture/services/logger.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

class DynamicsController
    extends CommonDataController<FollowUpModel, FollowUpModel>
    with GetSingleTickerProviderStateMixin, AccountMixin {
  late final TabController tabController;

  final Set<int> tempBannedList = <int>{};

  String? _offset;
  late int _page = 1;
  late bool _isEnd = false;
  Set<UpItem>? _cacheUpList;
  final _upRead = DynamicUpReadService();
  int _upListGeneration = 0;
  int _requestedAccount = 0;
  Future<void>? _upListRequest;
  late int hostMid = -1, currentMid = -1;
  late bool showLiveUp = Pref.expandDynLivePanel;
  late final _showAllUp = Pref.dynamicsShowAllFollowedUp;

  final upPanelPosition = Pref.upPanelPosition;

  @override
  final AccountService accountService = Get.find<AccountService>();

  DynamicsTabController? get controller {
    try {
      return Get.find<DynamicsTabController>(
        tag: DynamicsTabType.values[tabController.index].name,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  void onInit() {
    super.onInit();
    tabController = TabController(
      vsync: this,
      length: DynamicsTabType.values.length,
      initialIndex: Pref.defaultDynamicTypeIndex,
    );
    queryData();
  }

  void _jumpToTab(int mid) {
    tabController.index = mid == -1 ? 0 : 4;
  }

  void onSelectUp(int mid) {
    if (currentMid == mid) {
      _jumpToTab(mid);
      if (mid == -1) {
        singleRefresh();
      }
      controller?.onReload();
      return;
    }

    if (mid != -1) {
      hostMid = mid;
      try {
        Get.find<DynamicsTabController>(
          tag: DynamicsTabType.up.name,
        ).onReload();
      } catch (_) {}
    }

    currentMid = mid;
    _jumpToTab(mid);
  }

  void markUpRead(UpItem item) {
    if (item.hasUpdate != true || item.mid <= 0) return;
    item.hasUpdate = false;
    _upRead
        .markRead(activeAccounts.main.mid, item.mid)
        .catchError(
          (Object error, StackTrace stackTrace) =>
              logger.e('保存动态已读状态失败', error: error, stackTrace: stackTrace),
        );
  }

  Future<void> singleRefresh() {
    if (_showAllUp) {
      _page = 1;
      _cacheUpList = null;
    }
    _offset = null;
    _isEnd = false;
    return super.onRefresh();
  }

  @override
  Future<void> onRefresh() {
    return _showRefreshFor(controller);
  }

  @override
  Future<void> showRefresh() => _showRefreshFor(controller);

  Future<void> _showRefreshFor(DynamicsTabController? ctr) {
    final refreshState = ctr?.refreshKey.currentState;
    if (refreshState != null) {
      return ctr!.showRefresh();
    }
    return Future.wait([
      singleRefresh(),
      if (ctr case final tabCtr?) tabCtr.onRefresh(),
    ]);
  }

  @override
  Future<void> animateToTop() {
    return Future.wait([
      if (controller case final ctr?) ctr.animateToTop(),
      scrollController.animToTop(),
    ]);
  }

  @override
  void toTopOrRefresh() {
    final ctr = controller;
    if (ctr?.scrollController.hasClients == true) {
      if (ctr!.scrollController.position.pixels == 0) {
        if (scrollController.hasClients &&
            scrollController.position.pixels != 0) {
          scrollController.animToTop();
        }
        EasyThrottle.throttle(
          topOrRefreshThrottleKey,
          const Duration(milliseconds: 500),
          showRefresh,
        );
      } else {
        animateToTop();
      }
    } else {
      super.toTopOrRefresh();
    }
  }

  @override
  void toTopAndRefresh() {
    EasyThrottle.throttle(
      topAndRefreshThrottleKey,
      const Duration(milliseconds: 500),
      () async {
        final ctr = controller;
        final shouldScrollChild =
            ctr?.scrollController.hasClients == true &&
            ctr!.scrollController.position.pixels != 0;
        final shouldScrollParent =
            scrollController.hasClients &&
            scrollController.position.pixels != 0;
        if (shouldScrollChild || shouldScrollParent) {
          await animateToTop();
        }
        await _showRefreshFor(ctr);
      },
    );
  }

  @override
  void onClose() {
    tabController.dispose();
    super.onClose();
  }

  @override
  Future<void> onChangeAccount(bool isLogin) async {
    _upListGeneration++;
    final account = activeAccounts.main.mid;
    loadingState.value = LoadingState<FollowUpModel>.loading();
    try {
      await _upListRequest;
    } on Exception {
      // An in-flight request for the old account need not delay the reload.
    }
    if (isClosed || account != activeAccounts.main.mid) return;
    await singleRefresh();
  }

  @override
  Future<LoadingState<FollowUpModel>> customGetData() {
    if (_offset == null) {
      return DynamicsHttp.followUp();
    }
    if (_showAllUp) {
      return DynamicsHttp.followings(
        vmid: activeAccounts.main.mid,
        pn: _page,
        orderType: 'attention',
        ps: 50,
      );
    } else {
      return DynamicsHttp.dynUpList(_offset);
    }
  }

  @override
  Future<void> queryData([bool isRefresh = true]) async {
    if (isLoading || (!isRefresh && _isEnd)) return;
    _requestedAccount = activeAccounts.main.mid;
    try {
      await (_upListRequest = super.queryData(isRefresh));
    } finally {
      _upListRequest = null;
    }
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<FollowUpModel> response) {
    if (_requestedAccount != activeAccounts.main.mid || isClosed) return true;
    final res = response.response;
    if (isRefresh) _upListGeneration++;
    if (res.upList case final items? when items.isNotEmpty) {
      final generation = _upListGeneration;
      final account = activeAccounts.main.mid;
      _upRead.filterRead(
        account,
        items,
        isCurrent: () =>
            !isClosed &&
            generation == _upListGeneration &&
            account == activeAccounts.main.mid,
        onChange: loadingState.notifyMutation,
      );
    }

    if (_showAllUp) {
      if (res.upList?.isNotEmpty != true) {
        _isEnd = true;
      }
    } else {
      _offset = res.offset;
      if (res.hasMore != true || _offset.isNullOrEmpty) {
        _isEnd = true;
      }
    }

    if (isRefresh) {
      if (_showAllUp) {
        _offset = '';
        _cacheUpList = res.upList?.toSet();
      }
      loadingState.value = response;
    } else {
      if (_showAllUp) {
        _page++;
      }

      if (res.upList case final upList? when upList.isNotEmpty) {
        if (_showAllUp && _cacheUpList != null) {
          upList.removeWhere(_cacheUpList!.contains);
        }
        loadingState
          ..value.data.addAllUpList(upList)
          ..notifyMutation();
      }
    }

    return true;
  }
}
