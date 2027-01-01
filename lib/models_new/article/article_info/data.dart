import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/article/article_info/stats.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';

class ArticleInfoData {
  bool? favorite;
  int? coin;
  Stats? stats;
  String? title;
  List<String>? originImageUrls;

  ArticleInfoData.fromJson(Map<String, dynamic> json)
    : favorite = json['favorite'] as bool?,
      coin = json['coin'] as int?,
      stats = json.object('stats', Stats.fromJson),
      title = json['title'] as String?,
      originImageUrls = (json['origin_image_urls'] as List?)?.fromCast();
}
