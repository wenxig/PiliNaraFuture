class HistoryTab {
  String? type;
  String? name;

  HistoryTab.fromJson(Map<String, dynamic> json)
    : type = json['type'] as String?,
      name = json['name'] as String?;
}
