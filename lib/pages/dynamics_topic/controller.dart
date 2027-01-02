import 'dart:math';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/action_scope.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_feed/item.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_feed/topic_card_list.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_feed/topic_sort_by_conf.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_top/top_details.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

enum _TopicAction { favorite, like }

class DynTopicController extends ListPageModel<TopicCardList?, TopicCardItem> {
  final String topicId;
  String topicName;
  DynTopicController(this.topicId, String? name) : topicName = name ?? '';

  final sortBy = signal(0);
  final _header = RequestSlot();
  final _fold = RequestSlot();
  late final _actions = ActionScope<_TopicAction>(
    () => disposed ? null : activeAccounts.mainRevision.value,
  );
  String? offset;
  final topicSortByConf = Signal<TopicSortByConf?>(null);

  double? appbarOffset;

  final topState = signal(LoadingState<TopDetails?>.loading());
  bool get isLogin => activeAccounts.main.isLogin;

  @override
  void initialize() {
    super.initialize();
    queryTop();
    queryData();
  }

  Future<void> queryTop() => _header.run((attempt) async {
    final owner = activeAccounts.captureMain();
    final result = await DynamicsHttp.topicTop(
      topicId: topicId,
      cancelToken: attempt.token,
    );
    if (!attempt.current || !owner.current) return;
    if (result.dataOrNull?.topicItem case final item?) topicName = item.name;
    if (result is Success || !topState.peek().isSuccess) {
      topState.value = result;
    }
  }, replace: true);

  @override
  void release() {
    _header.close();
    _fold.close();
    super.release();
  }

  @override
  List<TopicCardItem>? getDataList(TopicCardList? response) {
    if (response != null) {
      offset = response.offset;
      if (response.topicSortByConf case final config?) {
        topicSortByConf.value = config;
        if (config.showSortBy case final id?) sortBy.value = id;
      }
      if (response.hasMore == false) {
        isEnd = true;
      }
      return response.items;
    }
    return null;
  }

  @override
  Future<void> onRefresh() {
    _fold.invalidate();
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
      DynamicsHttp.topicFeed(
        topicId: topicId,
        offset: offset,
        sortBy: sortBy.peek(),
        cancelToken: pageRead.token,
      );

  void onSort(int next) {
    if (sortBy.peek() == next) return;
    sortBy.value = next;
    onReload();
  }

  Future<void> onFav() => _change(.favorite);
  Future<void> onLike() => _change(.like);

  Future<void> _change(_TopicAction action) =>
      _actions.run(action, (current) async {
        if (!isLogin) {
          SmartDialog.showToast(
            tr('pages.dynamics_topic.controller.showtoast_14a2c5dc'),
          );
          return;
        }
        final target = topState.peek().dataOrNull?.topicItem;
        if (target == null) return;
        final like = action == .like;
        final before = (like ? target.isLike : target.isFav) ?? false;
        final result = await (like
            ? FavHttp.likeTopic(topicId, before)
            : before
            ? FavHttp.delFavTopic(topicId)
            : FavHttp.addFavTopic(topicId));
        if (!current()) return;
        if (!result.isSuccess) {
          result.toast();
          return;
        }
        final item = topState.peek().dataOrNull?.topicItem;
        if (item == null || item.id != target.id) return;
        _header.invalidate();
        if (((like ? item.isLike : item.isFav) ?? false) != before) return;
        final delta = before ? -1 : 1;
        if (like) {
          item
            ..isLike = !before
            ..like = max(0, item.like + delta);
        } else {
          item
            ..isFav = !before
            ..fav = max(0, item.fav + delta);
        }
        topState.notifyMutation();
      });

  Future<void> topicFold(TopicCardItem anchor) => _fold.run((attempt) async {
    final owner = activeAccounts.captureMain();
    final result = await DynamicsHttp.topicFold(
      topicId: topicId,
      sortBy: sortBy.peek(),
      cancelToken: attempt.token,
    );
    if (!attempt.current || !owner.current) return;
    if (result is Failure) {
      result.toast();
      return;
    }
    final items = result.dataOrNull?.items;
    if (items != null && items.isNotEmpty) replaceRow(anchor, items);
  });
}
