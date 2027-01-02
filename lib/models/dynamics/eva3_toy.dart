import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/dynamics/eva3_user.dart';

class Eva3Toy {
  Eva3ToyInfo? info;

  Eva3Toy.fromJson(Map<String, dynamic> json)
    : info = json.object('info', Eva3ToyInfo.fromJson);
}

class Eva3ToyInfo {
  Eva3UserDetail? up;
  String? title;
  String? poster;
  String? statText;
  String? jumpUri;

  Eva3ToyInfo.fromJson(Map<String, dynamic> json)
    : up = json.object('up', Eva3UserDetail.fromJson),
      title = json['title'] as String?,
      poster = json['poster'] as String?,
      statText = json['stat_text'] as String?,
      jumpUri = json['jump_uri'] as String?;
}
