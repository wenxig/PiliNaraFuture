import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/presentation/collection.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/models_new/fav/fav_article/data.dart';
import 'package:pilinarafuture/models_new/fav/fav_article/item.dart';

class FavArticleController
    extends FavoriteCollection<FavArticleData, FavArticleItemModel, String> {
  @override
  List<FavArticleItemModel>? getDataList(FavArticleData response) {
    if (response.hasMore == false) {
      isEnd = true;
    }
    return response.items;
  }

  @override
  Future<LoadingState<FavArticleData>> customGetData() =>
      FavHttp.favArticle(page: page);

  @override
  String? identityOf(FavArticleItemModel item) => item.opusId;
  @override
  Future<LoadingState<void>> unfavorite(String id) =>
      FavHttp.communityAction(opusId: id, action: 4);
}
