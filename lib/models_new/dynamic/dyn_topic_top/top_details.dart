import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_top/topic_creator.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_top/topic_item.dart';

class TopDetails {
  TopicItem? topicItem;
  TopicCreator? topicCreator;

  TopDetails.fromJson(Map<String, dynamic> json)
    : topicItem = json.object('topic_item', TopicItem.fromJson),
      topicCreator = json.object('topic_creator', TopicCreator.fromJson);
}
