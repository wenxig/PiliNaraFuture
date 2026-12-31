import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/presentation/collection.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/sub/sub/data.dart';
import 'package:pilinarafuture/models_new/sub/sub/list.dart';

typedef SubscriptionId = ({int id, int type});

class SubController
    extends FavoriteCollection<SubData, SubItemModel, SubscriptionId> {
  @override
  SubscriptionId? identityOf(SubItemModel item) => switch (item) {
    SubItemModel(id: final id?, type: final type?) => (id: id, type: type),
    _ => null,
  };
  @override
  Future<LoadingState<void>> unfavorite(SubscriptionId id) =>
      FavHttp.cancelSub(id: id.id, type: id.type);

  @override
  Future<void> queryData([bool isRefresh = true]) {
    if (!current || !account.isLogin) {
      loadingState.value = Failure(
        tr('pages.subscription.controller.error_14a2c5dc'),
      );
      return Future.syncValue(null);
    }
    return super.queryData(isRefresh);
  }

  @override
  List<SubItemModel>? entries(SubData response) {
    if (response.hasMore == false) {
      isEnd = true;
    }
    return response.list;
  }

  @override
  Future<LoadingState<SubData>> customGetData() =>
      UserHttp.userSubFolder(pn: page, ps: 20, mid: account.mid);
}
