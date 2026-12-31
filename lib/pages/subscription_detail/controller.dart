import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/models_new/sub/sub/list.dart';
import 'package:pilinarafuture/models_new/sub/sub_detail/data.dart';
import 'package:pilinarafuture/models_new/sub/sub_detail/media.dart';
import 'package:pilinarafuture/pages/common/common_list_controller.dart';
import 'package:pilinarafuture/pages/common/page_order/page_order_mixin.dart';
import 'package:pilinarafuture/routes/_session/sub-detail/input.dart';

class SubDetailController
    extends CommonListController<SubDetailData, SubDetailItemModel>
    with PageOrderMixin {
  SubDetailController(SubscriptionDetail input)
    : id = input.id,
      heroTag = input.heroTag,
      subInfo = input.subInfo;

  final int id;
  final String? heroTag;
  SubItemModel? subInfo;

  @override
  int get count => subInfo?.mediaCount ?? 0;

  @override
  int get ps => _ps;
  static const _ps = 20;

  @override
  void onInit() {
    super.onInit();

    if (count != 0) {
      updatePageOrderOnly(true);
      page = 1;
    }
    queryData();
  }

  @override
  List<SubDetailItemModel>? getDataList(SubDetailData response) {
    subInfo = response.info;
    return response.medias;
  }

  @override
  void checkIsEnd(int length) {
    if (pageDesc) {
      if (page == 1) isEnd = true;
    } else {
      final count = subInfo?.mediaCount;
      if (count != null && length >= count) {
        isEnd = true;
      }
    }
  }

  @override
  Future<LoadingState<SubDetailData>> customGetData() => FavHttp.favSeasonList(
    id: id,
    ps: _ps,
    pn: page,
    pageDesc: pageDesc,
  );
}
