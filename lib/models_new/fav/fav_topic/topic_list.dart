import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/fav/fav_topic/page_info.dart';
import 'package:pilinarafuture/models_new/fav/fav_topic/topic_item.dart';

class TopicList {
  List<FavTopicItem>? topicItems;
  PageInfo? pageInfo;

  TopicList({this.topicItems, this.pageInfo});

  factory TopicList.fromJson(Map<String, dynamic> json) => TopicList(
    topicItems: json.objects('topic_items', FavTopicItem.fromJson),
    pageInfo: json.object('page_info', PageInfo.fromJson),
  );
}
