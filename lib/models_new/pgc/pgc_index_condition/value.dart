class PgcConditionValue {
  String? keyword;
  String? name;

  PgcConditionValue({
    this.keyword,
    this.name,
  });

  PgcConditionValue.fromJson(Map<String, dynamic> json) {
    keyword = json['keyword'] as String?;
    name = json['name'] as String?;
  }
}
