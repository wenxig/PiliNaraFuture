class UgcTriple {
  bool? like;
  bool? coin;
  bool? fav;
  int? multiply;

  UgcTriple.fromJson(Map<String, dynamic> json)
    : like = json["like"],
      coin = json["coin"],
      fav = json["fav"],
      multiply = json["multiply"];
}
