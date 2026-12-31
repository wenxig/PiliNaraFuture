import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/search.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_pub_search/data.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_top/topic_item.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

class SelectTopicController
    extends ListPageModel<TopicPubSearchData, TopicItem> {
  final focusNode = FocusNode();
  final controller = TextEditingController();

  final Signal<bool> enableClear = signal(false);

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  List<TopicItem>? getDataList(TopicPubSearchData response) {
    if (response.pageInfo?.hasMore == false) {
      isEnd = true;
    }
    return response.topicItems;
  }

  @override
  Future<LoadingState<TopicPubSearchData>> customGetData() =>
      SearchHttp.topicPubSearch(
        keywords: controller.text,
        pageNum: page,
        cancelToken: pageRead.token,
      );

  @override
  void release() {
    focusNode.dispose();
    controller.dispose();
    super.release();
  }
}
