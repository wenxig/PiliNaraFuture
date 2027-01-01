import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/model_avatar.dart';
import 'package:pilinarafuture/utils/parse_int.dart';

class Staff {
  int? mid;
  String? title;
  String? name;
  String? face;
  Vip? vip;
  BaseOfficialVerify? official;

  Staff({
    this.mid,
    this.title,
    this.name,
    this.face,
    this.vip,
  });

  Staff.fromJson(Map<String, dynamic> json) {
    mid = safeToInt(json["mid"]);
    title = json["title"] as String?;
    name = json["name"] as String?;
    face = json["face"] as String?;
    vip = json.object('vip', Vip.fromJson);
    official = json.object('official', BaseOfficialVerify.fromJson);
  }
}
