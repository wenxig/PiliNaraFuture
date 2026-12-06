class Statistic {
  int? play;
  int? comment;

  Statistic.fromJson(Map<String, dynamic> json)
    : play = json['play'] as int?,
      comment = json['comment'] as int?;
}
