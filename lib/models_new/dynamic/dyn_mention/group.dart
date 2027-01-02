import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';

class MentionGroup {
  String? groupName;
  List<MentionItem>? items;

  MentionGroup.fromJson(Map<String, dynamic> json)
    : groupName = json['group_name'] as String?,
      items = json.objects('items', MentionItem.fromJson);
}
