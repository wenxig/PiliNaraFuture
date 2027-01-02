import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/model_owner.dart';

class Guard {
  String? uri;
  Object? count;
  List<Owner>? item;

  Guard.fromJson(Map<String, dynamic> json) {
    uri = json['uri'] as String?;
    item = json.objects('item', Owner.fromJson);
    final String? desc = json['desc'] as String?;
    if (desc != null) {
      count = RegExp(r'^(\d+)').firstMatch(desc)?.group(1);
    }
  }
}
