import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/model_avatar.dart';
import 'package:pilinarafuture/models_new/article/article_view/ops.dart';
import 'package:pilinarafuture/models_new/article/article_view/opus.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';

class ArticleViewData {
  int? id;
  String? title;
  Avatar? author;
  int? publishTime;
  List<String>? originImageUrls;
  int? type;
  String? content;
  String? dynIdStr;
  ArticleOpus? opus;
  List<ArticleOps>? ops;

  ArticleViewData.fromJson(Map<String, dynamic> json)
    : title = json['title'] as String?,
      id = json['id'] as int?,
      author = json.object('author', Avatar.fromJson),
      publishTime = json['publish_time'] as int?,
      originImageUrls = (json['origin_image_urls'] as List?)?.fromCast(),
      type = json['type'] as int?,
      content = json['content'] as String?,
      dynIdStr = json['dyn_id_str'] as String?,
      opus = json.object('opus', ArticleOpus.fromJson),
      ops = json.objects('ops', ArticleOps.fromJson);
}
