class ReplyFolder {
  bool? hasFolded;
  bool? isFolded;
  String? rule;

  ReplyFolder.fromJson(Map<String, dynamic> json)
    : hasFolded = json['has_folded'] as bool?,
      isFolded = json['is_folded'] as bool?,
      rule = json['rule'] as String?;
}
