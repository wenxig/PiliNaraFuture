class AllSortBy {
  int? sortBy;
  String? sortName;

  AllSortBy.fromJson(Map<String, dynamic> json)
    : sortBy = json['sort_by'] as int?,
      sortName = json['sort_name'] as String?;
}
