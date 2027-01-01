class UgcTriple {
  bool? like;
  bool? coin;
  bool? fav;
  int? multiply;

  UgcTriple.fromJson(Map<String, dynamic> json)
    : like = json["like"] as bool?,
      coin = json["coin"] as bool?,
      fav = json["fav"] as bool?,
      multiply = json["multiply"] as int?;
}
