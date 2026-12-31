import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/favorites/presentation/collection.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/models_new/space/space_cheese/data.dart';
import 'package:pilinarafuture/models_new/space/space_cheese/item.dart';

class FavCheeseController
    extends FavoriteCollection<SpaceCheeseData, SpaceCheeseItem, int> {
  final mid = activeAccounts.main.mid;

  @override
  List<SpaceCheeseItem>? getDataList(SpaceCheeseData response) {
    isEnd = response.page?.next == false;
    return response.items;
  }

  @override
  Future<LoadingState<SpaceCheeseData>> customGetData() =>
      FavHttp.favPugv(mid: mid, page: page);

  @override
  int? identityOf(SpaceCheeseItem item) => item.seasonId;
  @override
  Future<LoadingState<void>> unfavorite(int id) => FavHttp.delFavPugv(id);
}
