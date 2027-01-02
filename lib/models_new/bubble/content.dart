import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/bubble/dyn_list.dart';

class Content {
  String? count;
  List<DynList>? dynList;

  Content({this.count, this.dynList});

  factory Content.fromJson(Map<String, dynamic> json) => Content(
    count: json['count'] as String?,
    dynList: json.objects('dyn_list', DynList.fromJson),
  );
}
