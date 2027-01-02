import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/fav/fav_folder/data.dart';
import 'package:pilinarafuture/models_new/fav/fav_folder/list.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

class FavController extends ListPageModel<FavFolderData, FavFolderInfo> {
  late final account = activeAccounts.main;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  Future<void> queryData([bool isRefresh = true]) {
    if (!account.isLogin) {
      loadingState.value = Failure(
        tr('pages.fav.video.controller.error_14a2c5dc'),
      );
      return Future.syncValue(null);
    }
    return super.queryData(isRefresh);
  }

  @override
  List<FavFolderInfo>? getDataList(FavFolderData response) {
    if (response.hasMore == false) {
      isEnd = true;
    }
    return response.list;
  }

  @override
  Future<LoadingState<FavFolderData>> customGetData() =>
      FavHttp.userfavFolder(pn: page, ps: 20, mid: account.mid);
}
