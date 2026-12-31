import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/presentation/folder_media.dart';
import 'package:pilinarafuture/features/favorites/presentation/media_actions.dart';
import 'package:pilinarafuture/features/search/presentation/results.dart';
import 'package:pilinarafuture/features/video/presentation/navigation.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/models/common/fav_order_type.dart';
import 'package:pilinarafuture/models/common/video/source_type.dart';
import 'package:pilinarafuture/models_new/fav/fav_detail/data.dart';
import 'package:pilinarafuture/models_new/fav/fav_detail/media.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart';
import 'package:pilinarafuture/routes/_session/fav-search/input.dart';
import 'package:pilinarafuture/state/signals.dart';

class FavSearchController
    extends SearchResults<FavDetailData, FavDetailItemModel>
    with
        MultiSelectMixin<FavDetailItemModel>,
        DeleteItemMixin,
        MediaActions,
        FolderMedia {
  FavSearchController(FavoriteSearch input, {required this.confirmRemoval})
    : type = input.type,
      mediaId = input.mediaId,
      isOwner = input.isOwner,
      count = input.count,
      title = input.title;

  @override
  final Future<bool> Function() confirmRemoval;
  final int type;
  @override
  final int mediaId;
  @override
  final bool isOwner;
  final int count;
  final String title;

  final Signal<FavOrderType> order = signal(FavOrderType.mtime);

  @override
  Future<LoadingState<FavDetailData>> customGetData() =>
      FavHttp.userFavFolderDetail(
        pn: page,
        ps: 20,
        mediaId: mediaId,
        keyword: keyword,
        type: type,
        order: order.value,
      );

  @override
  List<FavDetailItemModel>? getDataList(FavDetailData response) {
    if (response.hasMore == false) {
      isEnd = true;
    }
    return response.medias;
  }

  @override
  // TODO: dimension
  void onViewFav(FavDetailItemModel item, int? index) => openVideo(
    bvid: item.bvid,
    cid: item.ugc!.firstCid!,
    cover: item.cover,
    title: item.title,
    extraArguments: {
      'sourceType': SourceType.fav,
      'mediaId': mediaId,
      'oid': item.id,
      'favTitle': title,
      'count': count,
      'desc': true,
      'isContinuePlaying': true,
    },
  );
}
