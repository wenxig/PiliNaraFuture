class SpaceRelation {
  int? status;
  int? isFollow;
  int? isFollowed;

  SpaceRelation.fromJson(Map<String, dynamic> json)
    : status = json['status'] as int?,
      isFollow = json['is_follow'] as int?,
      isFollowed = json['is_followed'] as int?;
}
