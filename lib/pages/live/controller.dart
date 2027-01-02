import 'package:flutter/widgets.dart' show ScrollController;

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/domain/tuples.dart';
import 'package:pilinarafuture/features/accounts/presentation/profile_listener.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/models_new/live/live_feed_index/card_data_list_item.dart';
import 'package:pilinarafuture/models_new/live/live_feed_index/card_list.dart';
import 'package:pilinarafuture/models_new/live/live_feed_index/data.dart';
import 'package:pilinarafuture/models_new/live/live_second_list/data.dart';
import 'package:pilinarafuture/models_new/live/live_second_list/tag.dart';
import 'package:pilinarafuture/models_new/live/rooms.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

class LiveController extends ListPageModel<LiveRoomPage, CardLiveItem>
    with ProfileBinding {
  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  int? count;

  // area
  int? areaId;
  String? sortType;
  int? parentAreaId;
  final Signal<int> areaIndex = signal(0);

  // tag
  final Signal<int> tagIndex = signal(0);
  List<LiveSecondTag>? newTags;

  double _topHeight = 0.0;
  void onTopHeightChanged(double value) {
    _topHeight = value;
  }

  final Signal<Pair<LiveCardList?, LiveCardList?>> topState = signal(
    Pair<LiveCardList?, LiveCardList?>(first: null, second: null),
  );

  final followController = ScrollController();

  bool showFirstFrame = false;

  @override
  void checkIsEnd(int length) {
    if (count != null && length >= count!) {
      isEnd = true;
    }
  }

  @override
  List<CardLiveItem>? getDataList(LiveRoomPage response) => response.cardList;

  @override
  bool customHandleResponse(bool isRefresh, Success<LiveRoomPage> response) {
    if (isRefresh) {
      final res = response.response;
      if (res is LiveIndexData) {
        if (res.hasMore == 0) {
          isEnd = true;
        }
        topState.value = Pair(
          first: res.followItem,
          second: res.areaItem,
        );
      } else if (res is LiveSecondData) {
        count = res.count;
        newTags = res.newTags;
        if (sortType != null) {
          tagIndex.value =
              newTags?.indexWhere((e) => e.sortType == sortType) ?? -1;
        }
      }
    }
    return false;
  }

  @override
  Future<LoadingState<LiveRoomPage>> customGetData() {
    if (areaIndex.value != 0) {
      return LiveHttp.liveSecondList(
        pn: page,
        areaId: areaId,
        parentAreaId: parentAreaId,
        sortType: sortType,
      );
    }
    return LiveHttp.liveFeedIndex(pn: page);
  }

  @override
  Future<void> onRefresh() {
    count = null;
    page = 1;
    isEnd = false;
    if (areaIndex.value != 0) {
      queryTop().whenComplete(followController.jumpToTop);
      return queryData();
    }
    return queryData().whenComplete(followController.jumpToTop);
  }

  Future<void> queryTop() async {
    final res = await LiveHttp.liveFeedIndex(pn: page, moduleSelect: true);
    if (res case Success(:final response)) {
      topState.value = Pair(
        first: response.followItem,
        second: response.areaItem,
      );
      areaIndex.value =
          (response.areaItem?.cardData?.areaEntranceV3?.list?.indexWhere(
                (e) => e.areaV2Id == areaId && e.areaV2ParentId == parentAreaId,
              ) ??
              -2) +
          1;
    }
  }

  void onSelectArea(int index, CardLiveItem? cardLiveItem) {
    if (isLoading) {
      return; // areaIndex conflict
    }
    if (index == areaIndex.value) {
      return;
    }
    tagIndex.value = 0;
    newTags = null;
    sortType = null;
    areaIndex.value = index;
    areaId = cardLiveItem?.areaV2Id;
    parentAreaId = cardLiveItem?.areaV2ParentId;

    _onSelectAreaTag();
  }

  void onSelectTag(int index, String? sortType) {
    if (isLoading) {
      return;
    }
    tagIndex.value = index;
    this.sortType = sortType;

    _onSelectAreaTag();
  }

  void _onSelectAreaTag() {
    count = null;
    page = 1;
    isEnd = false;
    queryData().whenComplete(_jumpToListTop);
  }

  void _jumpToListTop() {
    if (scrollController.hasClients &&
        scrollController.position.pixels > _topHeight) {
      scrollController.jumpTo(_topHeight);
    }
  }

  @override
  void onChangeAccount(bool isLogin) => onReload();

  @override
  void release() {
    followController.dispose();
    super.release();
  }
}
