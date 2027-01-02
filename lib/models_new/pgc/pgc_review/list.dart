import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_review/author.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_review/stat.dart';

class PgcReviewItemModel {
  Author? author;
  String? title;
  String? content;
  String? pushTimeStr;
  int? reviewId;
  late int score;
  Stat? stat;
  int? articleId;

  PgcReviewItemModel.fromJson(Map<String, dynamic> json)
    : articleId = json['article_id'] as int?,
      author = json.object('author', Author.fromJson),
      title = json['title'] as String?,
      content = json['content'] as String?,
      pushTimeStr = json['push_time_str'] as String?,
      reviewId = json['review_id'] as int?,
      score = (json['score'] as num? ?? 0) ~/ 2,
      stat = json.object('stat', Stat.fromJson);
}
