class MemberTagItemModel {
  MemberTagItemModel({
    this.count,
    this.name,
    this.tagid,
    this.tip,
  });

  int? count;
  String? name;
  int? tagid;
  String? tip;

  MemberTagItemModel.fromJson(Map<String, dynamic> json) {
    count = json['count'] as int?;
    name = json['name'] as String?;
    tagid = json['tagid'] as int?;
    tip = json['tip'] as String?;
  }

  MemberTagItemModel.fromCreate(
    ({int tagid, String tagName}) res, {
    this.count = 0,
  }) {
    tagid = res.tagid;
    name = res.tagName;
  }
}
