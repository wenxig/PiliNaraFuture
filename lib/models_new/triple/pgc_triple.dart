class PgcTriple {
  num? coin;
  num? coinNumber;
  int? favorite;
  int? fmid;
  int? follow;
  int? like;
  bool? relation;

  PgcTriple.fromJson(Map<String, dynamic> json)
    : coin = json["coin"] as num?,
      coinNumber = json["coin_number"] as num?,
      favorite = json["favorite"] as int?,
      fmid = json["fmid"] as int?,
      follow = json["follow"] as int?,
      like = json["like"] as int?,
      relation = json["relation"] as bool?;
}
