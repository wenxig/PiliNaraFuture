import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/search/presentation/results.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/models/common/live/live_search_type.dart';
import 'package:pilinarafuture/models_new/live/live_search/data.dart';
import 'package:pilinarafuture/models_new/live/live_search/room_item.dart';
import 'package:pilinarafuture/models_new/live/live_search/user_item.dart';

sealed class LiveSearchSection<T> extends SearchResults<LiveSearchData, T> {
  LiveSearchSection(this._type);
  final LiveSearchType _type;

  @override
  Future<LoadingState<LiveSearchData>> customGetData() => LiveHttp.liveSearch(
    page: page,
    keyword: keyword,
    type: _type,
  );
}

final class LiveRoomResults extends LiveSearchSection<LiveSearchRoomItemModel> {
  LiveRoomResults() : super(.room);

  @override
  List<LiveSearchRoomItemModel>? getDataList(LiveSearchData response) {
    total.value = response.room?.totalRoom ?? 0;
    return response.room?.list;
  }
}

final class LiveUserResults extends LiveSearchSection<LiveSearchUserItemModel> {
  LiveUserResults() : super(.user);

  @override
  List<LiveSearchUserItemModel>? getDataList(LiveSearchData response) {
    total.value = response.user?.totalUser ?? 0;
    return response.user?.list;
  }
}
