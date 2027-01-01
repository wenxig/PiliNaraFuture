import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_feed/item.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_feed/topic_sort_by_conf.dart';

class TopicCardList {
  bool? hasMore;
  List<TopicCardItem>? items;
  String? offset;
  TopicSortByConf? topicSortByConf;

  TopicCardList.fromJson(Map<String, dynamic> json)
    : hasMore = json['has_more'] as bool?,
      items = json.objects('items', TopicCardItem.fromJson),
      offset = json['offset'] as String?,
      topicSortByConf = json.object(
        'topic_sort_by_conf',
        TopicSortByConf.fromJson,
      );
}
