import 'package:pilinarafuture/models_new/fav/fav_topic/topic_list.dart';

class FavTopicData {
  TopicList? topicList;

  FavTopicData.fromJson(Map<String, dynamic> json)
    : topicList = json['topic_list'] == null
          ? null
          : TopicList.fromJson(json['topic_list'] as Map<String, dynamic>);
}
