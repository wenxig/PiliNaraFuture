import 'package:pilinarafuture/domain/json_fields.dart';

class Brief {
  List<Img>? img;

  Brief.fromJson(Map<String, dynamic> json)
    : img = json.objects('img', Img.fromJson);
}

class Img {
  num aspectRatio;
  String? url;

  Img.fromJson(Map<String, dynamic> json)
    : aspectRatio = json['aspect_ratio'] as num? ?? 1,
      url = json['url'] as String?;
}
