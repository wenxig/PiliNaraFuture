class PopularSeriesConfig {
  String? name;
  String? label;
  int? mediaId;

  PopularSeriesConfig.fromJson(Map<String, dynamic> json)
    : name = json['name'] as String?,
      label = json['label'] as String?,
      mediaId = json['media_id'] as int?;
}
