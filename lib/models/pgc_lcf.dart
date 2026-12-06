class PgcLCF {
  num? coinNumber;
  int? favorite;
  int? isOriginal;
  int? like;

  PgcLCF.fromJson(Map<String, dynamic> json)
    : coinNumber = json["coin_number"],
      favorite = json["favorite"],
      isOriginal = json["is_original"],
      like = json["like"];
}
