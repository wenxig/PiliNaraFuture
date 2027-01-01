import 'package:pilinarafuture/domain/json_fields.dart';

class LiveFansWearing {
  DetailV2? detailV2;

  LiveFansWearing({
    this.detailV2,
  });

  factory LiveFansWearing.fromJson(Map<String, dynamic> json) {
    return LiveFansWearing(
      detailV2: json.object('detail_v2', DetailV2.fromJson),
    );
  }
}

class DetailV2 {
  int? uid;
  int? level;
  String? medalColorName;
  String? medalName;
  int? medalId;
  String? medalColor;

  DetailV2({
    this.uid,
    this.level,
    this.medalColorName,
    this.medalName,
    this.medalId,
    this.medalColor,
  });

  factory DetailV2.fromJson(Map<String, dynamic> json) {
    return DetailV2(
      uid: json["uid"] as int?,
      level: json["level"] as int?,
      medalColorName: json["medal_color_name"] as String?,
      medalName: json["medal_name"] as String?,
      medalId: json["medal_id"] as int?,
      medalColor: json["medal_color"] as String?,
    );
  }
}
