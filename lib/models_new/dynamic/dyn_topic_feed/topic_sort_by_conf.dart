import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_feed/all_sort_by.dart';

class TopicSortByConf {
  List<AllSortBy>? allSortBy;
  int? showSortBy;

  TopicSortByConf({this.allSortBy, this.showSortBy});

  factory TopicSortByConf.fromJson(Map<String, dynamic> json) {
    return TopicSortByConf(
      allSortBy: json.objects('all_sort_by', AllSortBy.fromJson),
      showSortBy: json['show_sort_by'] as int?,
    );
  }
}
