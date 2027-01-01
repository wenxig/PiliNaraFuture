import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart'
    show TabController, TickerProvider;

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/live/live_area_list/area_item.dart';
import 'package:pilinarafuture/models_new/live/live_area_list/area_list.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

class LiveAreaController extends ListPageModel<List<AreaList>?, AreaList> {
  late final isLogin = activeAccounts.main.isLogin;

  late final isEditing = signal(false);
  late final favInfo = {};

  LiveAreaController(this.vsync);
  final TickerProvider vsync;
  TabController? tabController;

  @override
  void initialize() {
    super.initialize();
    if (isLogin) {
      queryFavTags();
    }
    queryData();
  }

  @override
  Future<void> onRefresh() {
    if (isLogin) {
      queryFavTags();
    }
    return super.onRefresh();
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<List<AreaList>?> response) {
    tabController?.dispose();
    tabController = null;
    final length = response.response?.length;
    if (length != null && length != 0) {
      tabController = AppTabController(length: length, vsync: vsync);
    }
    return super.customHandleResponse(isRefresh, response);
  }

  Signal<LoadingState<List<AreaItem>>> favState = signal(
    LoadingState<List<AreaItem>>.loading(),
  );

  @override
  Future<LoadingState<List<AreaList>?>> customGetData() =>
      LiveHttp.liveAreaList();

  Future<void> queryFavTags() async {
    favState.value = await LiveHttp.getLiveFavTag();
  }

  Future<void> setFavTag() async {
    if (favState.value case Success(:final response)) {
      final res = await LiveHttp.setLiveFavTag(
        ids: response.map((e) => e.id).join(','),
      );
      if (res.isSuccess) {
        isEditing.invert();
        SmartDialog.showToast(
          tr('pages.live_area.controller.showtoast_c48405ac'),
        );
      } else {
        res.toast();
      }
    } else {
      isEditing.invert();
    }
  }

  void onEdit() {
    if (isEditing.value) {
      setFavTag();
    } else {
      isEditing.invert();
    }
  }

  @override
  void release() {
    tabController?.dispose();
    tabController = null;
    super.release();
  }
}
