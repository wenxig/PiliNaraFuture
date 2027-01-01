import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/fav/fav_article/author.dart';
import 'package:pilinarafuture/models_new/fav/fav_article/cover.dart';
import 'package:pilinarafuture/models_new/fav/fav_article/stat.dart';

class FavArticleItemModel {
  String? opusId;
  String? content;
  Author? author;
  Cover? cover;
  Stat? stat;
  String? pubTime;

  FavArticleItemModel.fromJson(Map<String, dynamic> json)
    : opusId = json['opus_id'] as String?,
      content = json['content'] as String?,
      author = json.object('author', Author.fromJson),
      cover = json.object('cover', Cover.fromJson),
      stat = json.object('stat', Stat.fromJson),
      pubTime = json['pub_time'] as String?;
}
