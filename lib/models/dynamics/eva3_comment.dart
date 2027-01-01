import 'package:pilinarafuture/domain/json_fields.dart';

class Eva3Comment {
  String? resourceUrl;
  Eva3CommentInfo? info;

  Eva3Comment.fromJson(Map<String, dynamic> json)
    : resourceUrl = json['resource_url'] as String?,
      info = json.object('info', Eva3CommentInfo.fromJson);
}

class Eva3CommentInfo {
  String? id;
  String? linkShowText;
  Eva3CommentSource? source;

  Eva3CommentInfo.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String?,
      linkShowText = json['link_show_text'] as String?,
      source = json['source'] == null
          ? null
          : .fromJson(json['source'] as Map<String, dynamic>);
}

class Eva3CommentSource {
  String? desc;

  Eva3CommentSource.fromJson(Map<String, dynamic> json)
    : desc = json['desc'] as String?;
}
