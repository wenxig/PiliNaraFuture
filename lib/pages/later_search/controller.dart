import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/presentation/media_actions.dart';
import 'package:pilinarafuture/features/search/presentation/results.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/models_new/later/data.dart';
import 'package:pilinarafuture/models_new/later/list.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart';
import 'package:pilinarafuture/pages/later/controller.dart'
    show BaseLaterController;
import 'package:pilinarafuture/routes/_session/later-search/input.dart';

class LaterSearchController extends SearchResults<LaterData, LaterItemModel>
    with
        MultiSelectMixin<LaterItemModel>,
        DeleteItemMixin,
        MediaActions,
        BaseLaterController {
  LaterSearchController(LaterSearch input)
    : mid = input.mid,
      count = input.count;

  @override
  final int mid;
  final int count;

  @override
  Future<LoadingState<LaterData>> customGetData() => UserHttp.seeYouLater(
    page: page,
    keyword: keyword,
  );

  @override
  List<LaterItemModel>? getDataList(LaterData response) {
    return response.list;
  }
}
