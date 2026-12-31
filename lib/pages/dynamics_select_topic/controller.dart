import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/dynamics/presentation/picker.dart';
import 'package:pilinarafuture/http/search.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_pub_search/data.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_top/topic_item.dart';

class SelectTopicController
    extends ComposerResults<TopicPubSearchData, TopicItem> {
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
        keywords: keyword,
        pageNum: page,
        cancelToken: pageRead.token,
      );
}
