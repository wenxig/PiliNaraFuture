class History {
  int? oid;
  int? epid;
  String? bvid;
  int? page;
  int? cid;
  String? business;

  History({
    this.oid,
    this.epid,
    this.bvid,
    this.page,
    this.cid,
    this.business,
  });

  factory History.fromJson(Map<String, dynamic> json) => History(
    oid: json['oid'] as int?,
    epid: json['epid'] as int?,
    bvid: json['bvid'] as String?,
    page: json['page'] as int?,
    cid: json['cid'] == 0 ? null : json['cid'] as int?,
    business: json['business'] as String?,
  );
}
