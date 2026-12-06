import 'package:pilinarafuture/models_new/bubble/meta.dart';

class DynList {
  String? dynId;
  String? title;
  Meta? meta;

  DynList.fromJson(Map<String, dynamic> json)
    : dynId = json['dyn_id'] as String?,
      title = json['title'] as String?,
      meta = json['meta'] == null
          ? null
          : Meta.fromJson(json['meta'] as Map<String, dynamic>);
}
