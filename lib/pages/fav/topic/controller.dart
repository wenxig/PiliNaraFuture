import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/presentation/collection.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/models_new/fav/fav_topic/data.dart';
import 'package:pilinarafuture/models_new/fav/fav_topic/topic_item.dart';

class FavTopicController
    extends FavoriteCollection<FavTopicData, FavTopicItem, int> {
  int? total;

  @override
  void checkIsEnd(int length) {
    if (total != null && length >= total!) {
      isEnd = true;
    }
  }

  @override
  List<FavTopicItem>? getDataList(FavTopicData response) {
    total = response.topicList?.pageInfo?.total;
    return response.topicList?.topicItems;
  }

  @override
  Future<void> onRefresh() {
    total = null;
    return super.onRefresh();
  }

  @override
  Future<LoadingState<FavTopicData>> customGetData() =>
      FavHttp.favTopic(page: page);

  @override
  int? identityOf(FavTopicItem item) => item.id;
  @override
  Future<LoadingState<void>> unfavorite(int id) => FavHttp.delFavTopic(id);
}
