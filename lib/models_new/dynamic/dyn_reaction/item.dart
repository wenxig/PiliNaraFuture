class DynReactionItem {
  String? action;
  String? face;
  String? mid;
  String? name;

  DynReactionItem.fromJson(Map<String, dynamic> json)
    : action = json['action'] as String?,
      face = json['face'] as String?,
      mid = json['mid'] as String?,
      name = json['name'] as String?;
}
