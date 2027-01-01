class PgcLCF {
  num? coinNumber;
  int? favorite;
  int? isOriginal;
  int? like;

  PgcLCF.fromJson(Map<String, dynamic> json)
    : coinNumber = json["coin_number"] as num?,
      favorite = json["favorite"] as int?,
      isOriginal = json["is_original"] as int?,
      like = json["like"] as int?;
}
