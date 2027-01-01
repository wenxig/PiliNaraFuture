import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/model_owner.dart';

class Elec {
  int? total;
  List<ElecItem>? list;

  Elec.fromJson(Map<String, dynamic> json)
    : total = json['total'] as int?,
      list = json.objects('list', ElecItem.fromJson);
}

class ElecItem extends Owner {
  String? uname;
  String? avatar;
  @override
  String? get face => avatar;

  ElecItem({
    this.uname,
    this.avatar,
  });

  factory ElecItem.fromJson(Map<String, dynamic> json) => ElecItem(
    uname: json['uname'] as String?,
    avatar: json['avatar'] as String?,
  );
}
