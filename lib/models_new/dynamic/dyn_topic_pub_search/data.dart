import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_pub_search/page_info.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_top/topic_item.dart';

class TopicPubSearchData {
  List<TopicItem>? topicItems;
  PageInfo? pageInfo;

  TopicPubSearchData.fromJson(Map<String, dynamic> json)
    : topicItems = json.objects('topic_items', TopicItem.fromJson),
      pageInfo = json.object('page_info', PageInfo.fromJson);
}
