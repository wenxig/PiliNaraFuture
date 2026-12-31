import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/presentation/folder_media.dart';
import 'package:pilinarafuture/features/favorites/presentation/media_actions.dart';
import 'package:pilinarafuture/features/video/presentation/navigation.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/fav_order_type.dart';
import 'package:pilinarafuture/models/common/video/source_type.dart';
import 'package:pilinarafuture/models_new/fav/fav_detail/data.dart';
import 'package:pilinarafuture/models_new/fav/fav_detail/media.dart';
import 'package:pilinarafuture/models_new/fav/fav_folder/list.dart';
import 'package:pilinarafuture/pages/common/multi_select/multi_select_controller.dart';
import 'package:pilinarafuture/pages/common/page_order/page_order_mixin.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

class FavDetailController
    extends SelectionPageModel<FavDetailData, FavDetailItemModel>
    with MediaActions, FolderMedia, PageOrderMixin {
  @override
  final int mediaId;
  final String heroTag;
  FavDetailController(
    this.mediaId,
    this.heroTag, {
    required this.confirmRemoval,
  });
  @override
  final Future<bool> Function() confirmRemoval;
  final Signal<FavFolderInfo> folderInfo = signal(FavFolderInfo());
  final Signal<bool> _isOwner = signal(false);
  final Signal<FavOrderType> order = signal(FavOrderType.mtime);

  @override
  bool get isOwner => _isOwner.value;

  late double dx = 0;
  late final Signal<bool> isPlayAll = signal(Pref.enablePlayAll);

  void setIsPlayAll(bool isPlayAll) {
    if (this.isPlayAll.value == isPlayAll) return;
    this.isPlayAll.value = isPlayAll;
    prefs.write(K.enablePlayAll.to(isPlayAll));
  }

  @override
  int get count => folderInfo.value.mediaCount;

  @override
  int get ps => _ps;

  static const _ps = 20;

  @override
  void initialize() {
    super.initialize();

    queryData();
  }

  @override
  bool get hasFooter => true;

  @override
  List<FavDetailItemModel>? getDataList(FavDetailData response) {
    if (pageDesc) {
      if (page == 1) {
        isEnd = true;
      }
    } else if (response.hasMore == false) {
      isEnd = true;
    }
    return response.medias;
  }

  @override
  void checkIsEnd(int length) {
    if (length >= folderInfo.value.mediaCount) {
      isEnd = true;
    }
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<FavDetailData> response) {
    if (isRefresh) {
      FavDetailData data = response.response;
      folderInfo.value = data.info!;
      _isOwner.value = data.info?.mid == account.mid;
    }
    return false;
  }

  @override
  void updateCount(int removed) {
    final info = folderInfo.peek();
    info.mediaCount = (info.mediaCount - removed).clamp(0, 1 << 31);
    folderInfo.notifyMutation();
  }

  @override
  Future<LoadingState<FavDetailData>> customGetData() =>
      FavHttp.userFavFolderDetail(
        pn: page,
        ps: _ps,
        mediaId: mediaId,
        order: order.value,
        pageDesc: pageDesc,
      );

  void toViewPlayAll() {
    if (loadingState.value case Success(:final response)) {
      if (response == null || response.isEmpty) return;

      for (FavDetailItemModel element in response) {
        if (element.ugc?.firstCid == null) {
          continue;
        } else {
          onViewFav(element, null);
          break;
        }
      }
    }
  }

  @override
  Future<void> onReload() {
    scrollController.jumpToTop();
    return super.onReload();
  }

  Future<void> onFav(bool isFav) => runAction(() async {
    if (!account.isLogin) {
      SmartDialog.showToast(
        tr('pages.fav_detail.controller.showtoast_14a2c5dc'),
      );
      return;
    }
    final res = isFav
        ? await FavHttp.unfavFavFolder(mediaId)
        : await FavHttp.favFavFolder(mediaId);

    if (!currentAccount) return;
    if (res.isSuccess) {
      folderInfo
        ..value.favState = isFav ? 0 : 1
        ..notifyMutation();
      SmartDialog.showToast(
        tr('pages.fav_detail.controller.showtoast_d8b6e2a7', [
          isFav ? tr('pages.fav_detail.controller.argument_2cd0f3be') : '',
        ]),
      );
    } else {
      res.toast();
    }
  });

  Future<void> cleanFav() => runAction(() async {
    final res = await FavHttp.cleanFav(mediaId: mediaId);
    if (!currentAccount) return;
    if (res.isSuccess) {
      SmartDialog.showToast(
        tr('pages.fav_detail.controller.showtoast_e9658239'),
      );
      await onReload();
    } else {
      res.toast();
    }
  });

  @override
  void onViewFav(FavDetailItemModel item, int? index) {
    final folder = folderInfo.value;
    // TODO: dimension
    openVideo(
      bvid: item.bvid,
      cid: item.ugc!.firstCid!,
      cover: item.cover,
      title: item.title,
      extraArguments: isPlayAll.value
          ? {
              'sourceType': SourceType.fav,
              'mediaId': folder.id,
              'oid': item.id,
              'favTitle': folder.title,
              'count': folder.mediaCount,
              'desc': !pageDesc,
              if (index != null) 'isContinuePlaying': index != 0,
              'isOwner': isOwner,
            }
          : null,
    );
  }
}
