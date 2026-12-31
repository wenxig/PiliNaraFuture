import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_feed/item.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_feed/topic_card_list.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_feed/topic_sort_by_conf.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_top/top_details.dart';
import 'package:pilinarafuture/pages/common/common_list_controller.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

class DynTopicController
    extends CommonListController<TopicCardList?, TopicCardItem> {
  final String topicId;
  String topicName;
  DynTopicController(this.topicId, String? name) : topicName = name ?? '';

  int sortBy = 0;
  String? offset;
  final topicSortByConf = Signal<TopicSortByConf?>(null);

  double? appbarOffset;

  // top
  final isFav = signal(false);
  final isLike = signal(false);
  Signal<LoadingState<TopDetails?>> topState = signal(
    LoadingState<TopDetails?>.loading(),
  );

  late final isLogin = activeAccounts.main.isLogin;

  @override
  void onInit() {
    super.onInit();
    queryTop();
    queryData();
  }

  Future<void> queryTop() async {
    topState.value = await DynamicsHttp.topicTop(topicId: topicId);
    if (topState.value case Success(:final response)) {
      final topicItem = response!.topicItem!;
      topicName = topicItem.name;
      isFav.value = topicItem.isFav ?? false;
      isLike.value = topicItem.isLike ?? false;
    }
  }

  @override
  List<TopicCardItem>? getDataList(TopicCardList? response) {
    if (response != null) {
      offset = response.offset;
      topicSortByConf.value = response.topicSortByConf;
      sortBy = response.topicSortByConf?.showSortBy ?? 0;
      if (response.hasMore == false) {
        isEnd = true;
      }
      return response.items;
    }
    return null;
  }

  @override
  Future<void> onRefresh() {
    offset = '';
    queryTop();
    return super.onRefresh();
  }

  @override
  Future<void> onReload() {
    if (appbarOffset != null) {
      if (scrollController.hasClients &&
          scrollController.offset > appbarOffset!) {
        scrollController.jumpTo(appbarOffset!);
      }
    } else {
      scrollController.jumpToTop();
    }
    return super.onReload();
  }

  @override
  Future<LoadingState<TopicCardList?>> customGetData() =>
      DynamicsHttp.topicFeed(topicId: topicId, offset: offset, sortBy: sortBy);

  void onSort(int sortBy) {
    this.sortBy = sortBy;
    onReload();
  }

  Future<void> onFav() async {
    if (!isLogin) {
      SmartDialog.showToast(
        tr('pages.dynamics_topic.controller.showtoast_14a2c5dc'),
      );
      return;
    }
    final isFav = this.isFav.value;
    final res = isFav
        ? await FavHttp.delFavTopic(topicId)
        : await FavHttp.addFavTopic(topicId);
    if (res.isSuccess) {
      if (isFav) {
        topState.value.data!.topicItem!.fav -= 1;
      } else {
        topState.value.data!.topicItem!.fav += 1;
      }
      this.isFav.invert();
    } else {
      res.toast();
    }
  }

  Future<void> onLike() async {
    if (!isLogin) {
      SmartDialog.showToast(
        tr('pages.dynamics_topic.controller.showtoast_14a2c5dc'),
      );
      return;
    }
    final isLike = this.isLike.value;
    final res = await FavHttp.likeTopic(topicId, isLike);
    if (res.isSuccess) {
      if (isLike) {
        topState.value.data!.topicItem!.like -= 1;
      } else {
        topState.value.data!.topicItem!.like += 1;
      }
      this.isLike.invert();
    } else {
      res.toast();
    }
  }

  Future<void> topicFold() async {
    final res = await DynamicsHttp.topicFold(topicId: topicId, sortBy: sortBy);
    if (res case Success(:final response)) {
      if (response?.items case final items? when items.isNotEmpty) {
        loadingState.value.data!
          ..removeLast()
          ..addAll(items);
        loadingState.notifyMutation();
      }
    }
  }
}
