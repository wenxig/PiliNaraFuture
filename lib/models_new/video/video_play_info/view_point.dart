class ViewPoint {
  int? type;
  int? from;
  int? to;
  String? content;
  String? imgUrl;

  ViewPoint.fromJson(Map<String, dynamic> json)
    : type = json["type"],
      from = json["from"],
      to = json["to"],
      content = json["content"],
      imgUrl = json["imgUrl"];

  static List<ViewPoint>? fromCache(dynamic viewPoints) {
    if (viewPoints == null) return null;
    try {
      return (viewPoints as List?)?.map((e) => ViewPoint.fromJson(e)).toList();
    } catch (_) {}
    return null;
  }

  Map<String, dynamic> toJson() => {
    'type': type,
    'from': from,
    'to': to,
    'content': content,
    'imgUrl': imgUrl,
  };
}
