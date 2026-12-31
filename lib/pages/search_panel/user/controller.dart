import 'package:pilinarafuture/features/search/domain/query.dart';
import 'package:pilinarafuture/models/common/search/user_search_type.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/pages/search_panel/controller.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/recommend_filter.dart';

class SearchUserController
    extends SearchPanelController<SearchUserData, SearchUserItemModel> {
  SearchUserController({
    required super.session,
    required super.searchType,
  });

  final userType = signal(UserType.all);
  final userOrderType = signal(UserOrderType.def);
  @override
  CreatorOptions get options =>
      CreatorOptions(userOrderType.peek(), userType.peek());

  @override
  List<SearchUserItemModel>? getDataList(SearchUserData response) => response
      .list
      ?.where(
        (item) =>
            !RecommendFilter.searchShouldRemove(item.mid, item.uname ?? ''),
      )
      .toList();
}
