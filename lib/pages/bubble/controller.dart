import 'package:material_ui/material_ui.dart'
    show TabController, TickerProvider;

import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/models_new/bubble/category_list.dart';
import 'package:pilinarafuture/models_new/bubble/data.dart';
import 'package:pilinarafuture/models_new/bubble/dyn_list.dart';
import 'package:pilinarafuture/models_new/bubble/sort_info.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

class BubbleController extends ListPageModel<BubbleData, DynList> {
  BubbleController(this.tribeId, this.categoryId, this.vsync);
  final TickerProvider vsync;
  final Object? categoryId;

  final String tribeId;
  int? sortType;

  final Signal<SortInfo?> sortInfo = Signal<SortInfo?>(null);
  TabController? tabController;
  final Signal<String?> tribeName = Signal<String?>(null);
  final Signal<List<CategoryList>?> tabs = Signal<List<CategoryList>?>(null);

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  List<DynList>? getDataList(BubbleData response) {
    return response.content?.dynList;
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<BubbleData> response) {
    if (isRefresh) {
      final data = response.response;
      sortInfo.value = data.sortInfo;
      if (categoryId == null) {
        tribeName.value = data.baseInfo?.tribeInfo?.title;
        if (tabController == null) {
          if (data.category?.categoryList case final categories?
              when categories.isNotEmpty) {
            tabController = AppTabController(
              length: categories.length,
              vsync: vsync,
            );
            tabs.value = categories;
          }
        }
      }
    }
    return false;
  }

  @override
  Future<LoadingState<BubbleData>> customGetData() => DynamicsHttp.bubble(
    tribeId: tribeId,
    categoryId: categoryId,
    sortType: sortType,
    page: page,
  );

  @override
  void release() {
    tabController?.dispose();
    tabController = null;
    super.release();
  }

  void onSort(int? sortType) {
    this.sortType = sortType;
    onReload();
  }
}
