import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/utils/parse_string.dart';

class ArticleOps {
  dynamic insert;
  Attributes? attributes;

  ArticleOps({this.insert, this.attributes});

  ArticleOps.fromJson(Map<String, dynamic> json) {
    if (json['insert'] is Map) {
      insert = Insert.fromJson(json['insert'] as Map<String, dynamic>);
    } else {
      insert = json['insert'];
    }
    attributes = json.object('attributes', Attributes.fromJson);
  }
}

class Attributes {
  String? clazz;

  Attributes.fromJson(Map<String, dynamic> json)
    : clazz = json['class'] as String?;
}

class Insert {
  InsertCard? card;

  Insert({
    this.card,
  });

  Insert.fromJson(Map<String, dynamic> json) {
    if (json['article-card'] != null) {
      card = InsertCard.fromJson(json['article-card'] as Map<String, dynamic>);
      return;
    }

    if (json['live-card'] != null) {
      card = InsertCard.fromJson(json['live-card'] as Map<String, dynamic>);
      return;
    }

    if (json['goods-card'] != null) {
      card = InsertCard.fromJson(json['goods-card'] as Map<String, dynamic>);
      return;
    }

    if (json['video-card'] != null) {
      card = InsertCard.fromJson(json['video-card'] as Map<String, dynamic>);
      return;
    }

    if (json['mall-card'] != null) {
      card = InsertCard.fromJson(json['mall-card'] as Map<String, dynamic>);
      return;
    }

    if (json['vote-card'] != null) {
      card = InsertCard.fromJson(json['vote-card'] as Map<String, dynamic>);
      return;
    }
  }
}

class InsertCard {
  dynamic tid;
  String? id;
  dynamic alt;
  String? url;
  double? width;
  double? height;
  num? size;
  String? status;

  InsertCard({
    this.tid,
    this.id,
    this.alt,
    this.url,
    this.width,
    this.height,
    this.size,
    this.status,
  });

  InsertCard.fromJson(Map<String, dynamic> json) {
    tid = json['tid'];
    id = nonNullOrEmptyString(json['id'] as String?);
    alt = json['alt'];
    url = json['url'] as String?;
    width = (json['width'] as num?)?.toDouble();
    height = (json['height'] as num?)?.toDouble();
    size = json['size'] as num?;
    status = json['status'] as String?;
  }
}
