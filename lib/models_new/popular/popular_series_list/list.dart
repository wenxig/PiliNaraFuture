class PopularSeriesListItem {
  int? number;
  String? name;

  PopularSeriesListItem.fromJson(Map<String, dynamic> json)
    : number = json['number'] as int?,
      name = json['name'] as String?;
}
