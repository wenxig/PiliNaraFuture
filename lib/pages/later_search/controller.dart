import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/models_new/later/data.dart';
import 'package:pilinarafuture/models_new/later/list.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart';
import 'package:pilinarafuture/pages/common/search/common_search_controller.dart';
import 'package:pilinarafuture/pages/later/controller.dart'
    show BaseLaterController;
import 'package:pilinarafuture/routes/_session/later-search/input.dart';

class LaterSearchController
    extends CommonSearchController<LaterData, LaterItemModel>
    with
        MultiSelectMixin<LaterItemModel>,
        DeleteItemMixin,
        BaseLaterController {
  LaterSearchController(LaterSearch input)
    : mid = input.mid,
      count = input.count;

  final int mid;
  final int count;

  @override
  Future<LoadingState<LaterData>> customGetData() => UserHttp.seeYouLater(
    page: page,
    keyword: editController.value.text,
  );

  @override
  List<LaterItemModel>? getDataList(LaterData response) {
    return response.list;
  }
}
