import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/fav/fav_article/data.dart';
import 'package:pilinarafuture/models_new/fav/fav_article/item.dart';
import 'package:pilinarafuture/pages/common/common_list_controller.dart';
import 'package:pilinarafuture/state/signals.dart';

class FavArticleController
    extends CommonListController<FavArticleData, FavArticleItemModel> {
  @override
  void onInit() {
    super.onInit();
    queryData();
  }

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

  Future<void> onRemove(int index, String id) async {
    final res = await FavHttp.communityAction(opusId: id, action: 4);
    if (res.isSuccess) {
      loadingState
        ..value.data!.removeAt(index)
        ..notifyMutation();
      SmartDialog.showToast(
        tr('pages.fav.article.controller.showtoast_7fa7b63b'),
      );
    } else {
      res.toast();
    }
  }
}
