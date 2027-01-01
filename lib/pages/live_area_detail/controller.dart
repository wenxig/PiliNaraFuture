import 'dart:math';

import 'package:material_ui/material_ui.dart'
    show TabController, TickerProvider;

import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/models_new/live/live_area_list/area_item.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

class LiveAreaDetailController
    extends ListPageModel<List<AreaItem>?, AreaItem> {
  LiveAreaDetailController(this.areaId, this.parentAreaId, this.vsync);
  final TickerProvider vsync;
  final String? areaId;
  final dynamic parentAreaId;

  TabController? tabController;

  bool showFirstFrame = false;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  List<AreaItem>? getDataList(List<AreaItem>? response) {
    tabController?.dispose();
    tabController = null;
    if (response != null && response.isNotEmpty) {
      final initialIndex = max(
        0,
        response.indexWhere((e) => e.id?.toString() == areaId),
      );
      tabController = AppTabController(
        length: response.length,
        initialIndex: initialIndex,
        vsync: vsync,
      );
    }
    return response;
  }

  @override
  Future<LoadingState<List<AreaItem>?>> customGetData() =>
      LiveHttp.liveRoomAreaList(parentid: parentAreaId);

  @override
  void release() {
    tabController?.dispose();
    tabController = null;
    super.release();
  }
}
