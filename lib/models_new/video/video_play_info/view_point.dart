class ViewPoint {
  int? type;
  int? from;
  int? to;
  String? content;
  String? imgUrl;

  ViewPoint.fromJson(Map<String, dynamic> json)
    : type = json["type"] as int?,
      from = json["from"] as int?,
      to = json["to"] as int?,
      content = json["content"] as String?,
      imgUrl = json["imgUrl"] as String?;

  static List<ViewPoint>? fromCache(dynamic viewPoints) {
    if (viewPoints == null) return null;
    try {
      return (viewPoints as List?)
          ?.map((e) => ViewPoint.fromJson(e as Map<String, dynamic>))
          .toList();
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
