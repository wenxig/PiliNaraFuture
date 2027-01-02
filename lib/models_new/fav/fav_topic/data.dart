import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/fav/fav_topic/topic_list.dart';

class FavTopicData {
  TopicList? topicList;

  FavTopicData.fromJson(Map<String, dynamic> json)
    : topicList = json.object('topic_list', TopicList.fromJson);
}
