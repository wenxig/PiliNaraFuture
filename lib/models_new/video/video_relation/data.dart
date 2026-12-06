class VideoRelation {
  bool? attention;
  bool? favorite;
  bool? seasonFav;
  bool? like;
  bool? dislike;
  num? coin;

  VideoRelation.fromJson(Map<String, dynamic> json)
    : attention = json['attention'] as bool?,
      favorite = json['favorite'] as bool?,
      seasonFav = json['season_fav'] as bool?,
      like = json['like'] as bool?,
      dislike = json['dislike'] as bool?,
      coin = json['coin'] as num?;
}
