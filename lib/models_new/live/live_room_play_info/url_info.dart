class UrlInfo {
  String host;
  String extra;

  UrlInfo.fromJson(Map<String, dynamic> json)
    : host = json['host'] as String,
      extra = json['extra'] as String;
}
