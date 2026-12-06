class FoldCardItem {
  int? foldCount;
  String? foldDesc;

  FoldCardItem.fromJson(Map<String, dynamic> json)
    : foldCount = json['fold_count'] as int?,
      foldDesc = json['fold_desc'] as String?;
}
