import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/bubble/meta.dart';

class DynList {
  String? dynId;
  String? title;
  Meta? meta;

  DynList.fromJson(Map<String, dynamic> json)
    : dynId = json['dyn_id'] as String?,
      title = json['title'] as String?,
      meta = json.object('meta', Meta.fromJson);
}
