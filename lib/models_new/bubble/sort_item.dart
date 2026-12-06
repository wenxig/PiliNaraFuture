class SortItem {
  int? sortType;
  String? text;

  SortItem.fromJson(Map<String, dynamic> json)
    : sortType = json['sort_type'] as int?,
      text = json['text'] as String?;
}
