class Brief {
  List<Img>? img;

  Brief.fromJson(Map<String, dynamic> json)
    : img = (json['img'] as List?)?.map((e) => Img.fromJson(e)).toList();
}

class Img {
  num aspectRatio;
  String? url;

  Img.fromJson(Map<String, dynamic> json)
    : aspectRatio = json['aspect_ratio'] ?? 1,
      url = json['url'] as String?;
}
